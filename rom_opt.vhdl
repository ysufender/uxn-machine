entity rom_opt is
    port ( ADR : in  bit_vector(15 downto 0);
           R   : in  bit;
           DAT : out bit_vector(7 downto 0));
end rom_opt;

architecture Behavioral of rom_opt is
    type mem_t is array (0 to 65535) of bit_vector(7 downto 0);

    function to_int(v : bit_vector) return natural is
        variable res : natural := 0;
    begin
        for i in v'range loop
            res := res * 2 + bit'pos(v(i));
        end loop;
        return res;
    end function to_int;

    impure function load_bin(filename : string) return mem_t is
        type char_file_t is file of character;
        file     f        : char_file_t open read_mode is filename;
        variable c        : character;
        variable byte_val : integer range 0 to 255;
        variable addr     : natural := 256;
        variable res      : mem_t := (others => (others => '0'));
    begin
        while not endfile(f) and addr <= 65535 loop
            read(f, c);
            byte_val := character'pos(c);
            for j in 0 to 7 loop
                res(addr)(j) := bit'val((byte_val / (2 ** j)) mod 2);
            end loop;
            addr := addr + 1;
        end loop;
        return res;
    end function load_bin;

    constant MEM : mem_t := load_bin("boot.bin");
begin
    DAT <= MEM(to_int(ADR)) when R = '1' else (others => '0');
end Behavioral;
