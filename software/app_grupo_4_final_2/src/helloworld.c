/*
 * Grupo 4 MUAECI: motor con IP regulador PI, selector, sensores, OLED y serpiente.
 * El OLED usa la libreria del profesor (oled96, Larry Bank).
 *
 * Interruptores (SW0 SW1):  abajo abajo = configurar aplicacion
 *                           arriba arriba = ejecucion
 *                           SW0 arriba    = configurar PI
 *                           SW1 arriba    = SERPIENTE
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "platform.h"
#include "xil_printf.h"
#include "xil_io.h"
#include "xparameters.h"
#include "xiltimer.h"
#include "sleep.h"
#include "oled96.h"

#define MS          XPAR_MY_IP_MOD_SELECT_2_0_BASEADDR
#define DC          XPAR_MY_IP_DC_0_BASEADDR
#define HALL        XPAR_MY_IP_HALL_TEC2_0_BASEADDR
#define SERVO       XPAR_MY_IP_SERVO_0_BASEADDR
#define TEMP        XPAR_MY_IP_DS18B20_0_BASEADDR
#define DIST        XPAR_MY_IP_HCSR04_0_BASEADDR
#define RGB_LD5     XPAR_MY_IP_RGB3_0_BASEADDR
#define RGB_LD4     XPAR_MY_IP_RGB3_1_BASEADDR
#define OLED_IIC    XPAR_AXI_IIC_OLED_BASEADDR
#define INA_IIC     XPAR_AXI_IIC_INA_BASEADDR
#define INA_ADDR    0x40

#define TS_MS       20          /* periodo del bucle */
#define RPM_MAX     120         /* fondo de escala del velocimetro */
#define KP_DEF      0.5f        /* si Kp y Ki del selector valen 0 */
#define KI_DEF      8.6f

/* IP regulador PI: formato sfix32_En16, Ts = 10 ms dentro de la IP.
 * La velocidad le llega por cable desde el Hall y su salida va al motor
 * a traves del selector (modos PI a VENTILADOR). */
#define PI_BASE     XPAR_REG_PI_G4_0_BASEADDR
#define PI_RESET    0x000
#define PI_CONSIGNA 0x100
#define PI_KP       0x104
#define PI_KI       0x108
#define PI_ZM       0x10C
#define Q16(v)      ((u32)(int)((v) * 65536.0f))

extern unsigned char ucSmallFont[];     /* fuente 6x8 de fonts.c */
extern char udlogo64x64_map[];

enum { CONF_APP, LIBRE, CONF_PI, EJECUCION };
enum { STOP, MANUAL, PI, DISTANCIA, RADAR, VENTILADOR };
enum { B_MAS, B_MENOS, B_REG, B_VIS };

static const u32 filtro[8] = {
    XPAR_MY_IP_CONT_REBOTES_BTN_MAS_BASEADDR,
    XPAR_MY_IP_CONT_REBOTES_BTN_MENOS_BASEADDR,
    XPAR_MY_IP_CONT_REBOTES_BTN_REG_BASEADDR,
    XPAR_MY_IP_CONT_REBOTES_BTN_VIS_BASEADDR,
    XPAR_MY_IP_CONT_REBOTES_SW_BASEADDR,
    XPAR_MY_IP_CONT_REBOTES_SW1_BASEADDR,
    XPAR_MY_IP_CONT_REBOTES_HALL_A_BASEADDR,
    XPAR_MY_IP_CONT_REBOTES_HALL_V_BASEADDR
};

static void wr(u32 base, int reg, u32 v) { Xil_Out32(base + reg * 4, v); }
static u32 rd(u32 base, int reg)         { return Xil_In32(base + reg * 4); }

/* Opcion B: el PWM de MY_IP_DC y my_ip_rgb3 ya no divide en hardware.
 * Se escribe el periodo en ciclos de reloj en vez de en Hz:
 *   ticks por 1 % = reloj / (Hz * 100),  ticks por periodo = 100 * ticks por 1 %  */
#define CLK_HZ  100000000u                      /* FCLK_CLK0 */

static void pwm_freq(u32 base, int reg_period, int reg_tpp, u32 hz)
{
    u32 tpp = hz ? (CLK_HZ + hz * 50u) / (hz * 100u) : 0;   /* redondeado */
    wr(base, reg_tpp, tpp);
    wr(base, reg_period, tpp * 100u);           /* 0 = PWM parado */
}

