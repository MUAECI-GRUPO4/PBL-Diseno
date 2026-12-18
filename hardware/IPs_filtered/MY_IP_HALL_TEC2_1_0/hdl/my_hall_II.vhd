library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity my_hall_II is
port(
clk: in std_logic;
inicio: in std_logic;
hall_azul_filtro: in std_logic;
hall_verde_filtro: in std_logic;
ready_ack: in std_logic;
rpm_medio: out std_logic_vector (31 downto 0);     -- rpm x8 (Q.3)
rpm_instant: out std_logic_vector (31 downto 0);   -- rpm x8 (Q.3)
ready: out std_logic;
sentido_sal: out std_logic;
rpm_AXI: out std_logic_vector(31 downto 0)
);
end my_hall_II;

architecture Behavioral of my_hall_II is

type estado_nombre_hall is (START_HALL, CALCULA_HALL_INST_INI, CALCULA_HALL_INST_WAIT,
                            VALIDA_HALL, DESPLAZA_HALL, CALC_MEDIA, PARADO_HALL);
signal estado_hall: estado_nombre_hall;
signal rpm_AXI_aux: std_logic_vector(31 downto 0);
-- constantes de diseño
constant TIMEOUT_US  : integer := 62_500;     -- sin flanco en 62,5 ms => <1 rpm => parado
constant RPM_Q3_MAX  : integer := 65535;      -- saturación (8191,875 rpm)
constant UMBRAL_Q3   : integer := 30*8;       -- salto máximo admitido: 30 rpm
constant MAX_RECHAZOS: integer := 3;          -- 0 = filtro de outliers desactivado

-- medida de la duración del pulso
signal reloj_1MHz: integer range 0 to 100;
signal cont_us_hall: integer range 0 to TIMEOUT_US;
signal dur_latch: integer range 1 to TIMEOUT_US;
signal hall_prev: std_logic;
signal flanco_hall: std_logic;
signal sincronizado: std_logic;
signal fin_pulso: std_logic;
signal parado_evt: std_logic;


-- rpm en formato Q.3 (valor x8)
signal rpm_nuevo_q3: integer range 0 to RPM_Q3_MAX;
signal rpm_inst_q3: integer range 0 to RPM_Q3_MAX;
signal rpm_0: integer range 0 to RPM_Q3_MAX;
signal rpm_1: integer range 0 to RPM_Q3_MAX;
signal rpm_2: integer range 0 to RPM_Q3_MAX;
signal rpm_3: integer range 0 to RPM_Q3_MAX;
signal rpm_4: integer range 0 to RPM_Q3_MAX;
signal rpm_5: integer range 0 to RPM_Q3_MAX;
signal rpm_6: integer range 0 to RPM_Q3_MAX;
signal rpm_7: integer range 0 to RPM_Q3_MAX;
signal suma_rpm: integer range 0 to 8*RPM_Q3_MAX;
signal rpm_medio_q3: integer range 0 to RPM_Q3_MAX;
signal rechazos: integer range 0 to MAX_RECHAZOS;

-- ready / ack
signal ready_i: std_logic;
signal ack_prev: std_logic;

-- sentido
type estado_nombre_sent is (START_SENT, SENT_0, SENT_1);
signal estado_sent: estado_nombre_sent;

-- divisor secuencial propio
signal dividendo: std_logic_vector(31 downto 0);
signal divisor: std_logic_vector(31 downto 0);
signal div_valid: std_logic;
signal resultado_valid: std_logic;
signal div_busy: std_logic;
signal div_cont: integer range 0 to 32;
signal div_q: unsigned(31 downto 0);
signal div_r: unsigned(32 downto 0);
signal div_d: unsigned(31 downto 0);

begin

-- salidas en Q.3
rpm_instant <= std_logic_vector(to_unsigned(rpm_inst_q3, 32));
rpm_AXI_aux   <= std_logic_vector(to_unsigned(rpm_medio_q3, 32));
ready       <= ready_i;
flanco_hall <= hall_verde_filtro and not hall_prev;
rpm_medio <= rpm_AXI_aux(18 downto 0) & "0000000000000";
rpm_AXI <= rpm_AXI_aux;
-- divisor de frecuencia a 1 MHz
process(clk, inicio)
begin
if inicio='1' then
    reloj_1MHz<=0;
elsif rising_edge(clk) then
    if reloj_1MHz=100-1 then
        reloj_1MHz<=0;
    else
        reloj_1MHz<=reloj_1MHz+1;
    end if;
end if;
end process;

-- DIVISOR SECUENCIAL (restoring): 32 ciclos
process(clk, inicio)
variable r_tmp: unsigned(32 downto 0);
begin
if inicio='1' then
    div_q<=(others=>'0');
    div_r<=(others=>'0');
    div_d<=(others=>'0');
    div_cont<=0;
    div_busy<='0';
    resultado_valid<='0';
elsif rising_edge(clk) then
    resultado_valid<='0';
    if div_valid='1' and div_busy='0' then
        div_q<=unsigned(dividendo);
        div_d<=unsigned(divisor);
        div_r<=(others=>'0');
        div_cont<=32;
        div_busy<='1';
    elsif div_busy='1' then
        r_tmp := div_r(31 downto 0) & div_q(31);
        if r_tmp >= ('0' & div_d) then
            div_r<=r_tmp - ('0' & div_d);
            div_q<=div_q(30 downto 0) & '1';
        else
            div_r<=r_tmp;
            div_q<=div_q(30 downto 0) & '0';
        end if;
        if div_cont=1 then
            div_busy<='0';
            resultado_valid<='1';
        end if;
        div_cont<=div_cont-1;
    end if;
end if;
end process;

