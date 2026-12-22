entity ram_cell is
    port ( PL : bit_vector(7 downto 0);
           CLK: bit;
           R  : bit;
           W  : bit;
           DAT: bit_vector(7 downto 0));
end ram_cell;

architecture Wiring of ram_cell is
    component dff
        port ( D   : in  bit;
               CLK : in  bit;
               Q   : out bit;
               Qn  : out bit);
    end component;

    signal wenable : bit := '0';
    signal renable : bit := '0';
    signal toggle  : bit := '0';

    signal stored  : bit_vector(7 downto 0) := "00000000";
    signal databus : bit_vector(7 downto 0) := "00000000";
begin
    wenable <= CLK and W and not R;
    renable <= CLK and R and not W;
    toggle  <= CLK and R and W;

    databus <= 
    cell0 : dff port map ( D => PL(0), CLK => wenable, Q => stored(0), Qn => open );
end Wiring;
