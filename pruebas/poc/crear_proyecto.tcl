# Prueba de concepto PBL Diseno (PYNQ-Z2): crea el proyecto Vivado con todos los IPs del catalogo.
# Uso (Vivado 2025.2, consola Tcl):   cd <esta carpeta>;  source crear_proyecto.tcl
# Sin probar en Vivado: si algo falla, el mensaje dice en que linea.
set raiz   [file normalize [file dirname [info script]]]
set nombre PoC_IPs

create_project $nombre $raiz/vivado -part xc7z020clg400-1 -force
# Placa PYNQ-Z2 (necesita los board files instalados; si no, se sigue solo con el chip)
if {[catch {set_property board_part tul.com.tw:pynq-z2:part0:1.0 [current_project]}]} {
    puts "AVISO: board files de la PYNQ-Z2 no instalados; hay que configurar el PS7 (DDR) a mano."
}
set_property ip_repo_paths $raiz/ip_repo [current_project]
update_ip_catalog -rebuild
add_files -fileset constrs_1 $raiz/pynq_z2_poc.xdc

create_bd_design design_1

# ---------- Procesador, reset e interconexion ----------
set ps [create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7:5.5 processing_system7_0]
catch {apply_bd_automation -rule xilinx.com:bd_rule:processing_system7 \
    -config {make_external "FIXED_IO, DDR" apply_board_preset "1" Master "Disable" Slave "Disable"} $ps}
set_property -dict [list CONFIG.PCW_USE_M_AXI_GP0 {1} CONFIG.PCW_FPGA0_PERIPHERAL_FREQMHZ {100}] $ps

set rst [create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 rst_ps7_0_100M]
connect_bd_net [get_bd_pins $ps/FCLK_CLK0]    [get_bd_pins $rst/slowest_sync_clk]
connect_bd_net [get_bd_pins $ps/FCLK_RESET0_N] [get_bd_pins $rst/ext_reset_in]
connect_bd_net [get_bd_pins $ps/FCLK_CLK0]    [get_bd_pins $ps/M_AXI_GP0_ACLK]

# ---------- Lista de IPs: {tipo instancia} (nombres como los que Vivado pone solo, para que XPAR_* coincida con el codigo del grupo) ----------
set lista {
    {MY_IP_DC                MY_IP_DC_0}
    {MI_IP_FILTRO_2909       MI_IP_FILTRO_2909_0}
    {MI_IP_FILTRO_2909       MI_IP_FILTRO_2909_1}
    {MY_IP_hall_dec          MY_IP_hall_dec_0}
    {MY_IP_FILTRO_REBOTE     MY_IP_FILTRO_REBOTE_0}
    {MY_IP_FLANCOS           MY_IP_FLANCOS_0}
    {MY_IP_DETECTOR_FLANCOS  MY_IP_DETECTOR_FLANCOS_0}
    {my_ip_contador          my_ip_contador_0}
    {MY_IP_CONTADOR_UNIVERSAL MY_IP_CONTADOR_UNIVERSAL_0}
    {MY_IP_contpulso         MY_IP_contpulso_0}
    {MY_IP_PWM               MY_IP_PWM_0}
    {MY_IP_SERVO             MY_IP_SERVO_0}
    {my_ip_ds18b20           my_ip_ds18b20_0}
    {my_ip_hcsr04            my_ip_hcsr04_0}
    {my_ip_rgb               my_ip_rgb_0}
    {my_ip_rgb               my_ip_rgb_1}
    {my_ip_rgb               my_ip_rgb_2}
}
set n [llength $lista]

set smc [create_bd_cell -type ip -vlnv xilinx.com:ip:smartconnect:1.0 axi_smc]
set_property -dict [list CONFIG.NUM_SI {1} CONFIG.NUM_MI $n] $smc
connect_bd_net [get_bd_pins $ps/FCLK_CLK0]        [get_bd_pins $smc/aclk]
connect_bd_net [get_bd_pins $rst/peripheral_aresetn] [get_bd_pins $smc/aresetn]
connect_bd_intf_net [get_bd_intf_pins $ps/M_AXI_GP0] [get_bd_intf_pins $smc/S00_AXI]

set i 0
foreach par $lista {
    lassign $par tipo inst
    set c [create_bd_cell -type ip -vlnv xilinx.com:user:$tipo:1.0 $inst]
    connect_bd_intf_net [get_bd_intf_pins $smc/M[format %02d $i]_AXI] [get_bd_intf_pins $c/S00_AXI]
    connect_bd_net [get_bd_pins $ps/FCLK_CLK0]           [get_bd_pins $c/s00_axi_aclk]
    connect_bd_net [get_bd_pins $rst/peripheral_aresetn] [get_bd_pins $c/s00_axi_aresetn]
    incr i
}

