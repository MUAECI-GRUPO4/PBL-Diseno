## Prueba de concepto PBL Diseno - PYNQ-Z2
## Pines Pmod segun la tabla estandar de la PYNQ-Z2 (los mismos que ya usan los proyectos del grupo).
## PMODA (JA): JA1 Y18, JA2 Y19, JA3 Y16, JA4 Y17, JA7 U18, JA8 U19, JA9 W18, JA10 W19
## PMODB (JB): JB1 W14, JB2 Y14, JB3 T11, JB4 T10, JB7 V16, JB8 W16, JB9 V12, JB10 W13
## PMODB queda libre salvo JB1: se reserva para el OLED y el INA219 cuando lleguen.

## --- PMODA ---
set_property -dict {PACKAGE_PIN Y18 IOSTANDARD LVCMOS33} [get_ports {pwm_dc_motor[1]}]
set_property -dict {PACKAGE_PIN Y19 IOSTANDARD LVCMOS33} [get_ports {pwm_dc_motor[0]}]
set_property -dict {PACKAGE_PIN Y16 IOSTANDARD LVCMOS33} [get_ports echo]
set_property -dict {PACKAGE_PIN Y17 IOSTANDARD LVCMOS33} [get_ports trigger]
set_property -dict {PACKAGE_PIN U18 IOSTANDARD LVCMOS33} [get_ports hall_azul]
set_property -dict {PACKAGE_PIN U19 IOSTANDARD LVCMOS33} [get_ports hall_verde]
set_property -dict {PACKAGE_PIN W18 IOSTANDARD LVCMOS33} [get_ports ds_data_bus]
set_property -dict {PACKAGE_PIN W19 IOSTANDARD LVCMOS33} [get_ports servo_pwm]
## El DS18B20 necesita resistencia de 4k7 a 3V3 en el cable de datos
set_property PULLUP true [get_ports ds_data_bus]

## --- PMODB ---
set_property -dict {PACKAGE_PIN W14 IOSTANDARD LVCMOS33} [get_ports pulso_sal]

## --- Botones BTN0..BTN2 ---
set_property -dict {PACKAGE_PIN D19 IOSTANDARD LVCMOS33} [get_ports btn0]
set_property -dict {PACKAGE_PIN D20 IOSTANDARD LVCMOS33} [get_ports btn1]
set_property -dict {PACKAGE_PIN L20 IOSTANDARD LVCMOS33} [get_ports btn2]

## --- LEDs LD0..LD2 ---
set_property -dict {PACKAGE_PIN R14 IOSTANDARD LVCMOS33} [get_ports led0]
set_property -dict {PACKAGE_PIN P14 IOSTANDARD LVCMOS33} [get_ports led1]
set_property -dict {PACKAGE_PIN N16 IOSTANDARD LVCMOS33} [get_ports led2]

## --- LED RGB LD4 ---
set_property -dict {PACKAGE_PIN N15 IOSTANDARD LVCMOS33} [get_ports led_rgb_r]
set_property -dict {PACKAGE_PIN G17 IOSTANDARD LVCMOS33} [get_ports led_rgb_g]
set_property -dict {PACKAGE_PIN L15 IOSTANDARD LVCMOS33} [get_ports led_rgb_b]
