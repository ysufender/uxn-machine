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

    component stack
        port ( CLK  : in  bit;
               RST  : in  bit;
               PUSH : in  bit;
               POP  : in  bit;
               DIN  : in  bit_vector(7 downto 0);
               T0   : out bit_vector(7 downto 0);
               T1   : out bit_vector(7 downto 0);
               T2   : out bit_vector(7 downto 0);
               T3   : out bit_vector(7 downto 0);
               SP   : out bit_vector(7 downto 0));
    end component;

    constant alu_one : bit_vector(7 downto 0) := "00000001";

    signal alu_a      : bit_vector(7 downto 0)   := "00000000";
    signal alu_b      : bit_vector(7 downto 0)   := "00000000";
    signal alu_op     : bit_vector(11 downto 0)  := "000000000000";
    signal alu_modf   : bit_vector(2 downto 0)   := "000";
    signal alu_sflg   : bit_vector(3 downto 0)   := "0000";
    signal alu_res    : bit_vector(7 downto 0)   := "00000000";

    signal wst_push   : bit                      := '0';
    signal wst_pop    : bit                      := '0';
    signal wst_din    : bit_vector(7 downto 0)   := "00000000";
    signal wst_t0     : bit_vector(7 downto 0)   := "00000000";
    signal wst_t1     : bit_vector(7 downto 0)   := "00000000";
    signal wst_t2     : bit_vector(7 downto 0)   := "00000000";
    signal wst_t3     : bit_vector(7 downto 0)   := "00000000";
    signal wsp_out    : bit_vector(7 downto 0)   := "00000000";

    signal rst_push   : bit                      := '0';
    signal rst_pop    : bit                      := '0';
    signal rst_din    : bit_vector(7 downto 0)   := "00000000";
    signal rst_t0     : bit_vector(7 downto 0)   := "00000000";
    signal rst_t1     : bit_vector(7 downto 0)   := "00000000";
    signal rst_t2     : bit_vector(7 downto 0)   := "00000000";
    signal rst_t3     : bit_vector(7 downto 0)   := "00000000";
    signal rsp_out    : bit_vector(7 downto 0)   := "00000000";

    signal src_t0     : bit_vector(7 downto 0)   := "00000000";
    signal src_t1     : bit_vector(7 downto 0)   := "00000000";
    signal src_t2     : bit_vector(7 downto 0)   := "00000000";
    signal src_t3     : bit_vector(7 downto 0)   := "00000000";
    signal src_push   : bit                      := '0';
    signal src_pop    : bit                      := '0';
    signal src_din    : bit_vector(7 downto 0)   := "00000000";
    signal dst_push   : bit                      := '0';
    signal dst_din    : bit_vector(7 downto 0)   := "00000000";

    signal dbus_in    : bit_vector(7 downto 0)   := "00000000";
    signal dbus_out   : bit_vector(23 downto 0)  := "000000000000000000000000";
    signal rflg_out   : bit_vector(7 downto 0)   := "00000000";

    signal tmp0_in    : bit_vector(7 downto 0)   := "00000000";
    signal tmp0_out   : bit_vector(7 downto 0)   := "00000000";
    signal tmp0_flg   : bit_vector(7 downto 0)   := "00000000";
    signal tmp1_in    : bit_vector(7 downto 0)   := "00000000";
    signal tmp1_out   : bit_vector(7 downto 0)   := "00000000";
    signal tmp1_flg   : bit_vector(7 downto 0)   := "00000000";
    signal tmp2_in    : bit_vector(7 downto 0)   := "00000000";
    signal tmp2_out   : bit_vector(7 downto 0)   := "00000000";
    signal tmp2_flg   : bit_vector(7 downto 0)   := "00000000";
    signal tmp3_in    : bit_vector(7 downto 0)   := "00000000";
    signal tmp3_out   : bit_vector(7 downto 0)   := "00000000";
    signal tmp3_flg   : bit_vector(7 downto 0)   := "00000000";

    signal pc_in      : bit_vector(15 downto 0)  := "0000000100000000";
    signal pc_out     : bit_vector(15 downto 0)  := "0000000000000000";
    signal pc_stat    : bit_vector(7 downto 0)   := "00000000";
    signal ir_in      : bit_vector(7 downto 0)   := "00000000";
    signal ir_out     : bit_vector(7 downto 0)   := "00000000";
    signal ir_stat    : bit_vector(7 downto 0)   := "00000000";

    signal op_sel     : bit_vector(31 downto 0)  := "00000000000000000000000000000000";
    signal mode_keep  : bit                     := '0';
    signal mode_ret   : bit                     := '0';
    signal mode_short : bit                     := '0';

    --- Instruction Signals
    signal lit_op        : bit := '0';
    signal lit_read1     : bit := '0';
    signal lit_read2     : bit := '0';
    signal lit_read3     : bit := '0';
    signal lit_push1     : bit := '0';
    signal lit_push2     : bit := '0';
    signal lit_push3     : bit := '0';

    signal pop_op        : bit := '0';
    signal pop_exec1     : bit := '0';
    signal pop_exec2     : bit := '0';

    signal inc_op        : bit := '0';
    signal inc_capture   : bit := '0';
    signal inc_pop1      : bit := '0';
    signal inc_pop2      : bit := '0';
    signal inc_push1     : bit := '0';
    signal inc_push2     : bit := '0';
    signal inc_push3     : bit := '0';
    signal inc_push4     : bit := '0';
    signal inc_push5     : bit := '0';
    signal inc_carry     : bit := '0';
    signal inc_chain     : bit_vector(8 downto 0) := "000000000";
    signal inc_high      : bit_vector(7 downto 0) := "00000000";

    signal nip_op        : bit := '0';
    signal nip_capture   : bit := '0';
    signal nip_pop1      : bit := '0';
    signal nip_pop2      : bit := '0';
    signal nip_pop3      : bit := '0';
    signal nip_pop4      : bit := '0';
    signal nip_push1     : bit := '0';
    signal nip_push2     : bit := '0';
    signal nip_push3     : bit := '0';
    signal nip_push4     : bit := '0';
    signal nip_push5     : bit := '0';
    signal nip_push6     : bit := '0';

    signal swp_op        : bit := '0';
    signal swp_capture   : bit := '0';
    signal swp_pop1      : bit := '0';
    signal swp_pop2      : bit := '0';
    signal swp_push1     : bit := '0';
    signal swp_push2     : bit := '0';

    signal rot_op        : bit := '0';
    signal rot_capture   : bit := '0';
    signal rot_pop1      : bit := '0';
    signal rot_pop2      : bit := '0';
    signal rot_pop3      : bit := '0';
    signal rot_push1     : bit := '0';
    signal rot_push2     : bit := '0';
    signal rot_push3     : bit := '0';

    signal dup_op        : bit := '0';
    signal dup_capture   : bit := '0';
    signal dup_push1     : bit := '0';
    signal dup_push2     : bit := '0';
    signal dup_push3     : bit := '0';
    signal dup_push4     : bit := '0';
    signal dup_push5     : bit := '0';
    signal dup_push6     : bit := '0';

    signal ovr_op        : bit := '0';
    signal ovr_capture   : bit := '0';
    signal ovr_push1     : bit := '0';
    signal ovr_push2     : bit := '0';
    signal ovr_push3     : bit := '0';
    signal ovr_push4     : bit := '0';
    signal ovr_push5     : bit := '0';
    signal ovr_push6     : bit := '0';
    signal ovr_push7     : bit := '0';
    signal ovr_push8     : bit := '0';
    signal ovr_push9     : bit := '0';

    signal sth_op        : bit := '0';
    signal sth_capture   : bit := '0';
    signal sth_pop1      : bit := '0';
    signal sth_pop2      : bit := '0';
    signal sth_push1     : bit := '0';
    signal sth_push2     : bit := '0';
    signal sth_push3     : bit := '0';

    signal ari_op        : bit := '0';
    signal ari_capture   : bit := '0';
    signal ari_pop1      : bit := '0';
    signal ari_pop2      : bit := '0';
    signal ari_push      : bit := '0';

    signal cycle         : bit_vector(7 downto 0) := "00000001";
    signal rst_en        : bit := '0';
    signal pc_read       : bit := '0';
    signal pc_inc        : bit := '0';