/* ================= estado global ================= */
static struct {
    int estado, menu, opcion, modo, modo_pi, duty_sel, consigna, kp, ki;
    float rpm, temp, ref, error;
    int duty, dist, mv, ma, ina_ok, temp_ok, angulo;
} s;
static int boton[4], pulsado[4];        /* nivel y flanco de pulsacion */
static unsigned ticks, cuadros;

#define N_HIST 126
static short hist[4][N_HIST];           /* rpm, mA, temp x10, distancia */
static int canal;
static int radar[31];                   /* distancia cada 6 grados */
static int radar_i, radar_paso = 1;

/* ================= dibujo ================= */
static u8 fb[128 * 8];
static void punto(int x, int y)
{
    if (x >= 0 && x < 128 && y >= 0 && y < 64)
        fb[x + (y / 8) * 128] |= 1 << (y & 7);
}

static void relleno(int x, int y, int w, int h)
{
    int i, j;
    for (j = y; j < y + h; j++)
        for (i = x; i < x + w; i++)
            punto(i, j);
}

static void invertir(int x, int y, int w, int h)
{
    int i, j;
    for (j = y; j < y + h && j < 64; j++)
        for (i = x; i < x + w && i < 128; i++)
            fb[i + (j / 8) * 128] ^= 1 << (j & 7);
}

static void marco(int x, int y, int w, int h)
{
    relleno(x, y, w, 1);
    relleno(x, y + h - 1, w, 1);
    relleno(x, y, 1, h);
    relleno(x + w - 1, y, 1, h);
}

static void linea(int x0, int y0, int x1, int y1)
{
    int dx = abs(x1 - x0), dy = -abs(y1 - y0);
    int sx = x0 < x1 ? 1 : -1, sy = y0 < y1 ? 1 : -1, e = dx + dy;
    for (;;) {
        punto(x0, y0);
        if (x0 == x1 && y0 == y1)
            break;
        if (2 * e >= dy) { e += dy; x0 += sx; }
        else if (2 * e <= dx) { e += dx; y0 += sy; }
    }
}

static void texto(int x, int y, const char *t, int esc)
{
    for (; *t; t++, x += 6 * esc) {
        int c = *t & 127, col, fil;
        for (col = 0; col < 6; col++)
            for (fil = 0; fil < 8; fil++)
                if (ucSmallFont[c * 6 + col] & (1 << fil))
                    relleno(x + col * esc, y + fil * esc, esc, esc);
    }
}

#define TEXTOF(x, y, esc, ...) do { char b_[32]; \
    snprintf(b_, sizeof b_, __VA_ARGS__); texto(x, y, b_, esc); } while (0)

static void titulo(const char *t)
{
    texto(2, 0, t, 1);
    invertir(0, 0, 128, 8);
}

/* seno de 0..180 grados x1000 (aproximacion de Bhaskara) */
static int seno(int g)
{
    int p = g * (180 - g);
    return 4000 * p / (40500 - p);
}

static int coseno(int g)
{
    return g <= 90 ? seno(90 - g) : -seno(g - 90);
}

static void arco(int cx, int cy, int r)
{
    int g;
    for (g = 0; g <= 180; g += 3)
        punto(cx + r * coseno(g) / 1000, cy - r * seno(g) / 1000);
}

static int limitar(int v, int a, int b) { return v < a ? a : v > b ? b : v; }

/* ================= pantallas ================= */
static const char *nom_modo[6] =
    { "STOP", "MANUAL", "PI", "DISTANCIA", "RADAR", "VENTILADOR" };

static void p_lista(const char *t, const char **nom, int guardado)
{
    int i;
    titulo(t);
    for (i = 0; i < 6; i++) {
        int x = (i / 3) * 64, y = 13 + (i % 3) * 14;
        texto(x + 3, y, nom[i], 1);
        if (i == guardado)
            marco(x, y - 3, 64, 13);
        if (i == s.opcion)
            invertir(x + 1, y - 2, 62, 11);
    }
    texto(0, 56, "+/-:ELEGIR REG:OK", 1);
}

