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
entity rom is
    port ( ADR : in  bit_vector(7 downto 0);
           CLK : in  bit;
           R   : in  bit;
           DAT : out bit_vector(7 downto 0));
end rom;

architecture Wiring of rom is
    component rom_cell
        port ( ROM: in  bit_vector(7 downto 0);
               R  : in  bit;
               DAT: out bit_vector(7 downto 0));
    end component;

    component demux8x256
        port ( DAT   : in  bit_vector(7 downto 0);
               DEMUX : out bit_vector(255 downto 0));
    end component;

    type cell_dat_arr_t is array (0 to 255) of bit_vector(7 downto 0);

    impure function load_bin(filename : string) return cell_dat_arr_t is
        type char_file_t is file of character;
        file     f        : char_file_t open read_mode is filename;
        variable c        : character;
        variable byte_val : integer range 0 to 255;
        variable res      : cell_dat_arr_t := (others => (others => '0'));
    begin
        for i in res'range loop
            exit when endfile(f);
            read(f, c);
            byte_val := character'pos(c);
            for j in 0 to 7 loop
                res(i)(j) := bit'val((byte_val / (2 ** j)) mod 2);
            end loop;
        end loop;
        return res;
    end function load_bin;

    constant MEM : cell_dat_arr_t := load_bin("input.bin");

    signal sel_vec : bit_vector(255 downto 0);
    signal r_vec   : bit_vector(255 downto 0);
    signal cell_dat: cell_dat_arr_t;
    signal or_chain: cell_dat_arr_t;
begin
    addr_decoder : demux8x256 port map ( DAT => ADR, DEMUX => sel_vec );

    cell_gen : for i in 0 to 255 generate
        r_vec(i) <= sel_vec(i) and R;

        cell_i : rom_cell port map ( ROM => MEM(i),
                                     R   => r_vec(i),
                                     DAT => cell_dat(i));
    end generate cell_gen;

    or_chain(0) <= cell_dat(0);
    or_gen : for i in 1 to 255 generate
        or_chain(i) <= or_chain(i - 1) or cell_dat(i);
    end generate or_gen;

    DAT <= or_chain(255);
end Wiring;