-- MEDIDA DE LA DURACIÓN DEL PULSO (flanco a flanco, sin tiempo muerto)
process(clk, inicio)
begin
if inicio='1' then
    hall_prev<='1';
    cont_us_hall<=0;
    dur_latch<=1;
    sincronizado<='0';
    fin_pulso<='0';
    parado_evt<='0';
elsif rising_edge(clk) then
    hall_prev<=hall_verde_filtro;
    fin_pulso<='0';
    parado_evt<='0';
    if flanco_hall='1' then
        cont_us_hall<=0;                   -- empieza el siguiente pulso en este ciclo
        if sincronizado='1' then           -- el primer flanco tras parada no mide
            if cont_us_hall=0 then
                dur_latch<=1;
            else
                dur_latch<=cont_us_hall;
            end if;
            fin_pulso<='1';
        end if;
        sincronizado<='1';
    elsif reloj_1MHz=0 then
        if cont_us_hall>=TIMEOUT_US-1 then
            cont_us_hall<=0;               -- motor parado: aviso cada 62,5 ms
            parado_evt<='1';
            sincronizado<='0';
        else
            cont_us_hall<=cont_us_hall+1;
        end if;
    end if;
end if;
end process;

-- FSM DE CÁLCULO a 100 MHz
process(clk, inicio)
begin
if inicio='1' then
    estado_hall<=START_HALL;
    dividendo<=(others=>'0');
    divisor<=(others=>'0');
    div_valid<='0';
    rpm_nuevo_q3<=0;
    rpm_inst_q3<=0;
    rpm_0<=0;
    rpm_1<=0;
    rpm_2<=0;
    rpm_3<=0;
    rpm_4<=0;
    rpm_5<=0;
    rpm_6<=0;
    rpm_7<=0;
    suma_rpm<=0;
    rpm_medio_q3<=0;
    rechazos<=0;
    ready_i<='0';
    ack_prev<='0';
elsif rising_edge(clk) then
    div_valid<='0';
    ack_prev<=ready_ack;
    if ready_ack='1' and ack_prev='0' then
        ready_i<='0';
    end if;

    case estado_hall is
    when START_HALL =>
        if parado_evt='1' then
            estado_hall<=PARADO_HALL;
        elsif fin_pulso='1' then
            -- rpm_x8 = (62500*8 + dur/2) / dur
            dividendo<=std_logic_vector(to_unsigned(500000 + dur_latch/2, 32));
            divisor<=std_logic_vector(to_unsigned(dur_latch, 32));
            estado_hall<=CALCULA_HALL_INST_INI;
        end if;
    when CALCULA_HALL_INST_INI =>
        div_valid<='1';
        estado_hall<=CALCULA_HALL_INST_WAIT;
    when CALCULA_HALL_INST_WAIT =>
        if resultado_valid='1' then
            if div_q > RPM_Q3_MAX then
                rpm_nuevo_q3<=RPM_Q3_MAX;
            else
                rpm_nuevo_q3<=to_integer(div_q(15 downto 0));
            end if;
            estado_hall<=VALIDA_HALL;
        end if;
    when VALIDA_HALL =>
        if abs(rpm_nuevo_q3 - rpm_inst_q3) > UMBRAL_Q3 and rechazos < MAX_RECHAZOS then
            rechazos<=rechazos+1;
            estado_hall<=START_HALL;
        else
            rechazos<=0;
            rpm_inst_q3<=rpm_nuevo_q3;
            estado_hall<=DESPLAZA_HALL;
        end if;
    when DESPLAZA_HALL =>
        rpm_0<=rpm_1;
        rpm_1<=rpm_2;
        rpm_2<=rpm_3;
        rpm_3<=rpm_4;
        rpm_4<=rpm_5;
        rpm_5<=rpm_6;
        rpm_6<=rpm_7;
        rpm_7<=rpm_inst_q3;
        suma_rpm<=suma_rpm + rpm_inst_q3 - rpm_0;
        estado_hall<=CALC_MEDIA;
    when CALC_MEDIA =>
        rpm_medio_q3<=(suma_rpm + 4)/8;
        ready_i<='1';
        estado_hall<=START_HALL;
    when PARADO_HALL =>
        -- 0 rpm: instantánea y media a 0 de golpe
        rpm_nuevo_q3<=0;
        rpm_inst_q3<=0;
        rpm_0<=0;
        rpm_1<=0;
        rpm_2<=0;
        rpm_3<=0;
        rpm_4<=0;
        rpm_5<=0;
        rpm_6<=0;
        rpm_7<=0;
        suma_rpm<=0;
        rpm_medio_q3<=0;
        rechazos<=0;
        ready_i<='1';                     -- también es un dato válido: 0 rpm
        estado_hall<=START_HALL;
    when others =>
        estado_hall<=START_HALL;
    end case;
end if;
end process;

-- FSM de sentido (igual que en la Técnica I)
process(clk, inicio)
begin
if inicio='1' then
    estado_sent<=START_SENT;
    sentido_sal<='0';
elsif rising_edge(clk) then
    case estado_sent is
    when START_SENT =>
        if hall_verde_filtro='0' and hall_azul_filtro='1' then
            estado_sent<=SENT_0;
        elsif hall_verde_filtro='1' and hall_azul_filtro='0' then
            estado_sent<=SENT_1;
        end if;
    when SENT_0 =>
        sentido_sal<='1';
        if hall_verde_filtro='0' and hall_azul_filtro='0' then
            estado_sent<=START_SENT;
        end if;
    when SENT_1 =>
        sentido_sal<='0';
        if hall_verde_filtro='0' and hall_azul_filtro='0' then
            estado_sent<=START_SENT;
        end if;
    when others =>
        sentido_sal<='0';
        estado_sent<=START_SENT;
    end case;
end if;
end process;

end Behavioral;