--Copyright 1986-2022 Xilinx, Inc. All Rights Reserved.
--Copyright 2022-2025 Advanced Micro Devices, Inc. All Rights Reserved.
----------------------------------------------------------------------------------
--Tool Version: Vivado v.2025.2 (win64) Build 6299465 Fri Nov 14 19:35:11 GMT 2025
--Date        : Mon Dec 14 16:54:47 2026
--Host        : muaeci6 running 64-bit major release  (build 9200)
--Command     : generate_target design_1_wrapper.bd
--Design      : design_1_wrapper
--Purpose     : IP block netlist
----------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
library UNISIM;
use UNISIM.VCOMPONENTS.ALL;
entity design_1_wrapper is
  port (
    DDR_addr : inout STD_LOGIC_VECTOR ( 14 downto 0 );
    DDR_ba : inout STD_LOGIC_VECTOR ( 2 downto 0 );
    DDR_cas_n : inout STD_LOGIC;
    DDR_ck_n : inout STD_LOGIC;
    DDR_ck_p : inout STD_LOGIC;
    DDR_cke : inout STD_LOGIC;
    DDR_cs_n : inout STD_LOGIC;
    DDR_dm : inout STD_LOGIC_VECTOR ( 3 downto 0 );
    DDR_dq : inout STD_LOGIC_VECTOR ( 31 downto 0 );
    DDR_dqs_n : inout STD_LOGIC_VECTOR ( 3 downto 0 );
    DDR_dqs_p : inout STD_LOGIC_VECTOR ( 3 downto 0 );
    DDR_odt : inout STD_LOGIC;
    DDR_ras_n : inout STD_LOGIC;
    DDR_reset_n : inout STD_LOGIC;
    DDR_we_n : inout STD_LOGIC;
    FIXED_IO_ddr_vrn : inout STD_LOGIC;
    FIXED_IO_ddr_vrp : inout STD_LOGIC;
    FIXED_IO_mio : inout STD_LOGIC_VECTOR ( 53 downto 0 );
    FIXED_IO_ps_clk : inout STD_LOGIC;
    FIXED_IO_ps_porb : inout STD_LOGIC;
    FIXED_IO_ps_srstb : inout STD_LOGIC;
    IIC_INA_scl_io : inout STD_LOGIC;
    IIC_INA_sda_io : inout STD_LOGIC;
    IIC_OLED_scl_io : inout STD_LOGIC;
    IIC_OLED_sda_io : inout STD_LOGIC;
    btn_mas : in STD_LOGIC;
    btn_menos : in STD_LOGIC;
    btn_reg : in STD_LOGIC;
    btn_vis : in STD_LOGIC;
    ds_data_bus_0 : inout STD_LOGIC;
    echo_0 : in STD_LOGIC;
    hall_azul : in STD_LOGIC;
    hall_verde : in STD_LOGIC;
    pwm_dc_motor_0 : out STD_LOGIC_VECTOR ( 1 downto 0 );
    pwm_rgb_0 : out STD_LOGIC_VECTOR ( 2 downto 0 );
    pwm_rgb_1 : out STD_LOGIC_VECTOR ( 2 downto 0 );
    servo_pwm_0 : out STD_LOGIC;
    switch : in STD_LOGIC;
    switch_1 : in STD_LOGIC;
    trigger_0 : out STD_LOGIC
  );
end design_1_wrapper;

architecture STRUCTURE of design_1_wrapper is
  component design_1 is
  port (
    DDR_cas_n : inout STD_LOGIC;
    DDR_cke : inout STD_LOGIC;
    DDR_ck_n : inout STD_LOGIC;
    DDR_ck_p : inout STD_LOGIC;
    DDR_cs_n : inout STD_LOGIC;
    DDR_reset_n : inout STD_LOGIC;
    DDR_odt : inout STD_LOGIC;
    DDR_ras_n : inout STD_LOGIC;
    DDR_we_n : inout STD_LOGIC;
    DDR_ba : inout STD_LOGIC_VECTOR ( 2 downto 0 );
    DDR_addr : inout STD_LOGIC_VECTOR ( 14 downto 0 );
    DDR_dm : inout STD_LOGIC_VECTOR ( 3 downto 0 );
    DDR_dq : inout STD_LOGIC_VECTOR ( 31 downto 0 );
    DDR_dqs_n : inout STD_LOGIC_VECTOR ( 3 downto 0 );
    DDR_dqs_p : inout STD_LOGIC_VECTOR ( 3 downto 0 );
    FIXED_IO_mio : inout STD_LOGIC_VECTOR ( 53 downto 0 );
    FIXED_IO_ddr_vrn : inout STD_LOGIC;
    FIXED_IO_ddr_vrp : inout STD_LOGIC;
    FIXED_IO_ps_srstb : inout STD_LOGIC;
    FIXED_IO_ps_clk : inout STD_LOGIC;
    FIXED_IO_ps_porb : inout STD_LOGIC;
    IIC_INA_scl_i : in STD_LOGIC;
    IIC_INA_scl_o : out STD_LOGIC;
    IIC_INA_scl_t : out STD_LOGIC;
    IIC_INA_sda_i : in STD_LOGIC;
    IIC_INA_sda_o : out STD_LOGIC;
    IIC_INA_sda_t : out STD_LOGIC;
    IIC_OLED_scl_i : in STD_LOGIC;
    IIC_OLED_scl_o : out STD_LOGIC;
    IIC_OLED_scl_t : out STD_LOGIC;
    IIC_OLED_sda_i : in STD_LOGIC;
    IIC_OLED_sda_o : out STD_LOGIC;
    IIC_OLED_sda_t : out STD_LOGIC;
    servo_pwm_0 : out STD_LOGIC;
    echo_0 : in STD_LOGIC;
    trigger_0 : out STD_LOGIC;
    hall_azul : in STD_LOGIC;
    hall_verde : in STD_LOGIC;
    switch : in STD_LOGIC;
    btn_menos : in STD_LOGIC;
    btn_vis : in STD_LOGIC;
    btn_mas : in STD_LOGIC;
    btn_reg : in STD_LOGIC;
    pwm_dc_motor_0 : out STD_LOGIC_VECTOR ( 1 downto 0 );
    ds_data_bus_0 : inout STD_LOGIC;
    switch_1 : in STD_LOGIC;
    pwm_rgb_0 : out STD_LOGIC_VECTOR ( 2 downto 0 );
    pwm_rgb_1 : out STD_LOGIC_VECTOR ( 2 downto 0 )
  );
  end component design_1;
  component IOBUF is
  port (
    I : in STD_LOGIC;
    O : out STD_LOGIC;
    T : in STD_LOGIC;
    IO : inout STD_LOGIC
  );
  end component IOBUF;
  signal IIC_INA_scl_i : STD_LOGIC;
  signal IIC_INA_scl_o : STD_LOGIC;
  signal IIC_INA_scl_t : STD_LOGIC;
  signal IIC_INA_sda_i : STD_LOGIC;
  signal IIC_INA_sda_o : STD_LOGIC;
  signal IIC_INA_sda_t : STD_LOGIC;
  signal IIC_OLED_scl_i : STD_LOGIC;
  signal IIC_OLED_scl_o : STD_LOGIC;
  signal IIC_OLED_scl_t : STD_LOGIC;
  signal IIC_OLED_sda_i : STD_LOGIC;
  signal IIC_OLED_sda_o : STD_LOGIC;
  signal IIC_OLED_sda_t : STD_LOGIC;
