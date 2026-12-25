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

    component alu
        port ( A   : in  bit_vector(7 downto 0);
               B   : in  bit_vector(7 downto 0);
               OP  : in  bit_vector(11 downto 0);
               -- UXN Instruction Modifiers
               MODF: in  bit_vector(2 downto 0);
               -- Reserved Status Flags
               SFLG: out bit_vector(3 downto 0);
               RES : out bit_vector(7 downto 0));
    end component;
    
    signal alu_op    : bit_vector(11 downto 0)  := "000000000000";
    signal alu_modf  : bit_vector(2 downto 0)   := "000";
    signal alu_res   : bit_vector(7 downto 0)   := "00000000";

    signal opr_reg1  : bit_vector(7 downto 0)   := "00000000";
    signal opr_flg1  : bit_vector(7 downto 0)   := "00000000";

    signal opr_reg2  : bit_vector(7 downto 0)   := "00000000";
    signal opr_flg2  : bit_vector(7 downto 0)   := "00000000";

    signal dbus_int  : bit_vector(7 downto 0)   := "00000000"; 

    signal dbus_in   : bit_vector(7 downto 0)   := "00000000";
    signal dbus_out  : bit_vector(23 downto 0)  := "000000000000000000000000";

    signal rflg_in   : bit_vector(7 downto 0)   := "00000000";
    signal rflg_out  : bit_vector(7 downto 0)   := "00000000";

    signal pc_in     : bit_vector(15 downto 0)  := "0000000100000000";
    signal pc_out    : bit_vector(15 downto 0)  := "0000000000000000";
    signal pc_stat   : bit_vector(7 downto 0)   := "00000000";

    -- Keep (7), Return (6), Short (5), OP (4 downto 0);
    signal ir_in     : bit_vector(7 downto 0)   := "00000000";
    signal ir_out    : bit_vector(7 downto 0)   := "00000000";
    signal ir_stat   : bit_vector(7 downto 0)   := "00000000";

    signal wsp_in    : bit_vector(7 downto 0)   := "00000000";
    signal wsp_out   : bit_vector(7 downto 0)   := "00000000";
    signal wsp_stat  : bit_vector(7 downto 0)   := "00000000";

    signal rsp_in    : bit_vector(7 downto 0)   := "00000000";
    signal rsp_out   : bit_vector(7 downto 0)   := "00000000";
    signal rsp_stat  : bit_vector(7 downto 0)   := "00000000";

    signal wst_out   : bit_vector(7 downto 0)   := "00000000";
    -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
    signal wst_flg   : bit_vector(7 downto 0)   := "00000000";

    signal rst_out   : bit_vector(7 downto 0)   := "00000000";
    signal rst_flg   : bit_vector(7 downto 0)   := "00000000";

    signal op_sel    : bit_vector(31 downto 0)  := "00000000000000000000000000000000";

    --- Instruction Signals
    signal lit_op    : bit                      := '0';
    signal lit_push  : bit                      := '0';

    signal pop_op    : bit                      := '0';
    signal pop_pop   : bit                      := '0';

    signal inc_op    : bit                      := '0';
    signal inc_decr  : bit                      := '0';
    signal inc_incr  : bit                      := '0';

    signal nip_op    : bit                      := '0';
    signal nip_decr  : bit                      := '0';
    signal nip_read  : bit                      := '0';
    signal nip_writ  : bit                      := '0';

    signal swp_op    : bit                      := '0';
    signal swp_decr  : bit                      := '0';
    signal swp_read1 : bit                      := '0';
    signal swp_read2 : bit                      := '0';
    signal swp_writ1 : bit                      := '0';
    signal swp_writ2 : bit                      := '0';

    signal rot_op    : bit                      := '0';
    signal rot_decr  : bit                      := '0';
    signal rot_read1 : bit                      := '0';
    signal rot_read2 : bit                      := '0';
    signal rot_read3 : bit                      := '0';
    signal rot_writ1 : bit                      := '0';
    signal rot_writ2 : bit                      := '0';
    signal rot_writ3 : bit                      := '0';

    signal dup_op    : bit                      := '0';
    signal dup_decr  : bit                      := '0';
    signal dup_read  : bit                      := '0';
    signal dup_writ  : bit                      := '0';

    signal ovr_op    : bit                      := '0';
    signal ovr_decr  : bit                      := '0';
    signal ovr_read  : bit                      := '0';
    signal ovr_incr  : bit                      := '0';
    signal ovr_writ  : bit                      := '0';

    signal ari_op    : bit                      := '0';
    signal ari_decr  : bit                      := '0';
    signal ari_read1 : bit                      := '0';
    signal ari_read2 : bit                      := '0';
    signal ari_writ  : bit                      := '0';

    signal jmp_op    : bit                      := '0';
    signal jmp_decr  : bit                      := '0';
    signal jmp_read  : bit                      := '0';
    signal jmp_calc  : bit                      := '0';

    signal cycle     : bit_vector(7 downto 0)   := "00000001";
    signal rst_en    : bit                      := '0';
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

    pcr       : gpr_ext   port map ( PL => pc_in,   CLK => CLK, FLG => pc_stat,  DAT => pc_out  );
    irr       : gpr       port map ( PL => ir_in,   CLK => CLK, FLG => ir_stat,  DAT => ir_out  );
    wspr      : gpr       port map ( PL => wsp_in,  CLK => CLK, FLG => wsp_stat, DAT => wsp_out );
    rspr      : gpr       port map ( PL => rsp_in,  CLK => CLK, FLG => rsp_stat, DAT => rsp_out );

    oprr1     : gpr       port map ( PL => wst_out, CLK => CLK, FLG => opr_flg1,  DAT => opr_reg1 );
    oprr2     : gpr       port map ( PL => wst_out, CLK => CLK, FLG => opr_flg2,  DAT => opr_reg2 );

    cycle_ctr : counter   port map ( RST => rst_en, CLK => CLK, CTR => cycle );
    
    op_dec    : demux5x32 port map ( DAT => ir_out(4 downto 0), DEMUX => op_sel );

    aluphy    : alu       port map ( A    => opr_reg2,
                                     B    => opr_reg1,
                                     OP   => alu_op,
                                     MODF => alu_modf,
                                     SFLG => open,
                                     RES  => alu_res);

    ---
    --- OP Decoding
    ---
    lit_op    <= op_sel(0) and     ir_out(7)
                           and not ir_out(6)
                           and not ir_out(5)
                           and not RST;
    lit_push  <= lit_op    and cycle(2);

    pop_op    <= op_sel(2) and not RST;
    pop_pop   <= pop_op    and cycle(1);

    inc_op    <= op_sel(1) and not RST;
    inc_decr  <= inc_op    and cycle(1);
    inc_incr  <= inc_op    and cycle(2);

    nip_op    <= op_sel(3) and not RST;
    nip_decr  <= nip_op    and (cycle(1) or cycle(2));
    nip_read  <= nip_op    and cycle(3);
    nip_writ  <= nip_op    and cycle(4);

    swp_op    <= op_sel(4) and not RST;
    swp_decr  <= swp_op    and cycle(1);
    swp_read1 <= swp_op    and cycle(2);
    swp_read2 <= swp_op    and cycle(3);
    swp_writ1 <= swp_op    and cycle(4);
    swp_writ2 <= swp_op    and cycle(5);

    rot_op    <= op_sel(5) and not RST;
    rot_decr  <= rot_op    and (cycle(1) or cycle(2) or cycle(3));
    rot_read1 <= rot_op    and cycle(2);
    rot_read2 <= rot_op    and cycle(3);
    rot_read3 <= rot_op    and cycle(4);
    rot_writ1 <= rot_op    and cycle(4);
    rot_writ2 <= rot_op    and cycle(5);
    rot_writ3 <= rot_op    and cycle(6);

    dup_op    <= op_sel(6) and not RST;
    dup_decr  <= dup_op    and cycle(1);
    dup_read  <= dup_op    and cycle(2);
    dup_writ  <= dup_op    and cycle(3);

    ovr_op    <= op_sel(7) and not RST;
    ovr_decr  <= ovr_op    and (cycle(1) or cycle(2)) ;
    ovr_read  <= ovr_op    and cycle(3);
    ovr_incr  <= ovr_op    and cycle(4);
    ovr_writ  <= ovr_op    and cycle(5);

    ari_op    <= (   op_sel(8)  or op_sel(9)  or op_sel(10) or op_sel(11)
                  or op_sel(24) or op_sel(25) or op_sel(26) or op_sel(27)
                  or op_sel(28) or op_sel(29) or op_sel(30) or op_sel(31)) and not RST;
    ari_decr  <= ari_op and cycle(1);
    ari_read1 <= ari_op and cycle(2);
    ari_read2 <= ari_op and cycle(3);
    ari_writ  <= ari_op and cycle(4);

    jmp_op    <= op_sel(12) and not RST;
    jmp_decr  <= jmp_op     and cycle(1);
    jmp_read  <= jmp_op     and cycle(2);
    jmp_calc  <= jmp_op     and cycle(3);

    ---
    --- BUS Connections
    ---

    dbus_out(23 downto 16) <=  wst_out or rst_out;

    alu_modf <= ir_out(7 downto 5);

    rst_en  <= RST;

    dbus_in <= DIN;
    DOUT    <= dbus_out;

    RFLG    <= rflg_out;

    dbus_int_gen : for i in 0 to 7 generate
        dbus_int(i) <=    ((cycle(0)  or lit_op                            ) and DIN(i))
                       or ((dup_read  or nip_read                          ) and wst_out(i))
                       or ((   dup_writ  or nip_writ
                            or swp_writ1 or rot_writ2
                            or ovr_writ                                    ) and opr_reg1(i))
                       or ((swp_writ2 or rot_writ1 or rot_writ3            ) and opr_reg2(i))
                       or ((ari_writ or jmp_calc                           ) and alu_res(i));
    end generate dbus_int_gen;

    -- Cycle 0   : Fetch
    -- Cycle 1   : Decode and Increment
    -- Cycle 2.. : Execute

