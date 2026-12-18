# Hardware – Proyecto de Vivado

- **Herramienta**: Vivado 2025.2
- **Dispositivo**: `xc7z020clg400-1` (PYNQ-Z2)
- **Diseño superior**: `design_1_wrapper` (diagrama de bloques `design_1`)

## Contenido

| Ruta | Descripción |
|---|---|
| `proyecto_grupo4/proyecto_grupo4.xpr` | Proyecto de Vivado |
| `proyecto_grupo4/proyecto_grupo4.srcs/sources_1/bd/design_1/` | Diagrama de bloques (`design_1.bd`) y configuración de cada IP (`.xci`) |
| `proyecto_grupo4/proyecto_grupo4.srcs/constrs_1/new/constraints.xdc` | Asignación de pines |
| `proyecto_grupo4/proyecto_grupo4.gen/.../design_1_wrapper.vhd` | Wrapper HDL del diagrama |
| `IPs_filtered/` | Repositorio de IP propios (ver [IPs_filtered/README.md](IPs_filtered/README.md)) |
| `resultados/design_1_wrapper.bit` | Bitstream de la versión final |
| `resultados/XSA_proyecto_grupo_4.xsa` | Hardware exportado (con bitstream) para Vitis |
| `resultados/informes/` | Informes de temporización, ocupación, potencia y DRC |

El proyecto busca los IP en `$PPRDIR/../IPs_filtered`, así que **hay que mantener juntas las carpetas `proyecto_grupo4/` e `IPs_filtered/`**.

## Cómo abrirlo

1. Clonar el repositorio en una ruta sin espacios ni tildes.
2. Abrir `proyecto_grupo4/proyecto_grupo4.xpr` con Vivado 2025.2.
3. Si Vivado lo pide, *Report IP Status* → *Upgrade Selected* y *Generate Output Products* del diagrama.
4. *Generate Bitstream*. Para Vitis: *File → Export → Export Hardware* (incluyendo el bitstream).

Las carpetas generadas (`.cache`, `.gen` salvo el wrapper, `.runs`, `.ip_user_files`, `.sim`) no se suben: Vivado las crea de nuevo. El checkpoint de síntesis incremental (`utils_1`) tampoco se incluye; Vivado avisará de que no lo encuentra y sintetizará desde cero.

## Resultados de la implementación final

Datos de `resultados/informes/` (implementación del 14/12/2026):

### Temporización (`design_1_wrapper_timing_summary_routed.rpt`)

| WNS | TNS | Endpoints que fallan | WHS | THS | WPWS |
|---|---|---|---|---|---|
| +1,372 ns | 0,000 ns | 0 de 20 723 | +0,040 ns | 0,000 ns | +4,020 ns |

Todas las restricciones se cumplen: 0 caminos que fallan y 0 IP afectados.

### Ocupación (`design_1_wrapper_utilization_placed.rpt`)

| Recurso | Usado | Disponible | % |
|---|---|---|---|
| LUT | 7 171 | 53 200 | 13,48 % |
| Registros | 9 331 | 106 400 | 8,77 % |
| DSP48E1 | 34 | 220 | 15,45 % |

### Potencia (`design_1_wrapper_power_routed.rpt`)

Potencia total en el chip: 1,504 W (1,365 W dinámica y 0,140 W estática). Temperatura de unión: 42,4 °C.

## Mejoras de temporización

Respecto a los IP del catálogo de la asignatura:

- **REG_PI_G4**: cálculos del PI segmentados en varias etapas de registro.
- **MY_IP_DC** y **my_ip_rgb3**: sin división en el PWM. El programa escribe el periodo en ciclos de reloj en lugar de en Hz.
- **MY_IP_HCSR04**: un contador que avanza cada 580 ciclos da la distancia directamente en milímetros, sin dividir.
- **MY_IP_SERVO**, **my_ip_rgb3** y **MY_DC.vhd**: el pulso termina con `>=` en lugar de `=`, así que un cambio de duty a mitad de pulso no se pierde.
- **MY_IP_DS18B20**: la espera de conversión pasa de 0,8 ms a 800 ms (el sensor tarda hasta 750 ms a 12 bits).
- **MY_IP_CONT_REBOTES_NEW**: entrada con sincronizador de dos biestables.

## Pines principales (`constraints.xdc`)

| Señal | Pin | Señal | Pin |
|---|---|---|---|
| `pwm_dc_motor_0[1:0]` | Y18 / Y19 | `hall_azul` / `hall_verde` | T10 / T11 |
| `trigger_0` (HC-SR04) | W18 | `echo_0` (HC-SR04) | W19 |
| `ds_data_bus_0` (DS18B20) | W16 | `servo_pwm_0` | U19 |
| `IIC_INA` SCL / SDA | W14 / Y14 | `IIC_OLED` SCL / SDA | Y17 / Y16 |
| `btn_mas` / `btn_menos` | L19 / L20 | `btn_reg` / `btn_vis` | D20 / D19 |
| `switch` / `switch_1` | M19 / M20 | LED RGB LD4 (R/G/B) | N15 / G17 / L15 |
