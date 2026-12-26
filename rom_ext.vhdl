--
-- Cell
--
entity rom_cell is
    port ( ROM: in  bit_vector(7 downto 0);
           R  : in  bit;
           DAT: out bit_vector(7 downto 0));
end rom_cell;

architecture Wiring of rom_cell is
begin
    output_gen : for i in 0 to 7 generate
        DAT(i) <= ROM(i) and R;
    end generate output_gen;
end Wiring;

--
-- ROM
--
entity rom_ext is
    port ( CLK : in  bit;
           ADR : in  bit_vector(15 downto 0);
           R   : in  bit;
           DAT : out bit_vector(7 downto 0));
end rom_ext;

architecture Wiring of rom_ext is
    component rom_cell
        port ( ROM : in  bit_vector(7 downto 0);
               R   : in  bit;
               DAT : out bit_vector(7 downto 0));
    end component;

    component demux8x256
        port ( DAT   : in  bit_vector(7 downto 0);
               DEMUX : out bit_vector(255 downto 0));
    end component;

    type cell_dat_arr_t is array (0 to 255) of bit_vector(7 downto 0);
    type or_tree_t      is array (0 to 254) of bit_vector(7 downto 0);

    type bank_dat_arr_t is array (0 to 255) of cell_dat_arr_t;
    type bank_sel_arr_t is array (0 to 255) of bit_vector(255 downto 0);

    impure function load_bin(filename : string) return bank_dat_arr_t is
        type char_file_t is file of character;
        file     f        : char_file_t open read_mode is filename;
        variable c        : character;
        variable byte_val : integer range 0 to 255;
        variable addr     : natural := 256;
        variable res      : bank_dat_arr_t := (others => (others => (others => '0')));
    begin
        while not endfile(f) and addr <= 65535 loop
            read(f, c);
            byte_val := character'pos(c);

            for j in 0 to 7 loop
                res(addr / 256)(addr mod 256)(j) := bit'val((byte_val / (2 ** j)) mod 2);
            end loop;

            addr := addr + 1;
        end loop;

        return res;
    end function load_bin;

    constant MEM : bank_dat_arr_t := load_bin("build/boot.rom");

    signal row           : bit_vector(255 downto 0);
    signal col           : bit_vector(255 downto 0);
    signal r_vec         : bank_sel_arr_t;

    signal cell_dat      : bank_dat_arr_t;
    signal cell_or_chain : bank_dat_arr_t;
    signal bank_dat      : cell_dat_arr_t;
    signal or_tree       : or_tree_t;
    signal dat_reg       : bit_vector(7 downto 0) := "00000000";
begin
    row_dmux : demux8x256 port map ( DAT => ADR(15 downto 8), DEMUX => row );
    col_dmux : demux8x256 port map ( DAT => ADR(7 downto 0),  DEMUX => col );

    gen_rom_blocks : for i in 0 to 255 generate
        gen_rom_cells : for j in 0 to 255 generate
            r_vec(i)(j) <= row(i) and col(j) and R;

            cell_i : rom_cell port map ( ROM => MEM(i)(j),
                                         R   => r_vec(i)(j),
                                         DAT => cell_dat(i)(j));
        end generate gen_rom_cells;

        cell_or_chain(i)(0) <= cell_dat(i)(0);
        cell_or_gen : for j in 1 to 255 generate
            cell_or_chain(i)(j) <= cell_or_chain(i)(j - 1) or cell_dat(i)(j);
        end generate cell_or_gen;

        bank_dat(i) <= cell_or_chain(i)(255);
    end generate gen_rom_blocks;

    or_gen_layer0 : for i in 0 to 127 generate
        or_tree(i) <= bank_dat(2 * i) or bank_dat(2 * i + 1);
    end generate or_gen_layer0;

    or_gen_complete : for i in 6 downto 0 generate
        constant dst_off : integer := 256 - (2 ** (i + 1));
        constant src_off : integer := 256 - (2 ** (i + 2));
    begin
        or_gen_layer : for j in 0 to (2 ** i) - 1 generate
            or_tree(dst_off + j) <= or_tree(src_off + 2 * j) or or_tree(src_off + 2 * j + 1);
        end generate or_gen_layer;
    end generate or_gen_complete;

    process(CLK)
    begin
        if CLK'event and CLK = '1' then
            if R = '1' then
                dat_reg <= or_tree(254);
            else
                dat_reg <= "00000000";
            end if;
        end if;
    end process;

    DAT <= dat_reg;
end Wiring;