-- SHF (11), XOR (10), OR (9), AND (8), EQU (7), NEQ (6), GT (5), LT (4), Add (3), Sub (2), Mul (1), Div (0)
    alu_op(11) <= op_sel(31);
    alu_op(10) <= op_sel(30);
    alu_op(9)  <= op_sel(29);
    alu_op(8)  <= op_sel(28);
    alu_op(7)  <= op_sel(8);
    alu_op(6)  <= op_sel(9);
    alu_op(5)  <= op_sel(10);
    alu_op(4)  <= op_sel(11);
    alu_op(3)  <= op_sel(24) or jmp_calc;
    alu_op(2)  <= op_sel(25);
    alu_op(1)  <= op_sel(26);
    alu_op(0)  <= op_sel(27);

    -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
    pc_stat(0) <= '0';
    pc_stat(1) <= '0';
    pc_stat(2) <= (cycle(1) or lit_push) and not RST;
    pc_stat(3) <= '0';
    pc_stat(4) <= '0';
    pc_stat(5) <= '0';
    pc_stat(6) <= RST or jmp_calc;
    pc_stat(7) <=    ((cycle(0) or lit_push) and not RST)
                  or jmp_decr;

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
    wsp_stat(1) <=    pop_pop
                   or nip_decr
                   or swp_decr  or swp_read1
                   or rot_decr
                   or inc_decr
                   or dup_decr
                   or ovr_decr
                   or ari_decr
                   or ari_read1
                   or jmp_decr;
    wsp_stat(2) <= lit_push
                   or inc_incr
                   or nip_writ
                   or swp_writ1 or swp_writ2
                   or rot_writ1 or rot_writ2 or rot_writ3
                   or dup_read  or dup_writ
                   or ovr_read  or ovr_incr  or ovr_writ
                   or ari_writ
                   or jmp_read;
    wsp_stat(3) <= '0';
    wsp_stat(4) <= '0';
    wsp_stat(5) <= '0';
    wsp_stat(6) <= '0';
    wsp_stat(7) <= '1';

    wst_flg(0)  <= '0';
    wst_flg(1)  <= '0';
    wst_flg(2)  <= inc_incr;
    wst_flg(3)  <= '0';
    wst_flg(4)  <= '0';
    wst_flg(5)  <= '0';
    wst_flg(6)  <=    lit_push
                   or nip_writ
                   or swp_writ1 or swp_writ2
                   or rot_writ1 or rot_writ2 or rot_writ3
                   or dup_writ
                   or ovr_writ
                   or ari_writ;
    wst_flg(7)  <=    nip_read
                   or swp_read1 or swp_read2
                   or rot_read1 or rot_read2 or rot_read3
                   or dup_read
                   or ovr_read
                   or ari_read1 or ari_read2
                   or jmp_read;

    rsp_stat(0) <= RST;
    rsp_stat(1) <= '0';
    rsp_stat(2) <= '0';
    rsp_stat(3) <= '0';
    rsp_stat(4) <= '0';
    rsp_stat(5) <= '0';
    rsp_stat(6) <= '0';
    rsp_stat(7) <= '0';

    opr_flg1(0)  <= RST;
    opr_flg1(1)  <= '0';
    opr_flg1(2)  <= '0';
    opr_flg1(3)  <= '0';
    opr_flg1(4)  <= '0';
    opr_flg1(5)  <= '0';
    opr_flg1(6)  <= nip_read or swp_read1 or dup_read or rot_read1 or ovr_read or ari_read1 or jmp_read;
    opr_flg1(7)  <= nip_writ or swp_writ1 or dup_writ or rot_writ2 or ovr_writ or ari_writ;

    opr_flg2(0)  <= RST;
    opr_flg2(1)  <= '0';
    opr_flg2(2)  <= '0';
    opr_flg2(3)  <= '0';
    opr_flg2(4)  <= '0';
    opr_flg2(5)  <= '0';
    opr_flg2(6)  <= swp_read2 or rot_read2 or rot_read3 or ari_read2 or jmp_decr;
    opr_flg2(7)  <= swp_writ2 or rot_writ1 or rot_writ3 or ari_writ;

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