static void p_dos_campos(const char *t, const char *n0, const char *v0,
                         const char *n1, const char *v1)
{
    titulo(t);
    texto(4, 14, n0, 1);
    texto(60, 11, v0, 2);
    texto(4, 38, n1, 1);
    texto(60, 35, v1, 2);
    invertir(0, s.opcion ? 33 : 9, 52, 17);
    texto(0, 56, "+/-:CAMBIAR REG:CAMPO", 1);
}

static void p_velocimetro(void)
{
    int g = 180 - limitar((int)(s.rpm * 180 / RPM_MAX), 0, 180);

    titulo(nom_modo[s.modo]);
    arco(34, 46, 32);
    arco(34, 46, 31);
    linea(34, 46, 34 + 27 * coseno(g) / 1000, 46 - 27 * seno(g) / 1000);
    relleno(32, 44, 5, 5);
    TEXTOF(76, 12, 3, "%d", (int)s.rpm);
    texto(76, 36, "RPM", 1);
    TEXTOF(76, 46, 1, "%dMA", s.ma);
    marco(0, 54, 92, 10);
    if (s.modo == MANUAL) {                     /* barra de duty */
        relleno(2, 56, limitar(s.duty, 0, 100) * 88 / 100, 6);
        TEXTOF(96, 56, 1, "%d%%", s.duty);
    } else {                                    /* barra de referencia */
        relleno(2, 56, limitar((int)s.ref, 0, RPM_MAX) * 88 / RPM_MAX, 6);
        TEXTOF(96, 56, 1, "R%d", (int)s.ref);
    }
}

static void p_valores(void)
{
    titulo("VALORES");
    TEXTOF(0, 10, 1, "TEMP   %d.%d C", (int)s.temp,
           abs((int)(s.temp * 10)) % 10);
    TEXTOF(0, 19, 1, "DIST   %d MM", s.dist);
    TEXTOF(0, 28, 1, "BUS    %d.%02d V", s.mv / 1000, (s.mv % 1000) / 10);
    TEXTOF(0, 37, 1, "CORR   %d MA", s.ma);
    TEXTOF(0, 46, 1, "POT    %d MW", s.mv * s.ma / 1000);
    TEXTOF(0, 55, 1, "RPM %d  SERVO %d", (int)s.rpm, s.angulo);
}

static void p_pi(void)
{
    int e = limitar((int)s.error * 60 / 100, -60, 60);

    titulo("REGULADOR PI");
    TEXTOF(0, 10, 1, "KP %d.%d", s.kp / 10, s.kp % 10);
    TEXTOF(64, 10, 1, "KI %d.%d", s.ki / 10, s.ki % 10);
    if (!s.kp && !s.ki)
        texto(0, 19, "(POR DEFECTO .5/8.6)", 1);
    TEXTOF(0, 28, 1, "REF %d RPM", (int)s.ref);
    TEXTOF(0, 37, 1, "MEDIDA %d RPM", (int)s.rpm);
    TEXTOF(0, 46, 1, "ERROR %d", (int)s.error);
    marco(2, 55, 124, 9);
    relleno(e < 0 ? 64 + e : 64, 57, abs(e) + 1, 5);
}

static void p_grafica(void)
{
    static const char *nom[4] = { "RPM", "CORRIENTE MA", "TEMP", "DIST MM" };
    int i, max = 10, min = 0, ult = hist[canal][N_HIST - 1], y_ant = 0;
    int div = canal == 2 ? 10 : 1;

    for (i = 0; i < N_HIST; i++) {
        if (hist[canal][i] > max) max = hist[canal][i];
        if (hist[canal][i] < min) min = hist[canal][i];
    }
    if (canal == 0 && (int)s.ref > max)
        max = (int)s.ref;
    TEXTOF(2, 0, 1, "%s %d", nom[canal], ult / div);
    invertir(0, 0, 128, 8);
    TEXTOF(0, 10, 1, "%d", max / div);
    linea(0, 63, 127, 63);
    for (i = 0; i < N_HIST; i++) {
        int y = 62 - (hist[canal][i] - min) * 43 / (max - min);
        if (i)
            linea(i, y_ant, i + 1, y);
        y_ant = y;
    }
    if (canal == 0 && s.ref > 0)                /* referencia punteada */
        for (i = 0; i < 128; i += 4)
            relleno(i, 62 - ((int)s.ref - min) * 43 / (max - min), 2, 1);
    texto(86, 10, "REG:>>", 1);
}

