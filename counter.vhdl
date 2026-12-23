entity cycle_ctr is
    port ( RST : in  bit;
           CLK : in  bit;
           CTR : out bit_vector(7 downto 0));
end cycle_ctr;

architecture Wiring of cycle_ctr is
    component gpr
        port ( PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Toggle (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(7 downto 0));
    end component;

    signal ctr_flg : bit_vector(7 downto 0) := "10000000";
    signal count   : bit_vector(7 downto 0) := "00000000";
    signal is_zero : bit := '0';
begin
    reg : gpr port map ( PL => "00000001", CLK => CLK, FLG => ctr_flg, DAT => count );

    is_zero <= not (    count(0) or count(1) or count(2) or count(3)
                     or count(4) or count(5) or count(6) or count(7));

    ctr_flg(7) <= '1';
    ctr_flg(6) <= RST or is_zero or count(7);
    ctr_flg(5) <= '0';
    ctr_flg(4) <= '0';
    ctr_flg(3) <= not ctr_flg(6);
    ctr_flg(2) <= '0';
    ctr_flg(1) <= '0';
    ctr_flg(0) <= '0';

    CTR <= count;
end Wiring;
