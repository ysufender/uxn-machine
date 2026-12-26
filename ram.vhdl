entity ram is
    port ( ADR : in  bit_vector(7 downto 0);
           PL  : in  bit_vector(7 downto 0);
           CLK : in  bit;
           -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
           FLG : in  bit_vector(7 downto 0);
           DAT : out bit_vector(7 downto 0));
end ram;

architecture Wiring of ram is
    component gpr
        port ( PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(7 downto 0));
    end component;

    component demux8x256
        port ( DAT   : in  bit_vector(7 downto 0);
               DEMUX : out bit_vector(255 downto 0));
    end component;

    type cell_dat_arr_t is array (0 to 255) of bit_vector(7 downto 0);
    type or_tree_t      is array (0 to 254) of bit_vector(7 downto 0);

    signal sel_vec : bit_vector(255 downto 0);
    signal flg_vec : cell_dat_arr_t;
    signal cell_dat: cell_dat_arr_t;
    signal or_tree : or_tree_t;

    signal dat_reg : bit_vector(7 downto 0) := "00000000";
    signal clk_not : bit := '1';
begin
    clk_not <= not CLK;

    addr_decoder : demux8x256 port map ( DAT => ADR, DEMUX => sel_vec );

    rw_gen : for i in 0 to 255 generate
        flg_gen : for j in 0 to 7 generate
            flg_vec(i)(j) <= sel_vec(i) and FLG(j);
        end generate flg_gen;

        cell_i : gpr port map ( PL  => PL,
                                CLK => clk_not,
                                FLG => flg_vec(i),
                                DAT => cell_dat(i));
    end generate rw_gen;

    or_gen_layer0 : for i in 0 to 127 generate
        or_tree(i) <= cell_dat(2 * i) or cell_dat(2 * i + 1);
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
            if FLG(7) = '1' then
                dat_reg <= or_tree(254);
            else
                dat_reg <= "00000000";
            end if;
        end if;
    end process;

    DAT <= dat_reg;
end Wiring;
