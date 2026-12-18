# Prueba de concepto PBL Diseño (PYNQ-Z2)

Preparado el 23/11/2026, **sin probar en Vivado ni en placa** (no hay Vivado en este portátil).

## Qué hay
| Fichero | Para qué |
|---|---|
| `ip_repo/` | los 17 IPs del grupo reunidos (zip de proyectos + `Examen_Diseno.zip` con DS18B20 y HC-SR04) |
| `crear_proyecto.tcl` | crea el proyecto Vivado, el diagrama de bloques, las conexiones y el mapa de direcciones |
| `pynq_z2_poc.xdc` | pines |
| `helloworld.c` | app de Vitis que prueba cada IP y escribe el resultado por la UART |

## Cómo usarlo (en la VM de TIA o en el PC del laboratorio, con Vivado 2025.2)
1. Copiar esta carpeta (`poc/`) a un sitio sin espacios ni tildes en la ruta.
2. En Vivado, consola Tcl: `cd <ruta>/poc` y `source crear_proyecto.tcl`.
3. Revisar el diagrama (`design_1`) y la pestaña *Address Editor*. Generate Bitstream.
4. File > Export > Export Hardware (con bitstream) y crear en Vitis una plataforma y una app *Hello World*. Sustituir `helloworld.c` por el de esta carpeta.
5. Monitor serie a 115200 baudios. Ejecutar y comparar con el catálogo.

## Pines
Tabla estándar de la PYNQ-Z2, la misma que ya usaban los proyectos del grupo.

| Pin | Señal | Pin | Señal |
|---|---|---|---|
| JA1 Y18 | `pwm_dc_motor[1]` | JA7 U18 | `hall_azul` |
| JA2 Y19 | `pwm_dc_motor[0]` | JA8 U19 | `hall_verde` |
| JA3 Y16 | `echo` (HC-SR04) | JA9 W18 | `ds_data_bus` (DS18B20, con 4k7 a 3V3) |
| JA4 Y17 | `trigger` (HC-SR04) | JA10 W19 | `servo_pwm` |
| JB1 W14 | `pulso_sal` (PWM básico) | | |

PMODB queda libre salvo JB1: se reserva para el **OLED** y el **INA219**.
Botones: BTN0 D19, BTN1 D20, BTN2 L20. LEDs: LD0 R14, LD1 P14, LD2 N16. LED RGB LD4: R N15, G G17, B L15.

## Qué NO está
- **REG_PI** (`deusto.es:ip:REG_PI:1.0`): el IP empaquetado no está en ningún zip, solo sus fuentes dentro de `proyecto_regulador`. Hay que añadirlo a mano al `ip_repo` o regenerarlo con HDL Coder. Necesita además `Sensor` (rpm) y `Salida` conectados al motor.
- **OLED e INA219**: sin IPs.
- Las variantes `MY_IP_HALL_T1`, `MY_IP_Tecdos` y `MI_IP_FILTRO` están en `ip_repo/` pero no en el diagrama (duplican a otros IPs).

## Dudas que la prueba debe resolver
- Los pines Hall (`hall_azul` / `hall_verde`): el proyecto del Hall y el del regulador los tienen **cambiados** (U18/U19 al revés). Aquí se usa el del proyecto del Hall, con el que se tomaron los datos.
- El IP `my_ip_rgb` del `ip_repo` usa duty en reg2 y frecuencia en reg3, pero la app antigua de Vitis del grupo escribía otros registros (versión vieja del IP). La prueba sigue el VHDL actual.
- Si el `.tcl` falla al crear el PS7 sin los board files, hay que cargar la PYNQ-Z2 en *Boards* o configurar a mano la DDR (MT41J256M16 RE-125).
