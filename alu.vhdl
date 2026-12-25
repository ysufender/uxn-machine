entity alu is
    port ( A   : in  bit_vector(7 downto 0);
           B   : in  bit_vector(7 downto 0);
    -- SHF (11), XOR (10), OR (9), AND (8), EQU (7), NEQ (6), GT (5), LT (4), Add (3), Sub (2), Mul (1), Div (0)
           OP  : in  bit_vector(11 downto 0);
           -- UXN Instruction Modifiers
           MODF: in  bit_vector(2 downto 0);
           -- Reserved Status Flags, Carry (3)
           SFLG: out bit_vector(3 downto 0);
           RES : out bit_vector(7 downto 0));
end alu;

architecture Wiring of alu is
    component addsubber
        port ( A   : in  bit_vector(7 downto 0);
               B   : in  bit_vector(7 downto 0);
               SUB : in  bit;
               CIN : in  bit;
               SUM : out bit_vector(7 downto 0);
               COUT: out bit);
    end component;

    component comparator
        port ( A : in  bit_vector(7 downto 0);
               B : in  bit_vector(7 downto 0);
               G : out bit;
               E : out bit;
               L : out bit);
    end component;

    component mul
        port ( A  : in  bit_vector(7 downto 0);
               B  : in  bit_vector(7 downto 0);
               R  : out bit_vector(7 downto 0);
               C  : out bit);
    end component;

    component divider8
        port ( A : in  bit_vector(7 downto 0);
               B : in  bit_vector(7 downto 0);
               Q : out bit_vector(7 downto 0));
    end component;

    component shf
        port ( A   : in  bit_vector(7 downto 0);
               B   : in  bit_vector(7 downto 0);
               RES : out bit_vector(7 downto 0));
    end component;

    signal addsub_res : bit_vector(7 downto 0) := "00000000";
    signal compare_res: bit_vector(7 downto 0) := "00000000";
    signal mul_res    : bit_vector(7 downto 0) := "00000000";
    signal div_res    : bit_vector(7 downto 0) := "00000000";
    signal shf_res    : bit_vector(7 downto 0) := "00000000";

    signal greater : bit := '0';
    signal lesser  : bit := '0';
    signal equal   : bit := '0';
begin
    addsubphy : addsubber  port map ( A    => A,
                                      B    => B,
                                      SUB  => OP(2),
                                      CIN  => '0',
                                      SUM  => addsub_res,
                                      COUT => open);

    comphy    : comparator port map ( A    => A,
                                      B    => B,
                                      G    => greater,
                                      E    => equal,
                                      L    => lesser);

    mulphy    : mul        port map ( A    => A,
                                      B    => B,
                                      R    => mul_res,
                                      C    => open);

    divphy    : divider8   port map ( A => A,
                                      B => B,
                                      Q => div_res);

    shfphy    : shf        port map ( A   => A,
                                      B   => B,
                                      RES => shf_res);

    compare_res(0) <=    (OP(7) and     equal  )
                      or (OP(6) and not equal  )
                      or (OP(5) and     greater)
                      or (OP(4) and     lesser );

    res_gen : for i in 0 to 7 generate
        RES(i) <=    (OP(0)            and div_res(i)     )
                  or (OP(1)            and mul_res(i)     )
                  or ((OP(2) or OP(3)) and addsub_res(i)  )
                  or ((OP(4) or OP(5) or OP(6) or OP(7)) and compare_res(i))
                  or (OP(8)            and (A(i) and B(i)))
                  or (OP(9)            and (A(i) or  B(i)))
                  or (OP(10)           and (A(i) xor B(i)))
                  or (OP(11)           and shf_res(i));
    end generate res_gen;

    SFLG <= (others => '0');
end Wiring;
