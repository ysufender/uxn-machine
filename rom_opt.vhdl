entity rom_opt is
    port ( CLK  : in  bit;
           ADR  : in  bit_vector(15 downto 0);
           R    : in  bit;
           DAT  : out bit_vector(7 downto 0);
           SIZE : out bit_vector(15 downto 0));
end rom_opt;

architecture Behavioral of rom_opt is
    type mem_t is array (0 to 65535) of bit_vector(7 downto 0);

    type rom_image_t is record
        mem  : mem_t;
        size : natural range 0 to 65280;
    end record;

    signal dat_reg : bit_vector(7 downto 0) := "00000000";

    function to_int(v : bit_vector) return natural is
        variable res : natural := 0;
    begin
        for i in v'range loop
            res := res * 2 + bit'pos(v(i));
        end loop;
        return res;
    end function to_int;

    function to_bv16(n : natural) return bit_vector is
        variable res : bit_vector(15 downto 0);
        variable val : natural := n;
    begin
        for i in 0 to 15 loop
            res(i) := bit'val(val mod 2);
            val := val / 2;
        end loop;
        return res;
    end function to_bv16;

    impure function load_bin(filename : string) return rom_image_t is
        type char_file_t is file of character;
        file     f        : char_file_t open read_mode is filename;
        variable c        : character;
        variable byte_val : integer range 0 to 255;
        variable addr     : natural := 256;
        variable res      : rom_image_t := (
            mem  => (others => (others => '0')),
            size => 0);
    begin
        while not endfile(f) loop
            assert addr <= 65535
                report "ROM image is too large: maximum is 65280 bytes when loaded at 0x0100"
                severity failure;

            read(f, c);
            byte_val := character'pos(c);

            for j in 0 to 7 loop
                res.mem(addr)(j) := bit'val((byte_val / (2 ** j)) mod 2);
            end loop;

            addr := addr + 1;
            res.size := res.size + 1;
        end loop;

        assert res.size > 0
            report "ROM image is empty"
            severity failure;

        return res;
    end function load_bin;

    constant IMAGE : rom_image_t := load_bin("build/boot.rom");
begin
    process(CLK)
    begin
        if CLK'event and CLK = '1' then
            if R = '1' then
                dat_reg <= IMAGE.mem(to_int(ADR));
            else
                dat_reg <= "00000000";
            end if;
        end if;
    end process;

    DAT  <= dat_reg;
    SIZE <= to_bv16(IMAGE.size);
end Behavioral;
