entity ram_ext is
    port ( ADR : in  bit_vector(15 downto 0);
           PL  : in  bit_vector(7 downto 0);
           CLK : in  bit;
           -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
           FLG : in  bit_vector(7 downto 0);
           DAT : out bit_vector(7 downto 0));
end ram_ext;

architecture Wiring of ram_ext is
    component ram
        port ( ADR : in  bit_vector(7 downto 0);
               PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(7 downto 0));
    end component;

    component demux8x256
        port ( DAT   : in  bit_vector(7 downto 0);
               DEMUX : out bit_vector(255 downto 0));
    end component;

    type block_dat_arr_t is array (0 to 255) of bit_vector(7 downto 0);
    type or_tree_t       is array (0 to 254) of bit_vector(7 downto 0);

    signal row       : bit_vector(255 downto 0);

    signal block_dat : block_dat_arr_t;
    signal block_flg : block_dat_arr_t;

    signal or_tree   : or_tree_t;
begin
    gen_ram_blocks : for i in 0 to 255 generate
        gen_block_flg : for j in 0 to 7 generate
            block_flg(i)(j) <= FLG(j) and row(i);
        end generate gen_block_flg;

        block_i : ram port map ( ADR => ADR(7 downto 0),
                                 PL  => PL,
                                 CLK => CLK,
                                 FLG => block_flg(i),
                                 DAT => block_dat(i));
    end generate gen_ram_blocks;

    row_dmux : demux8x256 port map ( DAT => ADR(15 downto 8), DEMUX => row );

    or_gen_layer0 : for i in 0 to 127 generate
        or_tree(i) <= block_dat(2 * i) or block_dat(2 * i + 1);
    end generate or_gen_layer0;

    or_gen_complete : for i in 6 downto 0 generate
        constant dst_off : integer := 256 - (2 ** (i + 1));
        constant src_off : integer := 256 - (2 ** (i + 2));
    begin
        or_gen_layer : for j in 0 to (2 ** i) - 1 generate
            or_tree(dst_off + j) <= or_tree(src_off + 2 * j) or or_tree(src_off + 2 * j + 1);
        end generate or_gen_layer;
    end generate or_gen_complete;
    
    DAT <= or_tree(254);
end Wiring;