static void p_ventilador(void)
{
    static int fase;
    int i;

    titulo("VENTILADOR");
    fase = (fase + (int)(s.rpm / 8) + (s.ref > 0)) % 120;
    arco(32, 36, 26);
    for (i = 0; i < 180; i += 5)
        punto(32 + 26 * coseno(i) / 1000, 36 + 26 * seno(i) / 1000);
    for (i = 0; i < 3; i++) {                   /* tres aspas */
        int g = (fase * 3 + i * 120) % 360;
        int dx = 22 * (g <= 180 ? coseno(g) : coseno(360 - g)) / 1000;
        int dy = 22 * (g <= 180 ? seno(g) : -seno(g - 180)) / 1000;
        linea(32, 36, 32 + dx, 36 - dy);
        linea(32, 36, 32 + dx * 8 / 10 - dy / 4, 36 - dy * 8 / 10 - dx / 4);
        linea(32 + dx, 36 - dy,
              32 + dx * 8 / 10 - dy / 4, 36 - dy * 8 / 10 - dx / 4);
    }
    relleno(30, 34, 5, 5);
    TEXTOF(68, 16, 2, "%d", (int)s.rpm);
    TEXTOF(68, 38, 1, "REF %d", (int)s.ref);
    TEXTOF(68, 50, 1, "%d C", (int)s.temp);
}

static void p_radar(void)
{
    int i;

    titulo("RADAR");
    arco(64, 63, 54);
    arco(64, 63, 36);
    arco(64, 63, 18);
    linea(64, 63, 64 + 54 * coseno(radar_i * 6) / 1000,
          63 - 54 * seno(radar_i * 6) / 1000);
    for (i = 0; i < 31; i++)
        if (radar[i] > 0 && radar[i] < 600) {
            int r = radar[i] * 54 / 600;
            relleno(63 + r * coseno(i * 6) / 1000,
                    62 - r * seno(i * 6) / 1000, 3, 3);
        }
    TEXTOF(0, 10, 1, "%d", s.dist);
    TEXTOF(104, 10, 1, "%d", s.angulo);
}

/* ================= serpiente ================= */
#define COLS 31
#define FILS 13
static struct { signed char x, y; } cuerpo[COLS * FILS], comida;
static int largo, dir, giros[2], n_giros, muerto, puntos, record, destello;

static void nueva_comida(void)
{
    int i;
    do {
        comida.x = rand() % COLS;
        comida.y = rand() % FILS;
        for (i = 0; i < largo; i++)
            if (cuerpo[i].x == comida.x && cuerpo[i].y == comida.y)
                break;
    } while (i < largo);
}

static void nueva_partida(void)
{
    int i;
    largo = 4;
    for (i = 0; i < largo; i++) {
        cuerpo[i].x = 8 - i;
        cuerpo[i].y = 6;
    }
    dir = 1;                            /* 0 arriba 1 derecha 2 abajo 3 izq */
    n_giros = 0;
    muerto = puntos = 0;
    nueva_comida();
}

/* BTN0 gira a la derecha y BTN3 a la izquierda, respecto a la serpiente.
 * Con uno solo basta. Se guardan hasta 2 giros, uno por paso. */
static void teclas_serpiente(void)
{
    int b;
    for (b = 0; b < 4; b++) {
        if (!pulsado[b])
            continue;
        if (muerto)
            nueva_partida();
        else if ((b == B_VIS || b == B_MAS) && n_giros < 2)
            giros[n_giros++] = (b == B_VIS) ? 1 : 3;    /* +90 o -90 */
    }
}

static void mover_serpiente(void)
{
    static const int dx[4] = { 0, 1, 0, -1 }, dy[4] = { -1, 0, 1, 0 };
    int x, y, i, come;

    if (muerto)
        return;
    if (n_giros) {
        dir = (dir + giros[0]) % 4;
        giros[0] = giros[1];
        n_giros--;
    }
    x = cuerpo[0].x + dx[dir];
    y = cuerpo[0].y + dy[dir];
    come = (x == comida.x && y == comida.y);
    if (x < 0 || x >= COLS || y < 0 || y >= FILS)
        muerto = 1;
    for (i = 0; i < largo - !come; i++)         /* la cola se aparta */
        if (cuerpo[i].x == x && cuerpo[i].y == y)
            muerto = 1;
    if (muerto) {
        if (puntos > record)
            record = puntos;
        return;
    }
    if (come && largo < COLS * FILS)
        largo++;
    for (i = largo - 1; i > 0; i--)
        cuerpo[i] = cuerpo[i - 1];
    cuerpo[0].x = x;
    cuerpo[0].y = y;
    if (come) {
        puntos++;
        destello = 3;
        nueva_comida();
    }
}

