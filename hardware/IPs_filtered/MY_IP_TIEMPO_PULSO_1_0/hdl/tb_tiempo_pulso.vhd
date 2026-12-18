library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity tb_my_cuenta_tiempo is
-- Testbench entity has no ports
end tb_my_cuenta_tiempo;

architecture Behavioral of tb_my_cuenta_tiempo is

    -- Component declaration matching Unit Under Test (UUT)
    component my_ip_pulso_hold
        port(
            clk       : in  std_logic;
            inicio    : in  std_logic;
            entrada   : in  std_logic;
            ready     : out std_logic;
            ready_ack : in  std_logic;
            tiempo    : out std_logic_vector (31 downto 0)
        );
    end component;

    -- Signal Declarations
    signal clk       : std_logic := '0';
    signal inicio    : std_logic := '0';
    signal entrada   : std_logic := '0';
    signal ready     : std_logic;
    signal ready_ack : std_logic := '0';
    signal tiempo    : std_logic_vector (31 downto 0);

    -- Standard 100 MHz clock definition (10 ns period)
    constant CLK_PERIOD : time := 10 ns;

begin

    -- Instantiate the Unit Under Test (UUT)
    uut: my_ip_pulso_hold
        port map (
            clk       => clk,
            inicio    => inicio,
            entrada   => entrada,
            ready     => ready,
            ready_ack => ready_ack,
            tiempo    => tiempo
        );

    -- Free-running clock process (Standard for Xilinx Vivado XSim)
    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    -- Stimulus process
    stim_proc: process
    begin
        ------------------------------------------------------------------
        -- Scenario 1: Reset Condition
        ------------------------------------------------------------------
        inicio    <= '1';
        entrada   <= '0';
        ready_ack <= '0';
        wait for 100 ns;

        inicio <= '0';
        wait for 1 us;

        ------------------------------------------------------------------
        -- Scenario 2: First Button Press (Simulate a 15 us pulse)
        ------------------------------------------------------------------
        entrada <= '1';      -- Press button
        wait for 15 us;      -- Hold for 15 microseconds (15 ticks)

        entrada <= '0';      -- Release button
        wait for 5 us;       -- Observe ready output asserting '1'

        -- Acknowledge pulse duration read
        ready_ack <= '1';
        wait for 2 us;
        ready_ack <= '0';
        wait for 5 us;

        ------------------------------------------------------------------
        -- Scenario 3: Second Button Press (Simulate a 40 us pulse)
        ------------------------------------------------------------------
        entrada <= '1';      -- Press button again
        wait for 40 us;      -- Hold for 40 microseconds (40 ticks)

        entrada <= '0';      -- Release button
        wait for 5 us;

        -- Acknowledge second read
        ready_ack <= '1';
        wait for 2 us;
        ready_ack <= '0';
        wait for 5 us;

        ------------------------------------------------------------------
        -- End of Simulation
        ------------------------------------------------------------------
        -- This assertion automatically pauses Vivado's "Run All" execution
        --assert false report "Simulation Completed Successfully" severity failure;
        wait;
    end process;

end Behavioral;