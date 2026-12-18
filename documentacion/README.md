# Documentación

Documentos del proyecto final del Grupo 4. Describen la versión publicada en este repositorio, salvo los de `4_desarrollo/`, que son anteriores.

| Documento | Contenido | Autor |
|---|---|---|
| [1_entrega/Grupo4_hoja.pdf](1_entrega/Grupo4_hoja.pdf) | Hoja de datos del proyecto, revisada el 18/12/2026 | Grupo 4 |
| [1_entrega/Grupo4_descripcion_proyecto.pdf](1_entrega/Grupo4_descripcion_proyecto.pdf) | Descripción corta, novedades y reparto del trabajo, revisada el 18/12/2026 | Grupo 4 |
| [2_catalogo_ips/Catalogo_de_IPs_v4.pdf](2_catalogo_ips/Catalogo_de_IPs_v4.pdf) | Uso de cada IP: puertos, registros, precauciones, direcciones y pines | Daniel López |
| [3_regulador/memoria_regulador.pdf](3_regulador/memoria_regulador.pdf) | Modelo del motor, diseño y ajuste del PI, ensayos en placa | Daniel Gutiérrez |

El modo de uso (interruptores, botones y modos) está en [software/README.md](../software/README.md).

**Memoria del regulador.** Los ensayos en placa son del 30/11/2026, con Kp = 1,4, Ki = 6,5 y zona muerta del 20 %. La ocupación y el margen de tiempos de su apartado 9.3 son de una implementación anterior; los de la versión final están en [hardware/README.md](../hardware/README.md).

## Documentos de desarrollo

Se conservan como registro del proceso. Si un dato no coincide, vale el del catálogo v4.

| Documento | Contenido | Autor | Diferencias con la versión final |
|---|---|---|---|
| [4_desarrollo/Guia_visual_mejoras_IPs_y_codigo_C.pdf](4_desarrollo/Guia_visual_mejoras_IPs_y_codigo_C.pdf) | Las siete mejoras de los IP y el programa en C, en dibujos (14/12/2026) | Sergio Ávila | Escrita antes de regenerar el proyecto; las mejoras ya están en la implementación final |
| [4_desarrollo/MY_IP_MOD_SELECT_2_documentacion.pdf](4_desarrollo/MY_IP_MOD_SELECT_2_documentacion.pdf) | Autómata de modos, menú y registros del selector (26/11/2026) | Sergio Ávila | La consigna va ahora de 0 a 100 rpm en pasos de 10, y el IP añade los puertos `pwm_pi` y `pwm_out` |
| [4_desarrollo/Informe_de_estado_30nov.pdf](4_desarrollo/Informe_de_estado_30nov.pdf) | Estado del proyecto en la prueba de concepto (30/11/2026) | Grupo 4 | El PI era por software y el diseño no cumplía tiempos |