begin
    ---
    --- Component Connections
    ---
    work_str : stack    port map ( CLK  => CLK,
                                   RST  => RST,
                                   PUSH => wst_push,
                                   POP  => wst_pop,
                                   DIN  => wst_din,
                                   T0   => wst_t0,
                                   T1   => wst_t1,
                                   T2   => wst_t2,
                                   T3   => wst_t3,
                                   SP   => wsp_out );

    ret_st   : stack    port map ( CLK  => CLK,
                                   RST  => RST,
                                   PUSH => rst_push,
                                   POP  => rst_pop,
                                   DIN  => rst_din,
                                   T0   => rst_t0,
                                   T1   => rst_t1,
                                   T2   => rst_t2,
                                   T3   => rst_t3,
                                   SP   => rsp_out );

    pcr      : gpr_ext  port map ( PL => pc_in,
                                   CLK => CLK,
                                   FLG => pc_stat,
                                   DAT => pc_out );

    irr      : gpr      port map ( PL => ir_in,
                                   CLK => CLK,
                                   FLG => ir_stat,
                                   DAT => ir_out );

    tmp0_reg : gpr      port map ( PL => tmp0_in,
                                   CLK => CLK,
                                   FLG => tmp0_flg,
                                   DAT => tmp0_out );

    tmp1_reg : gpr      port map ( PL => tmp1_in,
                                   CLK => CLK,
                                   FLG => tmp1_flg,
                                   DAT => tmp1_out );

    tmp2_reg : gpr      port map ( PL => tmp2_in,
                                   CLK => CLK,
                                   FLG => tmp2_flg,
                                   DAT => tmp2_out );

    tmp3_reg : gpr      port map ( PL => tmp3_in,
                                   CLK => CLK,
                                   FLG => tmp3_flg,
                                   DAT => tmp3_out );

    cycle_ctr : counter port map ( RST => rst_en,
                                   CLK => CLK,
                                   CTR => cycle );

    op_dec   : demux5x32 port map ( DAT   => ir_out(4 downto 0),
                                    DEMUX => op_sel );

    aluphy   : alu      port map ( A    => alu_a,
                                   B    => alu_b,
                                   OP   => alu_op,
                                   MODF => alu_modf,
                                   SFLG => alu_sflg,
                                   RES  => alu_res );

    ---
    --- Instruction Decoding
    ---
    mode_keep  <= ir_out(7);
    mode_ret   <= ir_out(6);
    mode_short <= ir_out(5);

    lit_op    <= op_sel(0) and ir_out(7) and not RST;
    lit_read1 <= lit_op and not mode_short and cycle(2);
    lit_read2 <= lit_op and     mode_short and cycle(2);
    lit_read3 <= lit_op and     mode_short and cycle(3);
    lit_push1 <= lit_op and not mode_short and cycle(3);
    lit_push2 <= lit_op and     mode_short and cycle(3);
    lit_push3 <= lit_op and     mode_short and cycle(4);

    pop_op    <= op_sel(2) and not RST;
    pop_exec1 <= pop_op and not mode_keep and cycle(1);
    pop_exec2 <= pop_op and mode_short and not mode_keep and cycle(2);

    inc_op      <= op_sel(1) and not RST;
    inc_capture <= inc_op and cycle(1);
    inc_pop1    <= inc_op and not mode_keep and cycle(1);
    inc_pop2    <= inc_op and mode_short and not mode_keep and cycle(2);
    inc_push1   <= inc_op and not mode_short and cycle(2);
    inc_push2   <= inc_op and mode_short and not mode_keep and cycle(3);
    inc_push3   <= inc_op and mode_short and not mode_keep and cycle(4);
    inc_push4   <= inc_op and mode_short and mode_keep and cycle(2);
    inc_push5   <= inc_op and mode_short and mode_keep and cycle(3);

    nip_op      <= op_sel(3) and not RST;
    nip_capture <= nip_op and cycle(1);
    nip_pop1    <= nip_op and not mode_keep and cycle(1);
    nip_pop2    <= nip_op and not mode_keep and cycle(2);
    nip_pop3    <= nip_op and mode_short and not mode_keep and cycle(3);
    nip_pop4    <= nip_op and mode_short and not mode_keep and cycle(4);
    nip_push1   <= nip_op and not mode_short and not mode_keep and cycle(3);
    nip_push2   <= nip_op and not mode_short and mode_keep and cycle(2);
    nip_push3   <= nip_op and mode_short and not mode_keep and cycle(5);
    nip_push4   <= nip_op and mode_short and not mode_keep and cycle(6);
    nip_push5   <= nip_op and mode_short and mode_keep and cycle(2);
    nip_push6   <= nip_op and mode_short and mode_keep and cycle(3);

    swp_op      <= op_sel(4) and not mode_short and not RST;
    swp_capture <= swp_op and cycle(1);
    swp_pop1    <= swp_op and not mode_keep and cycle(1);
    swp_pop2    <= swp_op and not mode_keep and cycle(2);
    swp_push1   <= swp_op and ((not mode_keep and cycle(3)) or (mode_keep and cycle(2)));
    swp_push2   <= swp_op and ((not mode_keep and cycle(4)) or (mode_keep and cycle(3)));

    rot_op      <= op_sel(5) and not mode_short and not RST;
    rot_capture <= rot_op and cycle(1);
    rot_pop1    <= rot_op and not mode_keep and cycle(1);
    rot_pop2    <= rot_op and not mode_keep and cycle(2);
    rot_pop3    <= rot_op and not mode_keep and cycle(3);
    rot_push1   <= rot_op and ((not mode_keep and cycle(4)) or (mode_keep and cycle(2)));
    rot_push2   <= rot_op and ((not mode_keep and cycle(5)) or (mode_keep and cycle(3)));
    rot_push3   <= rot_op and ((not mode_keep and cycle(6)) or (mode_keep and cycle(4)));

    dup_op      <= op_sel(6) and not RST;
    dup_capture <= dup_op and mode_short and cycle(1);
    dup_push1   <= dup_op and not mode_short and cycle(1);
    dup_push2   <= dup_op and not mode_short and mode_keep and cycle(2);
    dup_push3   <= dup_op and mode_short and cycle(2);
    dup_push4   <= dup_op and mode_short and cycle(3);
    dup_push5   <= dup_op and mode_short and mode_keep and cycle(4);
    dup_push6   <= dup_op and mode_short and mode_keep and cycle(5);

    ovr_op      <= op_sel(7) and not RST;
    ovr_capture <= ovr_op and cycle(1);
    ovr_push1   <= ovr_op and not mode_short and cycle(2);
    ovr_push2   <= ovr_op and not mode_short and mode_keep and cycle(3);
    ovr_push3   <= ovr_op and not mode_short and mode_keep and cycle(4);
    ovr_push4   <= ovr_op and mode_short and cycle(2);
    ovr_push5   <= ovr_op and mode_short and cycle(3);
    ovr_push6   <= ovr_op and mode_short and mode_keep and cycle(4);
    ovr_push7   <= ovr_op and mode_short and mode_keep and cycle(5);
    ovr_push8   <= ovr_op and mode_short and mode_keep and cycle(6);
    ovr_push9   <= ovr_op and mode_short and mode_keep and cycle(7);

    sth_op      <= op_sel(15) and not RST;
    sth_capture <= sth_op and cycle(1);
    sth_pop1    <= sth_op and not mode_keep and cycle(1);
    sth_pop2    <= sth_op and mode_short and not mode_keep and cycle(2);
    sth_push1   <= sth_op and not mode_short and cycle(2);
    sth_push2   <= sth_op and mode_short and ((not mode_keep and cycle(3)) or (mode_keep and cycle(2)));
    sth_push3   <= sth_op and mode_short and ((not mode_keep and cycle(4)) or (mode_keep and cycle(3)));

    ari_op <= (   op_sel(8)  or op_sel(9)  or op_sel(10) or op_sel(11)
               or op_sel(24) or op_sel(25) or op_sel(26) or op_sel(27)
               or op_sel(28) or op_sel(29) or op_sel(30) or op_sel(31))
               and not mode_short and not RST;
    ari_capture <= ari_op and cycle(1);
    ari_pop1    <= ari_op and not mode_keep and cycle(1);
    ari_pop2    <= ari_op and not mode_keep and cycle(2);
    ari_push    <= ari_op and ((not mode_keep and cycle(3)) or (mode_keep and cycle(2)));

    ---
    --- ALU Connections
    ---
    alu_a_gen : for i in 0 to 7 generate
        alu_a(i) <= (inc_op and alu_one(i)) or (not inc_op and src_t1(i));
        alu_b(i) <= src_t0(i);
    end generate alu_a_gen;

    alu_modf <= ir_out(7 downto 5);

    alu_op(11) <= op_sel(31);
    alu_op(10) <= op_sel(30);
    alu_op(9)  <= op_sel(29);
    alu_op(8)  <= op_sel(28);
    alu_op(7)  <= op_sel(8);
    alu_op(6)  <= op_sel(9);
    alu_op(5)  <= op_sel(10);
    alu_op(4)  <= op_sel(11);
    alu_op(3)  <= op_sel(24) or inc_op;
    alu_op(2)  <= op_sel(25);
    alu_op(1)  <= op_sel(26);
    alu_op(0)  <= op_sel(27);

    inc_carry <= src_t0(7) and src_t0(6) and src_t0(5) and src_t0(4)
               and src_t0(3) and src_t0(2) and src_t0(1) and src_t0(0);
    inc_chain(0) <= inc_carry;

    inc2_gen : for i in 0 to 7 generate
        inc_high(i) <= src_t1(i) xor inc_chain(i);
        inc_chain(i + 1) <= src_t1(i) and inc_chain(i);
    end generate inc2_gen;

    ---
    --- Temporary Registers
    ---
    tmp0_in_gen : for i in 0 to 7 generate
        tmp0_in(i) <= ((inc_capture or ari_capture) and alu_res(i))
                    or ((nip_capture or swp_capture or rot_capture or sth_capture or ovr_capture or dup_capture) and src_t0(i));

        tmp1_in(i) <= ((inc_capture and mode_short) and inc_high(i))
                    or ((not (inc_capture and mode_short)) and (nip_capture or swp_capture or rot_capture or sth_capture or ovr_capture or dup_capture) and src_t1(i));

        tmp2_in(i) <= ((rot_capture or ovr_capture) and src_t2(i)) or (lit_read3 and DIN(i));
        tmp3_in(i) <= (ovr_capture and src_t3(i)) or ((lit_read1 or lit_read2) and DIN(i));
    end generate tmp0_in_gen;

    tmp0_flg(0) <= RST;
    tmp0_flg(1) <= '0';
    tmp0_flg(2) <= '0';
    tmp0_flg(3) <= '0';
    tmp0_flg(4) <= '0';
    tmp0_flg(5) <= '0';
    tmp0_flg(6) <= inc_capture or ari_capture or nip_capture or swp_capture or rot_capture or sth_capture or ovr_capture or dup_capture;
    tmp0_flg(7) <= '1';

    tmp1_flg(0) <= RST;
    tmp1_flg(1) <= '0';
    tmp1_flg(2) <= '0';
    tmp1_flg(3) <= '0';
    tmp1_flg(4) <= '0';
    tmp1_flg(5) <= '0';
    tmp1_flg(6) <= inc_capture or nip_capture or swp_capture or rot_capture or sth_capture or ovr_capture or dup_capture;
    tmp1_flg(7) <= '1';

    tmp2_flg(0) <= RST;
    tmp2_flg(1) <= '0';
    tmp2_flg(2) <= '0';
    tmp2_flg(3) <= '0';
    tmp2_flg(4) <= '0';
    tmp2_flg(5) <= '0';
    tmp2_flg(6) <= rot_capture or ovr_capture or lit_read3;
    tmp2_flg(7) <= '1';

    tmp3_flg(0) <= RST;
    tmp3_flg(1) <= '0';
    tmp3_flg(2) <= '0';
    tmp3_flg(3) <= '0';
    tmp3_flg(4) <= '0';
    tmp3_flg(5) <= '0';
    tmp3_flg(6) <= ovr_capture or lit_read1 or lit_read2;
    tmp3_flg(7) <= '1';

    ---
    --- Stack Selection
    ---
    src_stack_gen : for i in 0 to 7 generate
        src_t0(i) <= (not mode_ret and wst_t0(i)) or (mode_ret and rst_t0(i));
        src_t1(i) <= (not mode_ret and wst_t1(i)) or (mode_ret and rst_t1(i));
        src_t2(i) <= (not mode_ret and wst_t2(i)) or (mode_ret and rst_t2(i));
        src_t3(i) <= (not mode_ret and wst_t3(i)) or (mode_ret and rst_t3(i));
    end generate src_stack_gen;

    src_pop <=    pop_exec1 or pop_exec2
               or inc_pop1 or inc_pop2
               or nip_pop1 or nip_pop2 or nip_pop3 or nip_pop4
               or swp_pop1 or swp_pop2
               or rot_pop1 or rot_pop2 or rot_pop3
               or sth_pop1 or sth_pop2
               or ari_pop1 or ari_pop2;

    src_push <=    lit_push1 or lit_push2 or lit_push3
                or inc_push1 or inc_push2 or inc_push3 or inc_push4 or inc_push5
                or nip_push1 or nip_push2 or nip_push3 or nip_push4 or nip_push5 or nip_push6
                or swp_push1 or swp_push2
                or rot_push1 or rot_push2 or rot_push3
                or dup_push1 or dup_push2 or dup_push3 or dup_push4 or dup_push5 or dup_push6
                or ovr_push1 or ovr_push2 or ovr_push3 or ovr_push4 or ovr_push5
                or ovr_push6 or ovr_push7 or ovr_push8 or ovr_push9
                or ari_push;

    dst_push <= sth_push1 or sth_push2 or sth_push3;

    src_din_gen : for i in 0 to 7 generate
        src_din(i) <=    ((lit_push1 or lit_push2) and tmp3_out(i))
                      or (lit_push3 and tmp2_out(i))
                      or ((inc_push1 or ari_push or nip_push1 or nip_push2) and tmp0_out(i))
                      or ((inc_push2 or nip_push3 or nip_push5) and tmp1_out(i))
                      or ((inc_push3 or inc_push5 or nip_push4 or nip_push6) and tmp0_out(i))
                      or (inc_push4 and tmp1_out(i))
                      or (swp_push1 and tmp0_out(i))
                      or (swp_push2 and tmp1_out(i))
                      or (rot_push1 and tmp1_out(i))
                      or (rot_push2 and tmp0_out(i))
                      or (rot_push3 and tmp2_out(i))
                      or (dup_push1 and not mode_short and src_t0(i))
                      or (dup_push2 and not mode_short and src_t0(i))
                      or ((dup_push3 or dup_push5) and mode_short and tmp1_out(i))
                      or ((dup_push4 or dup_push6) and mode_short and tmp0_out(i))
                      or (ovr_push1 and not mode_short and tmp1_out(i))
                      or (ovr_push2 and not mode_short and tmp0_out(i))
                      or (ovr_push3 and not mode_short and tmp1_out(i))
                      or (ovr_push4 and mode_short and tmp3_out(i))
                      or (ovr_push5 and mode_short and tmp2_out(i))
                      or (ovr_push6 and mode_short and tmp1_out(i))
                      or (ovr_push7 and mode_short and tmp0_out(i))
                      or (ovr_push8 and mode_short and tmp3_out(i))
                      or (ovr_push9 and mode_short and tmp2_out(i));

        dst_din(i) <= (sth_push1 and not mode_short and tmp0_out(i))
                    or (sth_push2 and mode_short and tmp1_out(i))
                    or (sth_push3 and mode_short and tmp0_out(i));

        wst_din(i) <= (not mode_ret and src_din(i)) or (mode_ret and dst_din(i));
        rst_din(i) <= (mode_ret and src_din(i)) or (not mode_ret and dst_din(i));
    end generate src_din_gen;

    wst_push <= (not mode_ret and src_push) or (mode_ret and dst_push);
    rst_push <= (mode_ret and src_push) or (not mode_ret and dst_push);
    wst_pop  <= (not mode_ret and src_pop);
    rst_pop  <= (mode_ret and src_pop);

    ---
    --- Program Counter and Instruction Register
    ---
    pc_read <= cycle(0) or lit_read1 or lit_read2 or lit_read3;
    pc_inc  <= cycle(1) or lit_read1 or lit_read2 or lit_read3;

    pc_stat(0) <= '0';
    pc_stat(1) <= '0';
    pc_stat(2) <= pc_inc and not RST;
    pc_stat(3) <= '0';
    pc_stat(4) <= '0';
    pc_stat(5) <= '0';
    pc_stat(6) <= RST;
    pc_stat(7) <= pc_read and not RST;

    ir_in      <= dbus_in;
    ir_stat(0) <= RST;
    ir_stat(1) <= '0';
    ir_stat(2) <= '0';
    ir_stat(3) <= '0';
    ir_stat(4) <= '0';
    ir_stat(5) <= '0';
    ir_stat(6) <= cycle(0) and not RST;
    ir_stat(7) <= '1';

    dbus_in <= DIN;

    dbus_out(23 downto 16) <= "00000000";
    dbus_out(15 downto 0)  <= pc_out;
    DOUT <= dbus_out;

    rflg_out(0) <= '0';
    rflg_out(1) <= '0';
    rflg_out(2) <= '0';
    rflg_out(3) <= '0';
    rflg_out(4) <= '0';
    rflg_out(5) <= '0';
    rflg_out(6) <= '0';
    rflg_out(7) <= pc_read and not RST;
    RFLG <= rflg_out;

    rst_en <= RST;
end Wiring;
