entity gpr is
    port ( PL  : in  bit_vector(7 downto 0);
           CLK : in  bit;
           -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
           FLG : in  bit_vector(7 downto 0);
           DAT : out bit_vector(7 downto 0));
end gpr;

architecture Wiring of gpr is
    component dff
        port ( D   : in  bit;
               CLK : in  bit;
               ENA : in  bit;
               Q   : out bit;
               Qn  : out bit);
    end component;

    signal out_bits : bit_vector(7 downto 0) := "00000000";
    signal in_bits  : bit_vector(7 downto 0) := "00000000";

    signal sr_val   : bit_vector(7 downto 0) := "00000000";
    signal sl_val   : bit_vector(7 downto 0) := "00000000";

    signal carry    : bit_vector(8 downto 0) := "000000000";
    signal borrow   : bit_vector(8 downto 0) := "000000000";

    signal w_ena    : bit                    := '0'; 
begin
    w_ena <= FLG(6) or FLG(5) or FLG(4) or FLG(3) or FLG(2) or FLG(1) or FLG(0);

    sr_val <= '0' & out_bits(7 downto 1);
    sl_val <= out_bits(6 downto 0) & '0';

    carry(0)  <= '1';
    borrow(0) <= '1';

    in_gen : for i in 0 to 7 generate
        carry(i + 1)  <=     out_bits(i) and carry(i);
        borrow(i + 1) <= not out_bits(i) and borrow(i);

        in_bits(i) <=    (not FLG(0) and FLG(6) and     PL(i))
                      or (not FLG(0) and FLG(5) and not out_bits(i))
                      or (not FLG(0) and FLG(4) and     sr_val(i))
                      or (not FLG(0) and FLG(3) and     sl_val(i))
                      or (not FLG(0) and FLG(2) and     (out_bits(i) xor carry(i)))
                      or (not FLG(0) and FLG(1) and     (out_bits(i) xor borrow(i)));
    end generate in_gen;

    bit_gen : for i in 0 to 7 generate
        bit_i : dff port map ( D => in_bits(i),
                               CLK => CLK,
                               ENA => w_ena,
                               Q => out_bits(i),
                               Qn => open);
    end generate bit_gen;

    output_gen : for i in 0 to 7 generate
        DAT(i) <= out_bits(i) and FLG(7);
    end generate output_gen;
end Wiring;
