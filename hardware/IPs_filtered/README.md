# Repositorio de IP

IP empaquetados para Vivado. El proyecto `../proyecto_grupo4` apunta a esta carpeta como repositorio de IP (`$PPRDIR/../IPs_filtered`).

## IP usados en el diseño final

| IP | Instancias | Función |
|---|---|---|
| `REG_PI_G4_v1_0` | 1 | Regulador PI de velocidad del grupo (Simulink + HDL Coder, Q16.16, Ts = 10 ms) |
| `MY_IP_CONT_REBOTES_NEW_1_0` | 8 | Filtros antirrebote de botones, interruptores y señales Hall |
| `MY_IP_DC_1_0` | 1 | PWM del motor DC |
| `MY_IP_HALL_TEC2_1_0` | 1 | Medida de velocidad con el encoder Hall (salida Q16.16 hacia el PI) |
| `MY_IP_HCSR04_1_0` | 1 | Sensor de distancia por ultrasonidos HC-SR04 |
| `MY_IP_DS18B20_1_0` | 1 | Sensor de temperatura DS18B20 (1-Wire) |
| `MY_IP_SERVO_1_0` | 1 | PWM del servo (modo radar) |
| `MY_IP_MOD_SELECT_2_1_0` | 1 | Menú y selector de modos en hardware |
| `my_ip_rgb3_1_0` | 2 | LED RGB LD4 y LD5 |

En total, 9 IP propios distintos y 17 instancias. Además se usan IP de Xilinx: Processing System 7, dos AXI IIC (OLED e INA219), SmartConnect, Processor System Reset y Concat.

## IP no usados en el diseño final

Se conservan como referencia de versiones anteriores o del catálogo:

`MY_IP_CONT_UNIV_1_0`, `MY_IP_PWM_1_0`, `MY_IP_TIEMPO_PULSO_1_0`, `MY_IP_contpulso_1_0`, `my_ip_rgb_1_0`.

## Estructura de cada IP

```
<IP>/
├── component.xml   Descripción IP-XACT
├── hdl/            Fuentes VHDL
├── drivers/        Driver de Vitis (.c/.h, Makefile)
├── xgui/           Interfaz de configuración
└── src/            Núcleos de Xilinx anidados (solo HALL_TEC2 y SERVO: div_gen_0)
```

Si se modifica un IP: *Edit in IP Packager*, cambiar la versión (*Re-Package IP*) y en el proyecto principal *Report IP Status → Upgrade*.
