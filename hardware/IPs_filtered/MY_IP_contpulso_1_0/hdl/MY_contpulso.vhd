library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
 
entity my_cuenta_tiempo is
port(
clk: in std_logic;
inicio: in std_logic;
entrada: in std_logic;
ready: out std_logic;
ready_ack: in std_logic;
tiempo: out std_logic_vector (31 downto 0)
);
end my_cuenta_tiempo;
 
architecture Behavioral of my_cuenta_tiempo is

signal cont_1MHz:integer range 0 to 100;
 
signal contador_base: integer range 0 to 100_000_000;
type estado_cuenta_nombre is (START, PULS_1_0, PULS_0_0, PULS_FIN, PULS_1);
signal estado_cuenta: estado_cuenta_nombre;

begin

process(clk, inicio)
begin
if inicio='1' then
    cont_1MHz<=0;
elsif rising_edge(clk) then
    if cont_1MHz=100-1 then
        cont_1MHz<=0;
    else
        cont_1MHz<=cont_1MHz+1;
    end if;
end if;
end process;   

process(clk, inicio)
begin
if inicio='1' then
    estado_cuenta<=START;
    contador_base<=0;
    tiempo<="00000000000000000000000000000000";
    ready<='0';
elsif rising_edge(clk) then
    if ready_ack='1' then
        ready<='0';
    end if;
    if cont_1MHz=0 then
       case estado_cuenta is
       when START => 
                    contador_base<=0;
                    if entrada='1' then
                        estado_cuenta<=PULS_1_0;
                    end if;

       when PULS_1_0 =>  
                    contador_base<=contador_base+1;
                    if entrada='0' then
                        estado_cuenta<=PULS_0_0;
                    end if;

       when PULS_0_0 =>  
                    contador_base<=contador_base+1;
                    if entrada='1' then
                        estado_cuenta<=PULS_FIN;
                    end if;

       when PULS_FIN => 
                    tiempo<=std_logic_vector(to_unsigned(contador_base, 32));
                    ready<='1';
                    estado_cuenta<=PULS_1;

       when PULS_1 => 
                    tiempo<=std_logic_vector(to_unsigned(contador_base, 32));
                    if entrada='0' then
                        estado_cuenta<=START;
                    end if;

       when others =>  estado_cuenta<=START;
                    contador_base<=0;
                    tiempo<="00000000000000000000000000000000";               
       end case;
    end if;
end if;
end process;

end Behavioral;