# ---------- Pines externos ----------
create_bd_port -dir O -from 1 -to 0 pwm_dc_motor
foreach p {trigger servo_pwm pulso_sal led0 led1 led2 led_rgb_r led_rgb_g led_rgb_b} { create_bd_port -dir O $p }
foreach p {echo hall_azul hall_verde btn0 btn1 btn2} { create_bd_port -dir I $p }
create_bd_port -dir IO ds_data_bus

# Motor DC
connect_bd_net [get_bd_pins MY_IP_DC_0/pwm_dc_motor] [get_bd_ports pwm_dc_motor]
# Hall: cada senal pasa por su filtro antes del IP de velocidad (como en el proyecto del grupo)
connect_bd_net [get_bd_ports hall_azul]  [get_bd_pins MI_IP_FILTRO_2909_0/entrada]
connect_bd_net [get_bd_ports hall_verde] [get_bd_pins MI_IP_FILTRO_2909_1/entrada]
connect_bd_net [get_bd_pins MI_IP_FILTRO_2909_0/salida_pin] [get_bd_pins MY_IP_hall_dec_0/hall_azul_filtro]
connect_bd_net [get_bd_pins MI_IP_FILTRO_2909_1/salida_pin] [get_bd_pins MY_IP_hall_dec_0/hall_verde_filtro]
# BTN0: filtro de rebotes -> contador y LED0; el pulso crudo va a flancos, detector y tiempo entre pulsos
connect_bd_net [get_bd_ports btn0] [get_bd_pins MY_IP_FILTRO_REBOTE_0/entrada] \
    [get_bd_pins MY_IP_FLANCOS_0/entrada] [get_bd_pins MY_IP_DETECTOR_FLANCOS_0/entrada] \
    [get_bd_pins MY_IP_contpulso_0/entrada]
connect_bd_net [get_bd_pins MY_IP_FILTRO_REBOTE_0/salida_pin] [get_bd_pins my_ip_contador_0/entrada] [get_bd_ports led0]
connect_bd_net [get_bd_pins MY_IP_FLANCOS_0/puls]             [get_bd_ports led1]
connect_bd_net [get_bd_pins MY_IP_DETECTOR_FLANCOS_0/puls]    [get_bd_ports led2]
# BTN1 / BTN2: contador universal ascendente y descendente
connect_bd_net [get_bd_ports btn1] [get_bd_pins MY_IP_CONTADOR_UNIVERSAL_0/puls_asc]
connect_bd_net [get_bd_ports btn2] [get_bd_pins MY_IP_CONTADOR_UNIVERSAL_0/puls_desc]
# Salidas PWM, sensores y LED RGB
connect_bd_net [get_bd_pins MY_IP_PWM_0/pulso_sal]    [get_bd_ports pulso_sal]
connect_bd_net [get_bd_pins MY_IP_SERVO_0/servo_pwm]  [get_bd_ports servo_pwm]
connect_bd_net [get_bd_pins my_ip_ds18b20_0/ds_data_bus] [get_bd_ports ds_data_bus]
connect_bd_net [get_bd_ports echo]    [get_bd_pins my_ip_hcsr04_0/echo]
connect_bd_net [get_bd_pins my_ip_hcsr04_0/trigger] [get_bd_ports trigger]
connect_bd_net [get_bd_pins my_ip_rgb_0/pwm_rgb] [get_bd_ports led_rgb_r]
connect_bd_net [get_bd_pins my_ip_rgb_1/pwm_rgb] [get_bd_ports led_rgb_g]
connect_bd_net [get_bd_pins my_ip_rgb_2/pwm_rgb] [get_bd_ports led_rgb_b]

# ---------- Direcciones, validacion y envoltorio ----------
assign_bd_address
validate_bd_design
save_bd_design
make_wrapper -files [get_files $raiz/vivado/$nombre.srcs/sources_1/bd/design_1/design_1.bd] -top
add_files -norecurse $raiz/vivado/$nombre.gen/sources_1/bd/design_1/hdl/design_1_wrapper.v
set_property top design_1_wrapper [current_fileset]
update_compile_order -fileset sources_1

puts "Proyecto listo. Siguiente: Generate Bitstream y File > Export > Export Hardware (con bitstream) para Vitis."
puts "Mapa de direcciones: abrir la pestana Address Editor del diagrama."
# Para lanzar todo seguido, quitar el # de las dos lineas siguientes:
# launch_runs impl_1 -to_step write_bitstream -jobs 4
# wait_on_run impl_1