static void p_serpiente(void)
{
    int i;

    TEXTOF(0, 0, 1, "PUNTOS %d", puntos);
    TEXTOF(74, 0, 1, "MAX %d", record);
    marco(0, 8, 128, 56);
    for (i = 0; i < largo; i++)
        relleno(2 + cuerpo[i].x * 4, 10 + cuerpo[i].y * 4,
                i ? 3 : 4, i ? 3 : 4);
    marco(2 + comida.x * 4, 10 + comida.y * 4, 4, 4);
    if (muerto) {
        relleno(10, 18, 108, 34);
        invertir(11, 19, 106, 32);
        texto(11, 23, "GAME OVER", 2);
        texto(19, 41, "PULSA UN BOTON", 1);
    }
}

static void dibujar(void)
{
    static const char *nom_pi[6] =
        { "PI1", "PI2", "PI3", "PI4", "PI5", "PI6" };
    static const char *corto[6] =
        { "STOP", "MANUAL", "PI", "DIST", "RADAR", "VENT" };
    char a[16], b[16];

    memset(fb, 0, sizeof fb);
    switch (s.estado) {
    case CONF_APP:
        if (s.menu == 0) {
            p_lista("MODO DE APLICACION", corto, s.modo);
        } else {
            snprintf(a, sizeof a, "%d%%", s.duty_sel);
            snprintf(b, sizeof b, "%d", s.consigna);
            p_dos_campos("PARAMETROS", "DUTY", a, "REF RPM", b);
        }
        break;
    case CONF_PI:
        if (s.menu == 0) {
            p_lista("MODO PI", nom_pi, s.modo_pi);
        } else {
            snprintf(a, sizeof a, "%d.%d", s.kp / 10, s.kp % 10);
            snprintf(b, sizeof b, "%d.%d", s.ki / 10, s.ki % 10);
            p_dos_campos("GANANCIAS", "KP", a, "KI", b);
        }
        break;
    case EJECUCION:
        if (s.menu == 0)      s.modo == RADAR ? p_radar() : p_velocimetro();
        else if (s.menu == 1) p_valores();
        else if (s.menu == 2) p_pi();
        else if (s.menu == 3) p_grafica();
        else                  p_ventilador();
        break;
    default:
        p_serpiente();
        break;
    }
}

/* ================= hardware ================= */
/* AXI IIC en modo dinamico y con tiempo maximo: si el bus se atasca por
 * ruido, la transferencia falla en vez de congelar el programa como hace
 * XIic_Send. */
#define IIC_ISR     0x020
#define IIC_RESET   0x040
#define IIC_CR      0x100
#define IIC_SR      0x104
#define IIC_TX      0x108
#define IIC_RX      0x10C
#define IIC_PIRQ    0x120
#define SR_OCUPADO  0x04
#define SR_TX_LLENA 0x10
#define SR_RX_VACIA 0x40
#define SR_TX_VACIA 0x80
#define TX_START    0x100
#define TX_STOP     0x200
#define IIC_MAX_MS  3

/* Espera a que (SR & mascara) == valor. 0 si hay error o se agota el tiempo. */
static int iic_espera(u32 base, u32 mascara, u32 valor, u32 errores)
{
    XTime t0, t;

    XTime_GetTime(&t0);
    do {
        if (Xil_In32(base + IIC_ISR) & errores)
            return 0;
        if ((Xil_In32(base + IIC_SR) & mascara) == valor)
            return 1;
        XTime_GetTime(&t);
    } while (t - t0 < (XTime)COUNTS_PER_SECOND / 1000 * IIC_MAX_MS);
    return 0;
}

static void iic_preparar(u32 base)
{
    Xil_Out32(base + IIC_RESET, 0x0A);
    Xil_Out32(base + IIC_PIRQ, 0x0F);
    Xil_Out32(base + IIC_CR, 0x02);             /* vaciar FIFO de envio */
    Xil_Out32(base + IIC_CR, 0x01);             /* activar */
}

