# Pruebas

Programas de prueba usados durante el desarrollo. **No forman parte de la versión final**: la aplicación final está en `software/app_grupo_4_final_2`.

| Carpeta | Contenido |
|---|---|
| `poc/` | Prueba de concepto: script Tcl que crea el proyecto y el diagrama de bloques con todos los IP, restricciones y una aplicación que prueba cada IP por la UART. Ver `poc/LEEME.md`. |
| `oled_test/` | Prueba mínima del OLED SSD1306 por AXI IIC (alterna tres patrones). |

Aviso: la prueba de concepto es anterior a las mejoras de temporización. Escribe la frecuencia del PWM en Hz, y las versiones finales de `MY_IP_DC` y `my_ip_rgb3` esperan el periodo en ciclos de reloj.
