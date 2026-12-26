entity stack is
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
end stack;

architecture Wiring of stack is
    component gpr
        port ( PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(7 downto 0));
    end component;

    component ram_opt
        port ( ADR : in  bit_vector(7 downto 0);
               PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(7 downto 0));
    end component;

    signal sp_in       : bit_vector(7 downto 0) := "00000000";
    signal sp_out      : bit_vector(7 downto 0) := "00000000";
    signal sp_flg      : bit_vector(7 downto 0) := "00000000";

    signal t0_in       : bit_vector(7 downto 0) := "00000000";
    signal t1_in       : bit_vector(7 downto 0) := "00000000";
    signal t2_in       : bit_vector(7 downto 0) := "00000000";
    signal t3_in       : bit_vector(7 downto 0) := "00000000";
    signal t0_out      : bit_vector(7 downto 0) := "00000000";
    signal t1_out      : bit_vector(7 downto 0) := "00000000";
    signal t2_out      : bit_vector(7 downto 0) := "00000000";
    signal t3_out      : bit_vector(7 downto 0) := "00000000";
    signal cache_flg   : bit_vector(7 downto 0) := "00000000";

    signal sp_m4       : bit_vector(7 downto 0) := "00000000";
    signal sp_m5       : bit_vector(7 downto 0) := "00000000";
    signal borrow_m4   : bit_vector(8 downto 0) := "000000000";
    signal borrow_m5   : bit_vector(8 downto 0) := "000000000";
    signal ram_adr     : bit_vector(7 downto 0) := "00000000";
    signal ram_pl      : bit_vector(7 downto 0) := "00000000";
    signal ram_flg     : bit_vector(7 downto 0) := "00000000";
    signal ram_dat     : bit_vector(7 downto 0) := "00000000";
begin
    ---
    --- Stack Pointer
    ---
    sp_flg(0) <= RST;
    sp_flg(1) <= POP;
    sp_flg(2) <= PUSH;
    sp_flg(3) <= '0';
    sp_flg(4) <= '0';
    sp_flg(5) <= '0';
    sp_flg(6) <= '0';
    sp_flg(7) <= '1';

    sp_reg : gpr port map ( PL  => sp_in,
                            CLK => CLK,
                            FLG => sp_flg,
                            DAT => sp_out );

    ---
    --- Cache Registers
    ---
    cache_flg(0) <= RST;
    cache_flg(1) <= '0';
    cache_flg(2) <= '0';
    cache_flg(3) <= '0';
    cache_flg(4) <= '0';
    cache_flg(5) <= '0';
    cache_flg(6) <= PUSH or POP;
    cache_flg(7) <= '1';

    t0_in_gen : for i in 0 to 7 generate
        t0_in(i) <= (PUSH and DIN(i)) or (POP and t1_out(i));
        t1_in(i) <= (PUSH and t0_out(i)) or (POP and t2_out(i));
        t2_in(i) <= (PUSH and t1_out(i)) or (POP and t3_out(i));
        t3_in(i) <= (PUSH and t2_out(i)) or (POP and ram_dat(i));
    end generate t0_in_gen;

    top0 : gpr port map ( PL  => t0_in,
                          CLK => CLK,
                          FLG => cache_flg,
                          DAT => t0_out );

    top1 : gpr port map ( PL  => t1_in,
                          CLK => CLK,
                          FLG => cache_flg,
                          DAT => t1_out );

    top2 : gpr port map ( PL  => t2_in,
                          CLK => CLK,
                          FLG => cache_flg,
                          DAT => t2_out );

    top3 : gpr port map ( PL  => t3_in,
                          CLK => CLK,
                          FLG => cache_flg,
                          DAT => t3_out );

    ---
    --- Backing RAM Address Generation
    ---
    sp_m4(0) <= sp_out(0);
    sp_m4(1) <= sp_out(1);
    sp_m4(2) <= not sp_out(2);
    borrow_m4(3) <= not sp_out(2);

    sp_m4_gen : for i in 3 to 7 generate
        sp_m4(i) <= sp_out(i) xor borrow_m4(i);
        borrow_m4(i + 1) <= not sp_out(i) and borrow_m4(i);
    end generate sp_m4_gen;

    sp_m5(0) <= not sp_out(0);
    borrow_m5(1) <= not sp_out(0);
    sp_m5(1) <= sp_out(1) xor borrow_m5(1);
    borrow_m5(2) <= not sp_out(1) and borrow_m5(1);
    sp_m5(2) <= not (sp_out(2) xor borrow_m5(2));
    borrow_m5(3) <= not sp_out(2) or borrow_m5(2);

    sp_m5_gen : for i in 3 to 7 generate
        sp_m5(i) <= sp_out(i) xor borrow_m5(i);
        borrow_m5(i + 1) <= not sp_out(i) and borrow_m5(i);
    end generate sp_m5_gen;

    ram_adr_gen : for i in 0 to 7 generate
        ram_adr(i) <= (POP and sp_m5(i)) or (not POP and sp_m4(i));
    end generate ram_adr_gen;

    ---
    --- Backing RAM
    ---
    ram_pl <= t3_out;

    ram_flg(0) <= '0';
    ram_flg(1) <= '0';
    ram_flg(2) <= '0';
    ram_flg(3) <= '0';
    ram_flg(4) <= '0';
    ram_flg(5) <= '0';
    ram_flg(6) <= PUSH;
    ram_flg(7) <= POP;

    ram0 : ram_opt port map ( ADR => ram_adr,
                              PL  => ram_pl,
                              CLK => CLK,
                              FLG => ram_flg,
                              DAT => ram_dat );

    ---
    --- Outputs
    ---
    T0 <= t0_out;
    T1 <= t1_out;
    T2 <= t2_out;
    T3 <= t3_out;
    SP <= sp_out;
end Wiring;
