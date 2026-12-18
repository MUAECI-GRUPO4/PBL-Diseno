library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;
--use IEEE.std_logic_unsigned.all;
 
entity my_dc is
port(
clk: in std_logic;
reset: in std_logic;
direccion: in std_logic;
duty_cycle: in std_logic_vector (31 downto 0);
period_ticks: in std_logic_vector (31 downto 0);   -- ciclos de reloj por periodo PWM (lo calcula el software)
ticks_per_pct: in std_logic_vector (23 downto 0);  -- ciclos de reloj por cada 1 % de duty
pwm_dc_motor: out std_logic_vector (1 downto 0);
error_dc: out std_logic
);
end my_dc;
 
architecture Behavioral of my_dc is
 
signal pwm: std_logic;
signal selector: std_logic_vector (3 downto 0);
--signal duty_cycle: integer range 0 to 100;
 
signal contador_base: integer range 0 to 2147483647;
signal pwm_tope: integer range 0 to 2147483647;
type estado_pwm_nombre is (START, DUTY_0, DUTY_NO_0, PWM_1, PWM_0);
signal estado_pwm: estado_pwm_nombre;
signal ticks_por_pct: integer range 0 to 16777215;
signal frecuencia_pwm_flancos: integer range 0 to 2147483647;
signal duty_cycle_entero: integer range 0 to 100;
signal periodo_cero: std_logic;
 
begin
 
process(direccion, pwm)
begin
if direccion='0' then
	pwm_dc_motor(0)<=pwm;
	pwm_dc_motor(1)<='0';
else
	pwm_dc_motor(1)<=pwm;
	pwm_dc_motor(0)<='0';
end if;
end process;
 
ticks_por_pct<=to_integer(unsigned(ticks_per_pct));
 
-- Validacion del duty, ahora registrada: el duty llega de otra IP (MOD_SELECT_2)
-- y separa la comparacion de la multiplicacion de pwm_tope (timing a 100 MHz)
process(clk)
begin
if clk='1' and clk'event then
if unsigned(duty_cycle)>=0 and unsigned(duty_cycle)<=100 then
    duty_cycle_entero<=to_integer(unsigned(duty_cycle));
	error_dc<='0';
else
	duty_cycle_entero<=0;
	error_dc<='1';
end if;
end if;
end process;
 
-- Opcion B: ya no hay divisiones en hardware. El software escribe el periodo
-- en ciclos (period_ticks) y los ciclos por 1 % (ticks_per_pct); aqui solo se
-- multiplica (1 DSP) y se registra el resultado.
-- La FSM genera periodo = frecuencia_pwm_flancos + 1 y alto = pwm_tope + 1,
-- por eso se resta 1 para que los valores sean exactos.
process(clk)
begin
if clk='1' and clk'event then
	-- frecuencia_pwm_flancos indica cuántos flancos del reloj del sistema hacen
	-- falta para generar el periodo de PWM contando flancos
	if unsigned(period_ticks(30 downto 0))=0 then
		frecuencia_pwm_flancos<=0;
		periodo_cero<='1';   -- periodo 0 = PWM parado (salida a 0)
	else
		frecuencia_pwm_flancos<=to_integer(unsigned(period_ticks(30 downto 0)))-1;
		periodo_cero<='0';
	end if;
	-- pwm_tope expresa en flancos cuántos flancos debe estar la salida a 1
	if duty_cycle_entero=0 or ticks_por_pct=0 then
		pwm_tope<=0;
	else
		pwm_tope<=duty_cycle_entero*ticks_por_pct-1;
	end if;
end if;
end process;

process(clk, reset)
begin
if reset='1' then
	estado_pwm<=START;
elsif clk='1' and clk'event then
	case estado_pwm is
	--estado reset
	when START =>   contador_base<=0;
                	if  duty_cycle_entero=0 or periodo_cero='1' then
                        estado_pwm<=DUTY_0;
                	else
                        estado_pwm<=DUTY_NO_0;
                	end if;
	--estado de comienzo pero duty_cycle es 0%, o sea pwm inactivo todo el rato
	when DUTY_0 =>  contador_base<=1;
                	estado_pwm<=PWM_0;
	--estado que comienza con el pwm a 1
	when DUTY_NO_0 =>  contador_base<=1;
                	   estado_pwm<=PWM_1;
	--estado que rellena los 0 hasta el final
	when PWM_0 =>   contador_base<=contador_base+1;
                	if  contador_base<frecuencia_pwm_flancos then
                        estado_pwm<=PWM_0;
                	else
                    	if  duty_cycle_entero=0 or periodo_cero='1' then
                        	estado_pwm<=DUTY_0;
                    	else
                            estado_pwm<=DUTY_NO_0;
                    	end if;
                	end if;
	--estado que desarrolla el pwm a 1
	when PWM_1 =>   contador_base<=contador_base+1;
                	if  contador_base>=pwm_tope then
                    	if  duty_cycle_entero=100 then
                            estado_pwm<=DUTY_NO_0;
                    	else
                            estado_pwm<=PWM_0;
                    	end if;
                	else
                        estado_pwm<=PWM_1;
                	end if;
	when others =>  estado_pwm<=START;
                	contador_base<=0;
	end case;
end if;
end process;
 
process(estado_pwm)
begin
case estado_pwm is
	when START => pwm<='0';
	when DUTY_0 => pwm<='0';
	when DUTY_NO_0 => pwm<='1';
	when PWM_0 => pwm<='0';
	when PWM_1 => pwm<='1';
	when others => pwm<='0';
end case;
end process;
 
end Behavioral; 