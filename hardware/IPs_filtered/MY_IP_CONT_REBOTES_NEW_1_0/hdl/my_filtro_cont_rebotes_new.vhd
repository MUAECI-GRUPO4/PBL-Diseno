----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 01.10.2026 13:44:15
-- Design Name: 
-- Module Name: my_filtro_cont_rebotes_new - Behavioral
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
use IEEE.std_logic_1164.all; 
use IEEE.numeric_std.all; 
--use IEEE.std_logic_unsigned.all; 

entity my_filtro_rebotes is 
Port ( 
clk: in std_logic; 
inicio: in std_logic; 
entrada: in std_logic; 
ventana_filtrado_us: in std_logic_vector (19 downto 0); 
salida_filtrada: out std_logic; 
salida_pin: out std_logic;
num_rebotes: out std_logic_vector (31 downto 0) 
 ); 
end my_filtro_rebotes; 

architecture Behavioral of my_filtro_rebotes is 

signal cont_filtro: integer range 0 to 100000000; --1 cs a 100 MHz son 1000000 
type estado_nombre_filtro is (START_1, PULSO_1, START_0, PULSO_0); 
 
signal estado_filtro: estado_nombre_filtro; 
signal ventana_filtrado_entero_flancos: integer range 0 to 1000000; 
signal num_rebotes_ent: integer range 0 to 1000000;

signal freq_1MHz: integer range 0 to 100; 

-- MANUAL EDIT: sincronizador de 2 flip-flops para la entrada asincrona
signal entrada_s1: std_logic := '0';
signal entrada_s2: std_logic := '0';
attribute ASYNC_REG: string;
attribute ASYNC_REG of entrada_s1: signal is "TRUE";
attribute ASYNC_REG of entrada_s2: signal is "TRUE";

begin 

ventana_filtrado_entero_flancos<=to_integer(unsigned(ventana_filtrado_us)); 

-- MANUAL EDIT: la entrada (boton, interruptor o Hall) cambia en cualquier
-- momento. Pasa por 2 flip-flops antes de llegar a la maquina de estados.
process(clk)
begin 
if rising_edge(clk) then
    entrada_s1<=entrada;      -- puede quedar metaestable un instante
    entrada_s2<=entrada_s1;   -- ya estable: es la que usa el filtro
end if;
end process;

process(clk, inicio) 
begin 
if inicio='1' then 
    freq_1MHz<=0; 
elsif rising_edge(clk) then 
    if freq_1MHz=100-1 then 
        freq_1MHz<=0; 
    else    
        freq_1MHz<=freq_1MHz+1; 
    end if; 
end if;     
end process;                 
 
process(clk, inicio) 
begin 
if inicio='1' then 
    estado_filtro<=PULSO_0; 
    cont_filtro<=0;
    num_rebotes_ent<=0;
    num_rebotes<="00000000000000000000000000000000"; 
elsif rising_edge(clk) then 
    if freq_1MHz=0 then 
        case estado_filtro is 
        when PULSO_0 =>     cont_filtro<=0; 
                            if entrada_s2='1' then 
                                estado_filtro<=START_1; 
                                --num_rebotes<="00000000000000000000000000000000"; 
                            end if;                         
        when START_1 =>     if entrada_s2='0' then 
                                estado_filtro<=PULSO_0;
                                num_rebotes_ent<=num_rebotes_ent+1; 
                            else 
                                if cont_filtro>=ventana_filtrado_entero_flancos then 
                                    estado_filtro<=PULSO_1;
                                    num_rebotes<=std_logic_vector(to_unsigned(num_rebotes_ent, 32));
                                    num_rebotes_ent<=0; 
                                else 
                                    cont_filtro<=cont_filtro+1; 
                                    estado_filtro<=START_1;                            
                                end if; 
                            end if;                                                                                                  
        when PULSO_1 =>     cont_filtro<=0; 
                            if entrada_s2='0' then 
                                estado_filtro<=START_0; 
                                --num_rebotes<="00000000000000000000000000000000";                                 
                            end if;                         
        when START_0 =>     if entrada_s2='1' then 
                                estado_filtro<=PULSO_1;
                                num_rebotes_ent<=num_rebotes_ent+1;                   
                            else 
                                if cont_filtro>=ventana_filtrado_entero_flancos then 
                                    estado_filtro<=PULSO_0; 
                                    num_rebotes<=std_logic_vector(to_unsigned(num_rebotes_ent, 32));
                                    num_rebotes_ent<=0;                                                                                                     
                                else 
                                    cont_filtro<=cont_filtro+1; 
                                    estado_filtro<=START_0;
                                end if; 
                            end if;                                                                                                                                                                                                    
        when others =>      estado_filtro<=PULSO_0; 
                            cont_filtro<=0;
                            num_rebotes_ent<=0;
                            num_rebotes<="00000000000000000000000000000000";                                  
        end case; 
    end if;     
end if; 
end process; 

process(estado_filtro) 
begin 
case estado_filtro is 
when PULSO_0 =>  
                salida_pin<='0'; 
                salida_filtrada<='0'; 
when START_1 =>    
                salida_pin<='0'; 
                salida_filtrada<='0'; 
when PULSO_1 =>    
                salida_pin<='1'; 
                salida_filtrada<='1';                
when START_0 =>    
                salida_pin<='1'; 
                salida_filtrada<='1';                 
when others =>   
                salida_pin<='0'; 
                salida_filtrada<='0';                 
end case; 
end process; 
 
end Behavioral;
