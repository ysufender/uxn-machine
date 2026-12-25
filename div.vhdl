entity divider8 is
    port ( A : in  bit_vector(7 downto 0);
           B : in  bit_vector(7 downto 0);
           Q : out bit_vector(7 downto 0));
end divider8;

architecture Wiring of divider8 is
    type rem_arr_t is array (0 to 8) of bit_vector(8 downto 0);

    signal rem_stage : rem_arr_t := (others => (others => '0'));
    signal quotient  : bit_vector(7 downto 0) := (others => '0');
    signal divisor   : bit_vector(8 downto 0) := (others => '0');
    signal div_zero  : bit := '0';
begin
    rem_stage(0) <= (others => '0');
    divisor      <= '0' & B;

    div_zero <= not (B(7) or B(6) or B(5) or B(4)
                  or B(3) or B(2) or B(1) or B(0));

    div_gen : for i in 0 to 7 generate
        signal shifted : bit_vector(8 downto 0);
        signal diff    : bit_vector(8 downto 0);
        signal borrow  : bit_vector(9 downto 0);
    begin
        shifted <= rem_stage(i)(7 downto 0) & A(7 - i);
        borrow(0) <= '0';

        sub_gen : for j in 0 to 8 generate
            diff(j) <= shifted(j) xor divisor(j) xor borrow(j);

            borrow(j + 1) <= ((not shifted(j)) and divisor(j))
                           or (not (shifted(j) xor divisor(j)) and borrow(j));

            rem_stage(i + 1)(j) <= (diff(j) and not borrow(9))
                                 or (shifted(j) and borrow(9));
        end generate sub_gen;

        quotient(7 - i) <= not borrow(9) and not div_zero;
    end generate div_gen;

    Q <= quotient;
end Wiring;