static int iic_escribir(u32 base, u8 dir, const u8 *d, int n)
{
    int i;

    iic_preparar(base);
    Xil_Out32(base + IIC_TX, TX_START | (dir << 1));
    for (i = 0; i < n; i++) {
        if (!iic_espera(base, SR_TX_LLENA, 0, 0x03))
            return 0;
        Xil_Out32(base + IIC_TX, d[i] | (i == n - 1 ? TX_STOP : 0));
    }
    return iic_espera(base, SR_TX_VACIA, SR_TX_VACIA, 0x03) &&
           iic_espera(base, SR_OCUPADO, 0, 0x03);
}

/* Lee un registro de 16 bits (INA219). */
static int iic_leer16(u32 base, u8 dir, u8 reg, int *v)
{
    int i, x = 0;

    iic_preparar(base);
    Xil_Out32(base + IIC_TX, TX_START | (dir << 1));
    Xil_Out32(base + IIC_TX, reg);
    Xil_Out32(base + IIC_TX, TX_START | (dir << 1) | 1);
    Xil_Out32(base + IIC_TX, TX_STOP | 2);      /* leer 2 bytes */
    for (i = 0; i < 2; i++) {
        if (!iic_espera(base, SR_RX_VACIA, 0, 0x01))
            return 0;
        x = (x << 8) | (Xil_In32(base + IIC_RX) & 0xFF);
    }
    *v = (short)x;
    return iic_espera(base, SR_OCUPADO, 0, 0x01);
}

static int oled_ok;

/* La usa oled96.c en lugar de XIic_Send, que espera sin limite. */
unsigned oled_envia(UINTPTR base, u8 dir, u8 *d, unsigned n)
{
    if (oled_ok && !iic_escribir(base, dir, d, n)) {
        oled_ok = 0;
        xil_printf("OLED: fallo I2C\r\n");
    }
    return n;
}

static void oled_configurar(int invertido)
{
    oled_ok = 1;
    oledInit(IIC_SLAVE_ADDR, OLED_128x64, 0, invertido);
}

/* Envia una sola pagina (~12 ms) para no frenar el bucle. */
static void oled_pagina(int p)
{
    static int espera;

    if (!oled_ok) {
        if (++espera >= 25) {                   /* reintento cada ~0,5 s */
            espera = 0;
            oled_configurar(0);
        }
        return;
    }
    oledWritePage(p, fb + p * 128);
}

static void volcar(void)
{
    int p;
    for (p = 0; p < 8 && oled_ok; p++)
        oledWritePage(p, fb + p * 128);
}

/* Pantalla de arranque con barra de carga */
static void arranque(void)
{
    static const char *paso[5] =
        { "FILTROS", "MOTOR Y HALL", "SENSORES", "REGULADOR PI", "LISTO" };
    int p, i;

    for (p = 0; p <= 100; p += 4) {
        const char *t = paso[p / 25];
        memset(fb, 0, sizeof fb);
        marco(0, 0, 128, 64);
        texto(22, 4, "GRUPO 4", 2);
        texto(28, 22, "MUAECI", 2);
        marco(10, 40, 108, 10);
        for (i = 0; i < p; i += 5)              /* bloques */
            relleno(12 + i * 104 / 100, 42, 4, 6);
        texto(64 - (int)strlen(t) * 3, 53, t, 1);
        volcar();
        usleep(40000);
    }
    for (i = 0; i < 4; i++) {                   /* destello final */
        invertir(2, 2, 124, 36);
        volcar();
        usleep(120000);
    }
    usleep(500000);
}

/* Presentacion del profesor */
static void santina(void)
{
    int i, j, k;

    oled_configurar(1);
    oledFill(0);
    oledWriteString(0, 0, "Viva la", FONT_NORMAL);
    oledWriteString(2, 2, "Santina", FONT_BIG);
    sleep(2);
    oledFill(0);
    for (i = 0; i < 64; i++) {
        oledSetPixel(i, 16 + i, 1);
        oledSetPixel(127 - i, 16 + i, 1);
    }
    sleep(2);
    oledFill(0);
    for (i = 0; i < 64; i++)                    /* logo Deusto */
        for (j = 0; j < 8; j++) {
            char octeto = udlogo64x64_map[i * 8 + j];
            for (k = 0; k < 8; k++) {
                oledSetPixel(j * 8 + k, i, (octeto & 0x80) != 0);
                octeto = octeto << 1;
            }
        }
    sleep(2);
}

