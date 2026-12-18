library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
--use IEEE.std_logic_unsigned.all;
 
entity my_ip_pulso_hold is
port(
clk: in std_logic;
inicio: in std_logic;
entrada: in std_logic;
ready: out std_logic;
ready_ack: in std_logic;
tiempo: out std_logic_vector (31 downto 0)
);
end my_ip_pulso_hold;
 
architecture Behavioral of my_ip_pulso_hold is

signal cont_1MHz:integer range 0 to 100;
 
signal contador_base: integer range 0 to 100_000_000;
type estado_cuenta_nombre is (START, PULS_INI, PULS_FIN);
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
	Contador_base<=0;
	tiempo<="00000000000000000000000000000000";
	ready<='0';
elsif rising_edge(clk) then
    if cont_1MHz=0 then
	case estado_cuenta is
	when START => Contador_base<=0;
		ready<='0';
		if entrada = '1' AND ready_ack = '0' then
			estado_cuenta <= PULS_INI;
		else
			estado_cuenta <= START;
		end if;
	when PULS_INI => Contador_base <= Contador_base + 1;
			ready<='0';
			if entrada = '1' then
				estado_cuenta <= PULS_INI;
			else
				estado_cuenta <= PULS_FIN;
			end if;
  
	when PULS_FIN => Contador_base <= Contador_base;
			tiempo<=std_logic_vector(to_unsigned(contador_base, 32));
			ready<='1';
			if ready_ack = '0' then
				estado_cuenta <= PULS_FIN;
			else
				estado_cuenta <= START;
			end if;

	when others =>  estado_cuenta<=START;
                	contador_base<=0;
			tiempo<="00000000000000000000000000000000";			
	end case;
	end if;
end if;
end process;

end Behavioral;

