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

    signal row       : bit_vector(255 downto 0);

    signal block_dat : block_dat_arr_t;
    signal block_flg : block_dat_arr_t;

    signal or_chain  : block_dat_arr_t;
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

    or_chain(0) <= block_dat(0);
    or_gen : for i in 1 to 255 generate
        or_chain(i) <= or_chain(i - 1) or block_dat(i);
    end generate or_gen;
    
    DAT <= or_chain(255);
end Wiring;
