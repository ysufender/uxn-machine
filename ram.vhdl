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

    signal sel_vec : bit_vector(255 downto 0);
    signal flg_vec : cell_dat_arr_t;
    signal cell_dat: cell_dat_arr_t;
    signal or_chain: cell_dat_arr_t;
begin
    addr_decoder : demux8x256 port map ( DAT => ADR, DEMUX => sel_vec );
    
    rw_gen : for i in 0 to 255 generate
        flg_gen : for j in 0 to 7 generate
            flg_vec(i)(j) <= sel_vec(i) and FLG(j);
        end generate flg_gen;
        
        cell_i : gpr port map ( PL  => PL,
                                CLK => CLK,
                                FLG => flg_vec(i),
                                DAT => cell_dat(i));
    end generate rw_gen;

    or_gen : for i int 0 to 8 generate
        -- @TODO Continue
    end generate or_gen;
    
    or_chain(0) <= cell_dat(0);
    or_gen : for i in 1 to 255 generate
        or_chain(i) <= or_chain(i - 1) or cell_dat(i);
    end generate or_gen;
    
    DAT <= or_chain(255);
end Wiring;
