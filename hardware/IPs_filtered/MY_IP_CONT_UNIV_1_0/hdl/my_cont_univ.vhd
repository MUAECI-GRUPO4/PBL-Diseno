----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 02.10.2026 12:08:45
-- Design Name: 
-- Module Name: my_cont_univ - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;
use IEEE.std_logic_unsigned.all;

entity my_cont_univ is
port (
inicio: in std_logic;
clk: in std_logic;
puls_asc: in std_logic;
puls_desc: in std_logic;
comienzo: in std_logic_vector (31 downto 0);
fin: in std_logic_vector (31 downto 0);
paso: in std_logic_vector (31 downto 0);
modo: in std_logic_vector (1 downto 0);
error: out std_logic;
contador: out std_logic_vector (31 downto 0)
 );
end my_cont_univ;

architecture Behavioral of my_cont_univ is

type estado_pulso_nombre is (RESET_ASC, PULSO_ASC, AGUANTA_ASC, RESET_DES, PULSO_DES, AGUANTA_DES);

signal estado_pulso_flanco_asc: estado_pulso_nombre;
signal estado_pulso_flanco_desc: estado_pulso_nombre;
signal pulso_positivo_asc: std_logic;
signal pulso_positivo_desc: std_logic;

signal contador_aux: std_logic_vector (31 downto 0);

signal error_comienzo: std_logic;
signal error_salto: std_logic;

begin

process(comienzo, fin)
begin
if (comienzo>fin and modo="01") or (comienzo<fin and modo="10") then
    error_comienzo<='1';
else
    error_comienzo<='0';
end if;
end process;

error<= error_comienzo;
        
process(inicio, clk)
begin
if inicio='1' then
    estado_pulso_flanco_asc<=RESET_ASC;
elsif rising_edge(clk) then
    case estado_pulso_flanco_asc is
    when RESET_ASC =>   if puls_asc='1' then
                            estado_pulso_flanco_asc<=PULSO_ASC;
                    	end if;
    when PULSO_ASC =>   estado_pulso_flanco_asc<=AGUANTA_ASC;
    when AGUANTA_ASC => if puls_asc='0' then
                            estado_pulso_flanco_asc<=RESET_ASC;
                    	end if;                                         
    when others =>  	estado_pulso_flanco_asc<=RESET_ASC;
    end case;
end if;
end process;

process(estado_pulso_flanco_asc)
begin
case estado_pulso_flanco_asc is
    when RESET_ASC => 	pulso_positivo_asc<='0';
    when PULSO_ASC => 	pulso_positivo_asc<='1';
    when AGUANTA_ASC => pulso_positivo_asc<='0';
    when others => 	pulso_positivo_asc<='0';
end case;
end process;

process(inicio, clk)
begin
if inicio='1' then
    estado_pulso_flanco_desc<=RESET_DES;
elsif rising_edge(clk) then
    case estado_pulso_flanco_desc is
    when RESET_DES =>  if puls_desc='1' then
                            estado_pulso_flanco_desc<=PULSO_DES;
                    	end if;
    when PULSO_DES =>  estado_pulso_flanco_desc<=AGUANTA_DES;
    when AGUANTA_DES =>if puls_desc='0' then
                            estado_pulso_flanco_desc<=RESET_DES;
                    	end if;                                         
    when others =>  	estado_pulso_flanco_desc<=RESET_DES;
    end case;
end if;
end process;

process(estado_pulso_flanco_desc)
begin
case estado_pulso_flanco_desc is
    when RESET_DES => 	pulso_positivo_desc<='0';
    when PULSO_DES => 	pulso_positivo_desc<='1';
    when AGUANTA_DES =>pulso_positivo_desc<='0';
    when others => 	pulso_positivo_desc<='0';
end case;
end process;

process(clk, inicio)
begin
if inicio='1' then
    contador_aux<=comienzo;
elsif rising_edge(clk) then
    case modo is
    when "00" => --NO CUENTA   
    when "01" => --CONTADOR ASCENDENTE
        if pulso_positivo_asc='1' then
            if contador_aux+paso>fin or contador_aux+paso<=comienzo then
                contador_aux<=comienzo;
            else
                contador_aux<=contador_aux+paso;
            end if;
        end if;            
    when "10" => --CONTADOR DESCENDENTE  
        if pulso_positivo_desc='1' then
            if contador_aux-paso<comienzo or (contador_aux-paso>=fin)then
                contador_aux<=fin;
            else 
                contador_aux<=contador_aux-paso;
            end if;
        end if;       
    when "11" => -- CONTADOR ASC/DES       
        if pulso_positivo_asc='1' then
            if contador_aux+paso>fin or contador_aux+paso<=comienzo then
                contador_aux<=comienzo;
            else
                contador_aux<=contador_aux+paso;
            end if;
        elsif pulso_positivo_desc='1' then
            if contador_aux-paso<comienzo or contador_aux-paso>=fin then
                contador_aux<=fin;
            else 
                contador_aux<=contador_aux-paso;
            end if;
        end if;
    end case;            
end if;
end process;

contador<=contador_aux;                    

end Behavioral;