library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity my_pwm_basico is
port(
  clk        : in  std_logic;                     
  inicio     : in  std_logic;                      
  duty_cycle : in  std_logic_vector(6 downto 0);   --0 a 100
  freq_pwm   : in  std_logic_vector(19 downto 0);  --1 a 1 000 000
  pulso_sal  : out std_logic                       
);
end my_pwm_basico;

architecture Behavioral of my_pwm_basico is

signal freq_int : integer range 0 to 1_048_575 := 0;   -- 20 bits no usamos todo
signal duty_int : integer range 0 to 127 := 0;         -- 6 bits no usamos todo tampoco

signal tope_pwm : integer range 1 to 100_000_000 := 100_000_000;
signal pulsos_1 : integer range 0 to 200_000_000 := 0;          

signal cont : integer range 0 to 100_000_000 := 0;     

type estado_pulso_nombre is (START, PULSO_0, PULSO_1);
signal estado_pulso : estado_pulso_nombre;

begin

freq_int <= to_integer(unsigned(freq_pwm));
duty_int <= to_integer(unsigned(duty_cycle));

process(clk)
begin
  if rising_edge(clk) then
    if freq_int = 0 then
      tope_pwm <= 100_000_000;                  
    else
      tope_pwm <= 100_000_000 / freq_int;
    end if;
    pulsos_1 <= to_integer( (to_unsigned(tope_pwm, 27) * to_unsigned(duty_int, 7)) / 100 );
  end if;
end process;

process(clk, inicio)
begin
  if inicio = '1' then
    estado_pulso <= START;
    cont <= 0;
  elsif rising_edge(clk) then
    case estado_pulso is
      when START =>
        cont <= 0;
        if pulsos_1 > 0 then
          estado_pulso <= PULSO_1;
        else
          estado_pulso <= PULSO_0;
        end if;
      when PULSO_1 =>
        if pulsos_1 >= tope_pwm then
          cont <= 0;                    
        elsif cont < pulsos_1 - 1 then
          cont <= cont + 1;             
        else
          cont <= 0;                    
          estado_pulso <= PULSO_0;
        end if;
      when PULSO_0 =>
        if cont < tope_pwm - 1 - pulsos_1 then
          cont <= cont + 1;             
        else
          cont <= 0;             
          if pulsos_1 > 0 then
            estado_pulso <= PULSO_1;
          end if;
        end if;
      when others =>
        cont <= 0;
        estado_pulso <= START;
    end case;
  end if;
end process;

pulso_sal <= '0' when estado_pulso = PULSO_0 else '1';

end Behavioral;