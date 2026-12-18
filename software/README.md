# Software – Aplicación de Vitis

- **Herramienta**: Vitis Unified IDE 2025.2
- **Procesador**: `ps7_cortexa9_0`, sistema operativo *standalone*
- **Plantilla de partida**: *Hello World*

## Contenido

| Ruta | Descripción |
|---|---|
| `app_grupo_4_final_2/src/helloworld.c` | Programa principal (896 líneas, unas 45 funciones) |
| `app_grupo_4_final_2/src/oled96.c/.h`, `fonts.c` | Librería del OLED SSD1306 (proporcionada en la asignatura) |
| `app_grupo_4_final_2/src/udlogo64x64.c/.h` | Logotipo de la pantalla de arranque |
| `app_grupo_4_final_2/src/platform.c/.h` | Inicialización de la plataforma (plantilla de Vitis) |
| `app_grupo_4_final_2/src/lscript.ld`, `CMakeLists.txt`, `UserConfig.cmake` | Enlazado y compilación |
| `cabeceras/` | Cabeceras de los drivers de los IP propios (copia de las de `hardware/IPs_filtered`) |

## Cómo compilar

1. En Vitis, *File → New Component → Platform*: nombre `plat_grupo4_final_2`, hardware `hardware/resultados/XSA_proyecto_grupo_4.xsa`, sistema operativo *standalone*, procesador `ps7_cortexa9_0`. Compilar la plataforma.
2. *File → New Component → Application*: nombre `app_grupo_4_final_2`, plataforma `plat_grupo4_final_2`, plantilla *Hello World*.
3. Sustituir la carpeta `src/` de la aplicación por la de este repositorio.
4. *Build* y *Run* sobre la PYNQ-Z2. Monitor serie a 115200 baudios.

La plataforma no se sube porque se genera a partir del XSA. El fichero `app.yaml` guarda rutas absolutas del equipo donde se creó; Vitis lo regenera al crear la aplicación.

## Funcionamiento

Interruptores (SW0, SW1):

| SW0 | SW1 | Estado |
|---|---|---|
| abajo | abajo | Configurar la aplicación (modo y duty) |
| arriba | abajo | Configurar el PI (consigna, Kp y Ki) |
| arriba | arriba | Ejecución |
| abajo | arriba | Juego de la serpiente |

Modos de ejecución:

| Modo | Comportamiento |
|---|---|
| STOP | Motor parado y reinicio del integrador del PI |
| MANUAL | El duty de los botones va directo al motor, sin PI |
| PI | Consigna de velocidad fijada con los botones |
| DISTANCIA | Consigna = 30 + 0,15·(d − 100) rpm, con d en mm (HC-SR04) |
| RADAR | El servo barre y el OLED dibuja la distancia en cada ángulo |
| VENTILADOR | Consigna = 40 + 7,5·(T − 24) rpm, con T en °C (DS18B20) |

Otros detalles:

- Bucle principal de 20 ms. El OLED se refresca por páginas (una de ocho por vuelta, imagen completa cada 160 ms).
- El regulador PI calcula en la FPGA cada 10 ms. El programa solo escribe consigna, Kp, Ki y zona muerta en formato Q16.16 (registros `0x100`–`0x10C`). Kp y Ki se ajustan en el menú (ajuste recomendado: 1,4 y 6,5); si ambos valen 0, el programa usa 0,5 y 8,6. La zona muerta se escribe a 0.
- El INA219 (corriente) se lee por I2C cada 100 ms, con funciones propias con tiempo límite para que un fallo del bus no bloquee el programa.
- El PWM del motor y de los LED RGB se programa en ciclos de reloj (`pwm_freq`), porque esos IP ya no dividen en hardware.
