library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
use IEEE.std_logic_unsigned.all;

entity my_hcsr04 is
port(
clk: in std_logic; -- al ser con ARM es de 100 MHz, no de 125 MHz
reset: in std_logic;
echo: in std_logic;
dist_mm: out std_logic_vector (15 downto 0);
fuera_rango: out std_logic;
trigger: out std_logic
);
end my_hcsr04;

architecture Behavioral of my_hcsr04 is

signal reloj_1mhz: integer range 0 to 100;
signal cont_us_ciclo: integer range 0 to 100000; 
type estado_nombre_hcsr04 is (INICIO, DISPARO, ESPERA_ECHO, CUENTA_ECHO, CALCULO, AGUANTA);--INICIO, AGUANTA, DISPARO, OCHO_PULSOS, CUENTA, CALCULO, FINAL);
signal estado: estado_nombre_hcsr04;
signal cont_us_echo: integer range 0 to 40000;
-- MANUAL EDIT: contador de distancia sin division. El sonido recorre 1 mm
-- (ida y vuelta) en 5,8 us = 580 ciclos de 100 MHz: cada 580 ciclos de eco = 1 mm.
signal presc_mm: integer range 0 to 579;
signal cont_mm: integer range 0 to 65535;

begin

-- reducimos la frecuencia a un 1 MHz para que todo sea más evidente
process(clk, reset)
begin
if rising_edge(clk) then
    if reset='1' then
        reloj_1mhz<=0;
     else
        if reloj_1mhz=100-1 then  -- MANUAL EDIT: 0..99 = 100 ciclos = 1 us exacto (antes 101)
            reloj_1mhz<=0;
        else
            reloj_1mhz<=reloj_1mhz+1;
        end if;
     end if;
end if;
end process;

process(clk, reset)
begin
if rising_edge(clk) then
    if reset='1' then
        estado<=INICIO;
        cont_us_ciclo<=0;
        cont_us_echo<=0;
        fuera_rango<='0';
    else
    if reloj_1mhz=0 then
    case estado is
    when INICIO =>
        -- aunque fuera rango sea 1, calcula una dist. CUIDADO en la IP.
        dist_mm<=std_logic_vector(to_unsigned(cont_mm, 16));  -- MANUAL EDIT: antes cont_us_echo*10/58
        cont_us_ciclo<=0;
        cont_us_echo<=0;
 fuera_rango<='0';
        estado<=DISPARO;
        
    when DISPARO => --da tiempo para generar el trigger mientras espera ECHO=1
        cont_us_ciclo<=cont_us_ciclo+1;
        if cont_us_ciclo>=(10-1) then --el > es por seguridad
            estado<=ESPERA_ECHO;
        end if;
    
    when ESPERA_ECHO =>
        cont_us_ciclo<=cont_us_ciclo+1;
        if echo='1' then
            estado<=CUENTA_ECHO;
        elsif cont_us_ciclo>=(10+38000)-1 then --el > es por seguridad
            estado<=AGUANTA;
            fuera_rango<='1';
        end if;    

    when CUENTA_ECHO =>        
        cont_us_ciclo<=cont_us_ciclo+1;
        cont_us_echo<=cont_us_echo+1;
        if echo='0' then
            fuera_rango<='0';
            estado<=AGUANTA;
        elsif cont_us_ciclo>=(10+38000)-1 then --el > es por seguridad
            fuera_rango<='1';
            estado<=AGUANTA;
        end if;        
    
    when AGUANTA =>
        cont_us_ciclo<=cont_us_ciclo+1;
        if cont_us_ciclo>=(10+70000)-1 then --el > es por seguridad
            estado<=INICIO;
        end if;
    
    when others =>
        estado<=INICIO;
        cont_us_ciclo<=0;
        cont_us_echo<=0;
        fuera_rango<='0';
    end case;
    end if;
    end if;
end if;
end process;

-- MANUAL EDIT: cuenta milimetros mientras el eco esta a 1.
-- Se pone a 0 al disparar (DISPARO); INICIO lo copia a dist_mm en la vuelta siguiente.
process(clk)
begin
if rising_edge(clk) then
    if reset='1' or estado=DISPARO then
        presc_mm<=0;
        cont_mm<=0;
    elsif (estado=ESPERA_ECHO or estado=CUENTA_ECHO) and echo='1' then  -- empieza justo al subir el eco
        if presc_mm=580-1 then
            presc_mm<=0;
            if cont_mm<65535 then
                cont_mm<=cont_mm+1;
            end if;
        else
            presc_mm<=presc_mm+1;
        end if;
    end if;
end if;
end process;

process(estado)
begin
case estado is
when DISPARO =>   trigger<='1';
when others =>  trigger<='0';
end case;
end process;

end Behavioral;
