/* Prueba de concepto PBL Diseno (PYNQ-Z2): ejercita todos los IPs del catalogo.
 * Pegar en la app de Vitis (plataforma exportada de PoC_IPs). Sin probar en placa.
 * Registros segun el catalogo (offset = 4 x n de registro). */
#include <stdio.h>
#include "platform.h"
#include "xil_printf.h"
#include "xil_io.h"
#include "xparameters.h"
#include "sleep.h"

#define DC        XPAR_MY_IP_DC_0_BASEADDR
#define FILTRO_A  XPAR_MI_IP_FILTRO_2909_0_BASEADDR   /* Hall azul  */
#define FILTRO_V  XPAR_MI_IP_FILTRO_2909_1_BASEADDR   /* Hall verde */
#define HALL      XPAR_MY_IP_HALL_DEC_0_BASEADDR
#define REBOTE    XPAR_MY_IP_FILTRO_REBOTE_0_BASEADDR
#define FLANCOS   XPAR_MY_IP_FLANCOS_0_BASEADDR
#define DETECTOR  XPAR_MY_IP_DETECTOR_FLANCOS_0_BASEADDR
#define CONTADOR  XPAR_MY_IP_CONTADOR_0_BASEADDR
#define CONT_UNIV XPAR_MY_IP_CONTADOR_UNIVERSAL_0_BASEADDR
#define CONTPULSO XPAR_MY_IP_CONTPULSO_0_BASEADDR
#define PWM       XPAR_MY_IP_PWM_0_BASEADDR
#define SERVO     XPAR_MY_IP_SERVO_0_BASEADDR
#define DS18B20   XPAR_MY_IP_DS18B20_0_BASEADDR
#define HCSR04    XPAR_MY_IP_HCSR04_0_BASEADDR
static const u32 RGB[3] = { XPAR_MY_IP_RGB_0_BASEADDR,    /* rojo  */
                            XPAR_MY_IP_RGB_1_BASEADDR,    /* verde */
                            XPAR_MY_IP_RGB_2_BASEADDR };  /* azul  */

static void wr(u32 base, int n, u32 v) { Xil_Out32(base + 4 * n, v); }
static u32  rd(u32 base, int n)        { return Xil_In32(base + 4 * n); }
/* reg0 de casi todos los IPs: 1 = reset, 0 = funcionando */
static void reset(u32 base) { wr(base, 0, 1); usleep(100); wr(base, 0, 0); usleep(100); }

static void prueba_dc(void)
{
    print("\n[1] Motor DC: duty 30 % durante 2 s (poner el motor sin carga)\n\r");
    reset(DC);
    wr(DC, 1, 1);       /* direccion */
    wr(DC, 3, 500);     /* freq_pwm = 500 Hz, como en la toma de datos */
    wr(DC, 2, 30);      /* duty_cycle */
    sleep(2);
    xil_printf("    error_dc = %u (0 = parametros correctos)\n\r", rd(DC, 4) & 1);
}

static void prueba_hall(void)
{
    print("\n[2] Hall: filtros a 100 us y lectura de velocidad (motor al 30 %)\n\r");
    reset(FILTRO_A); reset(FILTRO_V);
    wr(FILTRO_A, 1, 100); wr(FILTRO_V, 1, 100);
    reset(HALL);
    for (int i = 0; i < 10; i++) {
        usleep(100000);
        u32 med = rd(HALL, 1), ins = rd(HALL, 2);
        /* rpm vienen x65536: parte entera y 3 decimales */
        xil_printf("    rpm_medio=%u.%03u  rpm_instant=%u.%03u  sentido=%u\n\r",
                   med >> 16, ((med & 0xFFFF) * 1000) >> 16,
                   ins >> 16, ((ins & 0xFFFF) * 1000) >> 16, rd(HALL, 3) & 1);
    }
    wr(DC, 2, 0);       /* motor parado */
    print("    motor parado (duty 0)\n\r");
}

