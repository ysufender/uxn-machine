entity cpu is
    port ( CLK : in  bit;
           RST : in  bit;

           -- Datapath
           DIN : in  bit_vector(7 downto 0);
           DOUT: out bit_vector(23 downto 0);

           -- Request Flags
           -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
           RFLG: out bit_vector(7 downto 0));
end cpu;

architecture Wiring of cpu is
    component gpr
        port ( PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(7 downto 0));
    end component;

    component gpr_ext
        port ( PL  : in  bit_vector(15 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(15 downto 0));
    end component;

    component counter
        port ( RST : in  bit;
               CLK : in  bit;
               CTR : out bit_vector(7 downto 0));
    end component;

    component ram_opt
        port ( ADR : in  bit_vector(7 downto 0);
               PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(7 downto 0));
    end component;

    component demux5x32
        port ( DAT   : in  bit_vector(4 downto 0);
               DEMUX : out bit_vector(31 downto 0));
    end component;

    signal dbus_int : bit_vector(7 downto 0)   := "00000000"; 

    signal dbus_in  : bit_vector(7 downto 0)   := "00000000";
    signal dbus_out : bit_vector(23 downto 0)  := "000000000000000000000000";

    signal rflg_in  : bit_vector(7 downto 0)   := "00000000";
    signal rflg_out : bit_vector(7 downto 0)   := "00000000";

    signal pc_in    : bit_vector(15 downto 0)  := "0000000100000000";
    signal pc_out   : bit_vector(15 downto 0)  := "0000000000000000";
    signal pc_stat  : bit_vector(7 downto 0)   := "00000000";

    -- Keep (7), Return (6), Short (5), OP (4 downto 0);
    signal ir_in    : bit_vector(7 downto 0)   := "00000000";
    signal ir_out   : bit_vector(7 downto 0)   := "00000000";
    signal ir_stat  : bit_vector(7 downto 0)   := "00000000";

    signal wsp_in   : bit_vector(7 downto 0)   := "00000000";
    signal wsp_out  : bit_vector(7 downto 0)   := "00000000";
    signal wsp_stat : bit_vector(7 downto 0)   := "00000000";

    signal rsp_in   : bit_vector(7 downto 0)   := "00000000";
    signal rsp_out  : bit_vector(7 downto 0)   := "00000000";
    signal rsp_stat : bit_vector(7 downto 0)   := "00000000";

    signal wst_out  : bit_vector(7 downto 0)   := "00000000";
    -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
    signal wst_flg  : bit_vector(7 downto 0)   := "00000000";

    signal rst_out  : bit_vector(7 downto 0)   := "00000000";
    signal rst_flg  : bit_vector(7 downto 0)   := "00000000";

    signal op_sel   : bit_vector(31 downto 0)  := "00000000000000000000000000000000";

    signal lit_op   : bit                      := '0';
    signal lit_push : bit                      := '0';

    signal pop_op   : bit                      := '0';
    signal pop_pop  : bit                      := '0';

    signal cycle  : bit_vector(7 downto 0)     := "00000001";
    signal rst_en : bit                        := '0';
begin
    ---
    --- Component Connections
    ---
    work_str  : ram_opt   port map ( ADR => wsp_out,
                                     PL  => dbus_int,
                                     CLK => CLK,
                                     FLG => wst_flg,
                                     DAT => wst_out);

    ret_st    : ram_opt   port map ( ADR => rsp_out,
                                     PL  => dbus_int,
                                     CLK => CLK,
                                     FLG => rst_flg,
                                     DAT => rst_out);

    pcr       : gpr_ext   port map ( PL => pc_in,   CLK => CLK, FLG => pc_stat,  DAT => pc_out );
    irr       : gpr       port map ( PL => ir_in,   CLK => CLK, FLG => ir_stat,  DAT => ir_out );
    wspr      : gpr       port map ( PL => wsp_in,  CLK => CLK, FLG => wsp_stat, DAT => wsp_out );
    rspr      : gpr       port map ( PL => rsp_in,  CLK => CLK, FLG => rsp_stat, DAT => rsp_out );

    cycle_ctr : counter   port map ( RST => rst_en, CLK => CLK, CTR => cycle );
    
    op_dec    : demux5x32 port map ( DAT => ir_out(4 downto 0), DEMUX => op_sel );

    ---
    --- OP Decoding
    ---
    lit_op   <= '1' when ir_out = "10000000" else '0';
    lit_push <= lit_op and cycle(2) and not RST;

    pop_op   <= '1' when ir_out = "00000010" else '0';
    pop_pop  <= pop_op and cycle(2) and not RST;

    ---
    --- BUS Connections
    ---

    dbus_out(23 downto 16) <=  wst_out or rst_out;

    rst_en  <= RST;

    dbus_in <= DIN;
    DOUT    <= dbus_out;

    RFLG    <= rflg_out;

    dbus_int_gen : for i in 0 to 7 generate
        dbus_int(i) <= ((cycle(0) or lit_op) and DIN(i));
    end generate dbus_int_gen;

    -- Cycle 0   : Fetch
    -- Cycle 1   : Decode and Increment
    -- Cycle 2.. : Execute

    -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
    pc_stat(0) <= '0';
    pc_stat(1) <= '0';
    pc_stat(2) <= (cycle(1) or lit_push) and not RST;
    pc_stat(3) <= '0';
    pc_stat(4) <= '0';
    pc_stat(5) <= '0';
    pc_stat(6) <= RST;
    pc_stat(7) <= (cycle(0) or lit_push) and not RST;

    ir_in      <= dbus_in;
    ir_stat(0) <= RST;
    ir_stat(1) <= '0';
    ir_stat(2) <= '0';
    ir_stat(3) <= '0';
    ir_stat(4) <= '0';
    ir_stat(5) <= '0';
    ir_stat(6) <=     cycle(0) and not RST;
    ir_stat(7) <= not cycle(0) and not RST;
    
    wsp_stat(0) <= RST;
    wsp_stat(1) <= pop_pop;
    wsp_stat(2) <= lit_push;
    wsp_stat(3) <= '0';
    wsp_stat(4) <= '0';
    wsp_stat(5) <= '0';
    wsp_stat(6) <= '0';
    wsp_stat(7) <= '1';

    wst_flg(6)  <= lit_push;

    rsp_stat(0) <= RST;

    rflg_out(0) <= '0';
    rflg_out(1) <= '0';
    rflg_out(2) <= '0';
    rflg_out(3) <= '0';
    rflg_out(4) <= '0';
    rflg_out(5) <= '0';
    rflg_out(6) <= '0';
    rflg_out(7) <= (cycle(0) or lit_push) and not RST;

    dbus_out_addr : for i in 0 to 15 generate
        dbus_out(i) <= pc_out(i);
    end generate dbus_out_addr;
end Wiring;

-- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
