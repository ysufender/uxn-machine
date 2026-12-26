entity ram_ext_opt is
    port ( ADR : in  bit_vector(15 downto 0);
           PL  : in  bit_vector(7 downto 0);
           CLK : in  bit;
           -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
           FLG : in  bit_vector(7 downto 0);
           DAT : out bit_vector(7 downto 0));
end ram_ext_opt;

architecture Behavioral of ram_ext_opt is
    type mem_t is array (0 to 65535) of bit_vector(7 downto 0);
    signal mem     : mem_t := (others => (others => '0'));
    signal dat_reg : bit_vector(7 downto 0) := "00000000";

    function to_int(v : bit_vector) return natural is
        variable res : natural := 0;
    begin
        for i in v'range loop
            res := res * 2 + bit'pos(v(i));
        end loop;
        return res;
    end function to_int;

    function increment(v : bit_vector(7 downto 0)) return bit_vector is
        variable res   : bit_vector(7 downto 0);
        variable carry : bit := '1';
    begin
        for i in 0 to 7 loop
            res(i) := v(i) xor carry;
            carry  := v(i) and carry;
        end loop;
        return res;
    end function increment;

    function decrement(v : bit_vector(7 downto 0)) return bit_vector is
        variable res    : bit_vector(7 downto 0);
        variable borrow : bit := '1';
    begin
        for i in 0 to 7 loop
            res(i) := v(i) xor borrow;
            borrow := not v(i) and borrow;
        end loop;
        return res;
    end function decrement;
begin
    process(CLK)
        variable addr_i : natural;
    begin
        if CLK'event and CLK = '1' then
            addr_i := to_int(ADR);

            if FLG(7) = '1' then
                dat_reg <= mem(addr_i);
            else
                dat_reg <= "00000000";
            end if;
        end if;
    end process;

    process(CLK)
        variable addr_i : natural;
        variable cur    : bit_vector(7 downto 0);
    begin
        if CLK'event and CLK = '0' then
            addr_i := to_int(ADR);
            cur    := mem(addr_i);

            if FLG(0) = '1' then
                mem(addr_i) <= (others => '0');
            elsif FLG(6) = '1' then
                mem(addr_i) <= PL;
            elsif FLG(5) = '1' then
                mem(addr_i) <= not cur;
            elsif FLG(4) = '1' then
                mem(addr_i) <= '0' & cur(7 downto 1);
            elsif FLG(3) = '1' then
                mem(addr_i) <= cur(6 downto 0) & '0';
            elsif FLG(2) = '1' then
                mem(addr_i) <= increment(cur);
            elsif FLG(1) = '1' then
                mem(addr_i) <= decrement(cur);
            end if;
        end if;
    end process;

    DAT <= dat_reg;
end Behavioral;
