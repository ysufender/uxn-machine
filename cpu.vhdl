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

    signal dbus_in  : bit_vector(7 downto 0)   := "00000000";
    signal dbus_out : bit_vector(23 downto 0)  := "000000000000000000000000";

    signal rflg_in  : bit_vector(7 downto 0)   := "00000000";
    signal rflg_out : bit_vector(7 downto 0)   := "00000000";

    signal pc_in    : bit_vector(15 downto 0)  := "0000000100000000";
    signal pc_out   : bit_vector(15 downto 0)  := "0000000000000000";
    signal pc_stat  : bit_vector(7 downto 0)   := "00000000";

    signal ir_in    : bit_vector(7 downto 0)   := "00000000";
    signal ir_out   : bit_vector(7 downto 0)   := "00000000";
    signal ir_stat  : bit_vector(7 downto 0)   := "00000000";

    signal wsp_in   : bit_vector(7 downto 0)   := "00000000";
    signal wsp_out  : bit_vector(7 downto 0)   := "00000000";
    signal wsp_stat : bit_vector(7 downto 0)   := "00000000";

    signal rsp_in   : bit_vector(7 downto 0)   := "00000000";
    signal rsp_out  : bit_vector(7 downto 0)   := "00000000";
    signal rsp_stat : bit_vector(7 downto 0)   := "00000000";

    signal cycle  : bit_vector(7 downto 0)     := "00000001";
    signal rst_en : bit                        := '0';
begin
    pcr : gpr_ext port map ( PL => pc_in,  CLK => CLK, FLG => pc_stat,  DAT => pc_out );
    irr : gpr     port map ( PL => ir_in,  CLK => CLK, FLG => ir_stat,  DAT => ir_out );
    wspr: gpr     port map ( PL => wsp_in, CLK => CLK, FLG => wsp_stat, DAT => wsp_out );
    rspr: gpr     port map ( PL => rsp_in, CLK => CLK, FLG => rsp_stat, DAT => rsp_out );

    rst_en  <= RST;
    
    cycle_ctr : counter port map ( RST => rst_en,  CLK => CLK, CTR => cycle );

    dbus_in <= DIN;
    DOUT    <= dbus_out;

    RFLG    <= rflg_out;

    --- Cycle 0   : Fetch
    --- Cycle 1   : Decode and Increment
    --- Cycle 2.. : Execute

    pc_stat(0) <= '0';
    pc_stat(1) <= '0';
    pc_stat(2) <= cycle(1) and not RST;
    pc_stat(3) <= '0';
    pc_stat(4) <= '0';
    pc_stat(5) <= '0';
    pc_stat(6) <= RST;
    pc_stat(7) <= cycle(0) and not RST;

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

    rsp_stat(0) <= RST;

    rflg_out(0) <= '0';
    rflg_out(1) <= '0';
    rflg_out(2) <= '0';
    rflg_out(3) <= '0';
    rflg_out(4) <= '0';
    rflg_out(5) <= '0';
    rflg_out(6) <= '0';
    rflg_out(7) <= cycle(0) and not RST;

    dbus_out_gen : for i in 0 to 23 generate
        dbus_out(i) <= pc_out(i) when i < 16 else '0';
    end generate dbus_out_gen;
end Wiring;

-- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