static void prueba_pwm_servo_rgb(void)
{
    print("\n[3] PWM basico en JB1: 1 kHz, duty 25/50/75 % (mirar con osciloscopio)\n\r");
    reset(PWM);
    wr(PWM, 1, 1000);
    for (int d = 25; d <= 75; d += 25) { wr(PWM, 2, d); xil_printf("    duty %d %%\n\r", d); sleep(2); }

    print("\n[4] Servo en JA10: barrido 10-170 grados\n\r");
    reset(SERVO);
    wr(SERVO, 2, 50);   /* frecuencia_pwm 50 Hz */
    wr(SERVO, 3, 2);    /* tipo_servo, el mismo valor que uso el grupo */
    for (int g = 10; g <= 170; g += 5) { wr(SERVO, 1, g); usleep(30000); }
    for (int g = 170; g >= 10; g -= 5) { wr(SERVO, 1, g); usleep(30000); }
    xil_printf("    error_pos_grados = %u\n\r", rd(SERVO, 4) & 1);

    print("\n[5] LED RGB (LD4): rojo 50 %, verde 20 %, azul 80 %\n\r");
    const u32 duty[3] = { 50, 20, 80 };
    for (int c = 0; c < 3; c++) {
        reset(RGB[c]);
        wr(RGB[c], 3, 200);          /* freq_pwm = reg3 */
        wr(RGB[c], 2, duty[c]);      /* duty_cycle = reg2 */
    }
    sleep(3);
    for (int c = 0; c < 3; c++) wr(RGB[c], 2, 0);
}

static void prueba_sensores(void)
{
    print("\n[6] DS18B20 en JA9 (5 lecturas, la primera tarda ~800 ms)\n\r");
    for (int i = 0; i < 5; i++) {
        sleep(1);
        u32 ent = rd(DS18B20, 1) & 0xFF, dec = rd(DS18B20, 2) & 0xF;
        xil_printf("    temperatura = %u.%04u C\n\r", ent, dec * 625);   /* 1/16 = 0,0625 */
    }
    print("\n[7] HC-SR04 (trigger JA4, echo JA3): 5 lecturas\n\r");
    reset(HCSR04);
    for (int i = 0; i < 5; i++) {
        sleep(1);
        xil_printf("    distancia = %u mm  fuera_rango = %u\n\r",
                   rd(HCSR04, 1) & 0xFFFF, rd(HCSR04, 2) & 1);
    }
}

static void prueba_botones(void)
{
    print("\n[8] Botones: BTN0 = filtro de rebotes/contador/tiempo entre pulsos, BTN1 sube y BTN2 baja el contador universal\n\r");
    reset(REBOTE);
    wr(REBOTE, 1, 10000);              /* ventana 10 ms */
    reset(FLANCOS); reset(DETECTOR); reset(CONTADOR); reset(CONTPULSO);
    reset(CONT_UNIV);
    wr(CONT_UNIV, 1, 0);               /* comienzo */
    wr(CONT_UNIV, 2, 10);              /* fin */
    wr(CONT_UNIV, 3, 1);               /* paso */
    wr(CONT_UNIV, 4, 3);               /* modo, el mismo que uso el grupo */

    u32 uni = 0xFFFFFFFF, sim = 0xFFFFFFFF, reb = 0xFFFFFFFF;
    while (1) {
        u32 u = rd(CONT_UNIV, 5), s = rd(CONTADOR, 1), r = rd(REBOTE, 3);
        if (u != uni || s != sim || r != reb) {
            xil_printf("    universal=%u  contador=%u  rebotes=%u  (error_universal=%u)\n\r",
                       u, s, r, rd(CONT_UNIV, 6) & 1);
            uni = u; sim = s; reb = r;
        }
        if (rd(CONTPULSO, 1) & 1) {                 /* ready */
            xil_printf("    tiempo entre pulsos = %u\n\r", rd(CONTPULSO, 3));
            wr(CONTPULSO, 2, 1 << 10);              /* ready_ack */
            usleep(100);
            wr(CONTPULSO, 2, 0);
        }
        usleep(10000);
    }
}

int main()
{
    init_platform();
    print("=== Prueba de concepto PBL Diseno: catalogo de IPs ===\n\r");
    prueba_dc();
    prueba_hall();
    prueba_pwm_servo_rgb();
    prueba_sensores();
    prueba_botones();      /* bucle infinito: leer los contadores */
    cleanup_platform();
    return 0;
}