begin
IIC_INA_scl_iobuf: component IOBUF
     port map (
      I => IIC_INA_scl_o,
      IO => IIC_INA_scl_io,
      O => IIC_INA_scl_i,
      T => IIC_INA_scl_t
    );
IIC_INA_sda_iobuf: component IOBUF
     port map (
      I => IIC_INA_sda_o,
      IO => IIC_INA_sda_io,
      O => IIC_INA_sda_i,
      T => IIC_INA_sda_t
    );
IIC_OLED_scl_iobuf: component IOBUF
     port map (
      I => IIC_OLED_scl_o,
      IO => IIC_OLED_scl_io,
      O => IIC_OLED_scl_i,
      T => IIC_OLED_scl_t
    );
IIC_OLED_sda_iobuf: component IOBUF
     port map (
      I => IIC_OLED_sda_o,
      IO => IIC_OLED_sda_io,
      O => IIC_OLED_sda_i,
      T => IIC_OLED_sda_t
    );
design_1_i: component design_1
     port map (
      DDR_addr(14 downto 0) => DDR_addr(14 downto 0),
      DDR_ba(2 downto 0) => DDR_ba(2 downto 0),
      DDR_cas_n => DDR_cas_n,
      DDR_ck_n => DDR_ck_n,
      DDR_ck_p => DDR_ck_p,
      DDR_cke => DDR_cke,
      DDR_cs_n => DDR_cs_n,
      DDR_dm(3 downto 0) => DDR_dm(3 downto 0),
      DDR_dq(31 downto 0) => DDR_dq(31 downto 0),
      DDR_dqs_n(3 downto 0) => DDR_dqs_n(3 downto 0),
      DDR_dqs_p(3 downto 0) => DDR_dqs_p(3 downto 0),
      DDR_odt => DDR_odt,
      DDR_ras_n => DDR_ras_n,
      DDR_reset_n => DDR_reset_n,
      DDR_we_n => DDR_we_n,
      FIXED_IO_ddr_vrn => FIXED_IO_ddr_vrn,
      FIXED_IO_ddr_vrp => FIXED_IO_ddr_vrp,
      FIXED_IO_mio(53 downto 0) => FIXED_IO_mio(53 downto 0),
      FIXED_IO_ps_clk => FIXED_IO_ps_clk,
      FIXED_IO_ps_porb => FIXED_IO_ps_porb,
      FIXED_IO_ps_srstb => FIXED_IO_ps_srstb,
      IIC_INA_scl_i => IIC_INA_scl_i,
      IIC_INA_scl_o => IIC_INA_scl_o,
      IIC_INA_scl_t => IIC_INA_scl_t,
      IIC_INA_sda_i => IIC_INA_sda_i,
      IIC_INA_sda_o => IIC_INA_sda_o,
      IIC_INA_sda_t => IIC_INA_sda_t,
      IIC_OLED_scl_i => IIC_OLED_scl_i,
      IIC_OLED_scl_o => IIC_OLED_scl_o,
      IIC_OLED_scl_t => IIC_OLED_scl_t,
      IIC_OLED_sda_i => IIC_OLED_sda_i,
      IIC_OLED_sda_o => IIC_OLED_sda_o,
      IIC_OLED_sda_t => IIC_OLED_sda_t,
      btn_mas => btn_mas,
      btn_menos => btn_menos,
      btn_reg => btn_reg,
      btn_vis => btn_vis,
      ds_data_bus_0 => ds_data_bus_0,
      echo_0 => echo_0,
      hall_azul => hall_azul,
      hall_verde => hall_verde,
      pwm_dc_motor_0(1 downto 0) => pwm_dc_motor_0(1 downto 0),
      pwm_rgb_0(2 downto 0) => pwm_rgb_0(2 downto 0),
      pwm_rgb_1(2 downto 0) => pwm_rgb_1(2 downto 0),
      servo_pwm_0 => servo_pwm_0,
      switch => switch,
      switch_1 => switch_1,
      trigger_0 => trigger_0
    );
end STRUCTURE;