static void rgb(u32 base, int r, int g, int b)
{
    wr(base, 2, r);
    wr(base, 5, g);
    wr(base, 6, b);
}

static void servo(int g)
{
    g = limitar(g, 0, 180);
    if (abs(g - s.angulo) < 3 && g != 0 && g != 180)
        return;                                 /* evita temblores */
    s.angulo = g;
    wr(SERVO, 1, g);
}

static void iniciar(void)
{
    int i;

    for (i = 0; i < 8; i++) {
        wr(filtro[i], 0, 1);
        wr(filtro[i], 1, i < 6 ? 20000 : 100);  /* ventana en us */
        wr(filtro[i], 0, 0);
    }
    usleep(30000);
    wr(MS, 0, 1);
    usleep(10);
    wr(MS, 0, 0);

    wr(DC, 0, 1);
    wr(DC, 1, 0);
    pwm_freq(DC, 3, 5, 500);                    /* 500 Hz: 200.000 ticks, 2.000 por 1 % */
    wr(DC, 0, 0);

    wr(HALL, 0, 1);
    wr(HALL, 0, 0);

    wr(SERVO, 0, 1);
    wr(SERVO, 1, 90);
    wr(SERVO, 2, 50);
    wr(SERVO, 3, 2);                            /* Futaba S3003 */
    wr(SERVO, 0, 0);
    s.angulo = 90;

    wr(DIST, 0, 1);
    usleep(10);
    wr(DIST, 0, 0);

    for (i = 0; i < 2; i++) {
        u32 base = i ? RGB_LD4 : RGB_LD5;
        wr(base, 0, 1);
        pwm_freq(base, 3, 7, 1000);             /* 1 kHz: 100.000 ticks, 1.000 por 1 % */
        rgb(base, 0, 0, 0);
        wr(base, 0, 0);
    }
    Xil_Out32(PI_BASE + PI_RESET, 1);

    usleep(100000);                             /* arranque del OLED */
    oled_configurar(0);
    arranque();
    santina();
    oled_configurar(0);
    nueva_partida();
}

static void leer_entradas(void)
{
    int b, v;
    u32 ent, dec;

    for (b = 0; b < 4; b++) {
        v = rd(filtro[b], 2) & 1;
        pulsado[b] = v && !boton[b];
        boton[b] = v;
    }
    s.estado   = rd(MS, 1);
    s.opcion   = rd(MS, 2);
    s.modo     = limitar(rd(MS, 3), 0, 5);
    s.modo_pi  = rd(MS, 4);
    s.menu     = rd(MS, 5);
    s.consigna = rd(MS, 6);
    s.duty_sel = rd(MS, 7);
    s.kp       = rd(MS, 8);
    s.ki       = rd(MS, 9);
    s.rpm      = rd(HALL, 2) / 8.0f;
    s.dist     = rd(DIST, 1);

    ent = rd(TEMP, 0);
    dec = rd(TEMP, 1);
    s.temp_ok = !(ent == 0xFF && dec == 0xF);
    if (s.temp_ok) {
        v = (ent << 4) | dec;
        s.temp = (v & 0x800 ? v - 0x1000 : v) / 16.0f;
    }
    if (ticks % 5 == 0 && s.estado != LIBRE) {  /* INA219 cada 100 ms */
        int shunt, bus;
        s.ina_ok = iic_leer16(INA_IIC, INA_ADDR, 0x01, &shunt) &&
                   iic_leer16(INA_IIC, INA_ADDR, 0x02, &bus);
        if (s.ina_ok) {
            s.ma = shunt / 10;                  /* shunt de 0,1 ohm */
            s.mv = ((bus & 0xFFFF) >> 3) * 4;
        }
    }
}

/* Consigna > 0: ajusta la IP. Consigna 0: la reinicia (borra el integrador). */
static void regular(float ref)
{
    float kp = (s.kp || s.ki) ? s.kp / 10.0f : KP_DEF;
    float ki = (s.kp || s.ki) ? s.ki / 10.0f : KI_DEF;

    if (ref <= 0) {
        Xil_Out32(PI_BASE + PI_RESET, 1);
        return;
    }
    Xil_Out32(PI_BASE + PI_KP, Q16(kp));
    Xil_Out32(PI_BASE + PI_KI, Q16(ki));
    Xil_Out32(PI_BASE + PI_ZM, 0);
    Xil_Out32(PI_BASE + PI_CONSIGNA, Q16(ref));
}

