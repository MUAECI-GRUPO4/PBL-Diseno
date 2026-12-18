# PBL de Diseño – Grupo 4

Control de velocidad de un motor DC sobre la placa **PYNQ-Z2** (Zynq-7020). El bucle cerrado funciona entero en la FPGA: el sensor Hall alimenta al regulador PI propio del grupo (`REG_PI_G4`) y este gobierna el PWM del motor sin pasar por el procesador. El ARM solo configura los IP, lee los sensores y gestiona la pantalla OLED.

Máster MUAECI, curso 2026-2027.

## Estructura del repositorio

```
.
├── hardware/                  Proyecto de Vivado 2025.2
│   ├── proyecto_grupo4/       Proyecto (.xpr), diagrama de bloques y restricciones
│   ├── IPs_filtered/          Repositorio de IP propios (ruta relativa usada por el .xpr)
│   └── resultados/            Bitstream, XSA exportado e informes de implementación
├── documentacion/             Hoja, descripción, catálogo de IP y memoria del regulador
├── software/                  Aplicación de Vitis 2025.2 (C, standalone, Cortex-A9)
│   ├── app_grupo_4_final_2/   Aplicación final
│   └── cabeceras/             Cabeceras de los drivers de los IP propios
└── pruebas/                   Programas de prueba previos (prueba de concepto y OLED)
```

Cada carpeta principal tiene su propio `README.md` con los detalles. Todos los documentos del proyecto están en [documentacion/](documentacion/README.md).

## Versión publicada

Esta es la versión final, la de la implementación del 14/12/2026, que **cumple todos los tiempos**:

| Métrica (diseño implementado) | Valor |
|---|---|
| WNS (setup) | **+1,372 ns** |
| TNS / endpoints que fallan | 0,000 ns / 0 |
| WHS (hold) | +0,040 ns |
| Caminos que fallan / IP afectados | 0 / 0 |
| Reloj de la lógica | 100 MHz |

El bitstream (`hardware/resultados/design_1_wrapper.bit`), el XSA (`hardware/resultados/XSA_proyecto_grupo_4.xsa`) y la plataforma de Vitis de la aplicación final salen de esta misma implementación.

## Flujo rápido

1. **Hardware**: abrir `hardware/proyecto_grupo4/proyecto_grupo4.xpr` en Vivado 2025.2 (ver [hardware/README.md](hardware/README.md)).
2. **Software**: crear en Vitis una plataforma a partir de `hardware/resultados/XSA_proyecto_grupo_4.xsa` y una aplicación con las fuentes de `software/app_grupo_4_final_2/src` (ver [software/README.md](software/README.md)).
3. Programar la PYNQ-Z2 y abrir el monitor serie a 115200 baudios.

## Autores

- Daniel López Farray (coordinador)
- Daniel Gutiérrez
- Diego Huertas
- Sergio Ávila
