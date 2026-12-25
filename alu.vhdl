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

    component nequ
        port ( A   : in  bit_vector(7 downto 0);
               B   : in  bit_vector(7 downto 0);
               NEQ : in  bit;
               RES : out bit_vector(7 downto 0));
    end component;

    component mul
        port ( A  : in  bit_vector(7 downto 0);
               B  : in  bit_vector(7 downto 0);
               R  : out bit_vector(7 downto 0);
               C  : out bit);
    end component;

    signal addsub_res : bit_vector(7 downto 0) := "00000000";
    signal nequ_res   : bit_vector(7 downto 0) := "00000000";
    signal mul_res    : bit_vector(7 downto 0) := "00000000";
begin
    addsub  : addsubber port map ( A    => A,
                                   B    => B,
                                   SUB  => OP(2),
                                   CIN  => '0',
                                   SUM  => addsub_res;
                                   COUT => SFLG(3));

    nequphy : nequ      port map ( A    => A,
                                   B    => B,
                                   NEQ  => OP(6),
                                   RES  => nequ_res);

    res_gen : for i in 0 to 7 generate
        RES(i) <=    ((OP(2) or OP(3)) and addsub_res(i)  )
                  or ((OP(6) or OP(7)) and nequ_res(i)    )
                  or (OP(8)            and (A(i) and B(i)))
                  or (OP(9)            and (A(i) or  B(i)))
                  or (OP(10)           and (A(i) xor B(i)));
    end generate res_gen;
end Wiring;
