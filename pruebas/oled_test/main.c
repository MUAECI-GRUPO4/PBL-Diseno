/* Prueba del OLED SSD1306 128x64 por AXI IIC: alterna tres patrones. */
#include "xparameters.h"
#include "xiic_l.h"
#include "xil_printf.h"
#include "sleep.h"

#define IIC_BASE   XPAR_AXI_IIC_OLED_BASEADDR
#define OLED_ADDR  0x3C                 /* algunos modulos usan 0x3D */

static u8 buf[1 + 128 * 8];             /* byte de control + 8 paginas */

/* Devuelve 1 si el OLED acepto todos los bytes. */
static int enviar(u8 *datos, unsigned n)
{
    return XIic_Send(IIC_BASE, OLED_ADDR, datos, n, XIIC_STOP) == n;
}

static int iniciar(void)
{
    static u8 cmd[] = { 0x00,           /* lo que sigue son comandos */
        0xAE, 0xD5, 0x80, 0xA8, 0x3F, 0xD3, 0x00, 0x40, 0x8D, 0x14,
        0x20, 0x00, 0xA1, 0xC8, 0xDA, 0x12, 0x81, 0xCF, 0xD9, 0xF1,
        0xDB, 0x40, 0xA4, 0xA6, 0x2E, 0xAF };
    return enviar(cmd, sizeof cmd);
}

static u8 patron(int p, int x, int pag)
{
    if (p == 0)                         /* todo encendido */
        return 0xFF;
    if (p == 1)                         /* ajedrez de 8x8 */
        return ((x / 8 + pag) & 1) ? 0xFF : 0x00;
    if (x == 0 || x == 127)             /* marco */
        return 0xFF;
    return (pag == 0 ? 0x01 : 0x00) | (pag == 7 ? 0x80 : 0x00);
}

static int dibujar(int p)
{
    static u8 ventana[] = { 0x00, 0x21, 0, 127, 0x22, 0, 7 };
    int x, pag;

    buf[0] = 0x40;                      /* lo que sigue son datos */
    for (pag = 0; pag < 8; pag++)
        for (x = 0; x < 128; x++)
            buf[1 + pag * 128 + x] = patron(p, x, pag);
    return enviar(ventana, sizeof ventana) && enviar(buf, sizeof buf);
}

int main(void)
{
    int p = 0;

    XIic_WriteReg(IIC_BASE, XIIC_RESETR_OFFSET, XIIC_RESET_MASK);
    usleep(100000);                     /* arranque del OLED */

    if (!iniciar()) {
        xil_printf("El OLED no responde en 0x%02x\r\n", OLED_ADDR);
        return 1;
    }
    xil_printf("OLED iniciado\r\n");

    while (1) {
        if (!dibujar(p))
            xil_printf("Error al escribir\r\n");
        xil_printf("Patron %d\r\n", p);
        p = (p + 1) % 3;
        sleep(2);
    }
}