static void controlar(void)
{
    int modo = s.estado == EJECUCION ? s.modo : STOP;   /* solo ahi se mueve */
    float ref = 0;

    if (modo == PI) {
        ref = s.consigna;
    } else if (modo == DISTANCIA) {             /* mano cerca = parado */
        ref = (s.dist < 100) ? 0 : 30 + limitar(s.dist - 100, 0, 400) * 0.15f;
    } else if (modo == VENTILADOR && s.temp_ok && s.temp >= 24) {
        ref = 40 + limitar((int)((s.temp - 24) * 10), 0, 80) * 0.75f;
    }
    s.ref = ref;
    s.error = ref > 0 ? ref - s.rpm : 0;
    s.duty = modo == MANUAL ? s.duty_sel : 0;   /* lo aplica el selector */
    regular(ref);

    if (modo == RADAR) {                        /* barrido cada 120 ms */
        if (ticks % 6 == 0) {
            radar[radar_i] = s.dist;
            if (radar_i + radar_paso < 0 || radar_i + radar_paso > 30)
                radar_paso = -radar_paso;
            radar_i += radar_paso;
            servo(radar_i * 6);
        }
    } else if (s.estado == EJECUCION) {         /* servo de velocimetro */
        servo(180 - (int)(s.rpm * 180 / RPM_MAX));
    } else {
        servo(90);
    }
}

static void luces(void)
{
    if (!s.temp_ok)
        rgb(RGB_LD4, 0, 0, 0);
    else
        rgb(RGB_LD4, s.temp > 28 ? 8 : 0,
            (s.temp >= 20 && s.temp <= 28) ? 5 : 0, s.temp < 20 ? 8 : 0);

    if (s.estado == LIBRE) {
        if (muerto)              rgb(RGB_LD5, 10, 0, 0);
        else if (destello)       rgb(RGB_LD5, 10, 10, 10);
        else                     rgb(RGB_LD5, 0, 3, 3);
    } else if (s.estado == EJECUCION) {
        rgb(RGB_LD5, (s.duty || s.ref > 0) ? 8 : 0, 5, 0);
    } else if (s.estado == CONF_PI) {
        rgb(RGB_LD5, 5, 0, 5);
    } else {
        rgb(RGB_LD5, 0, 0, 6);
    }
}

static void guardar_historia(void)
{
    short v[4] = { (short)s.rpm, (short)s.ma, (short)(s.temp * 10),
                   (short)limitar(s.dist, 0, 4000) };
    int c;
    for (c = 0; c < 4; c++) {
        memmove(hist[c], hist[c] + 1, (N_HIST - 1) * sizeof(short));
        hist[c][N_HIST - 1] = v[c];
    }
}

/* Una vuelta del bucle principal. */
static void tarea(void)
{
    static int pagina, estado_ant = -1;

    leer_entradas();
    if (s.estado != estado_ant) {
        if (s.estado == LIBRE)
            nueva_partida();
        estado_ant = s.estado;
    }
    if (s.estado == LIBRE)
        teclas_serpiente();
    if (s.estado == EJECUCION && s.menu == 3 && pulsado[B_REG])
        canal = (canal + 1) % 4;

    controlar();
    if (ticks % 5 == 0)
        guardar_historia();

    if (pagina == 0) {                          /* cuadro nuevo */
        if (s.estado == LIBRE && cuadros % (puntos < 10 ? 3 : 2) == 0)
            mover_serpiente();
        if (destello)
            destello--;
        dibujar();
        cuadros++;
    }
    oled_pagina(pagina);
    pagina = (pagina + 1) % 8;
    luces();
    ticks++;
}

int main()
{
    XTime t, sig;

    init_platform();
    iniciar();
    XTime_GetTime(&sig);
    srand((unsigned)sig);
    xil_printf("Aplicacion en marcha\r\n");

    while (1) {
        tarea();
        sig += (XTime)COUNTS_PER_SECOND / 1000 * TS_MS;
        do {
            XTime_GetTime(&t);
        } while (t < sig && s.estado != LIBRE); /* el juego va sin espera */
        if (t > sig || s.estado == LIBRE)       /* no acumular adelanto */
            sig = t;
    }
    cleanup_platform();
    return 0;
}
