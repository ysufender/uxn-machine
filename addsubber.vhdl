--
-- Carry Lookahead Generator
--
entity addsubber is
    port ( A   : in  bit_vector(7 downto 0);
           B   : in  bit_vector(7 downto 0);
           SUB : in  bit;
           CIN : in  bit;
           SUM : out bit_vector(7 downto 0);
           COUT: out bit);
end addsubber;

architecture Wiring of addsubber is
    signal b_r : bit_vector(7 downto 0) := "00000000";

    signal c   : bit_vector(7 downto 0) := "00000000";
    signal p   : bit_vector(7 downto 0) := "00000000";
    signal g   : bit_vector(7 downto 0) := "00000000";
    signal s   : bit_vector(7 downto 0) := "00000000";
begin
    b_r_gen : for i in 0 to 7 generate
        b_r(i) <=    (    SUB and not B(i))
                  or (not SUB and     B(i));
    end generate b_r_gen;

    p(0) <= A(0) xor b_r(0);
    g(0) <= A(0) and b_r(0);
    c(0) <= g(0) or (p(0) and (CIN or SUB));
    s(0) <= p(0) xor (CIN or SUB);

    cpgs_gen : for i in 1 to 7 generate
        p(i) <= A(i) xor b_r(i);
        g(i) <= A(i) and b_r(i);
        c(i) <= g(i) or (p(i) and c(i - 1));
        s(i) <= p(i) xor c(i - 1);
    end generate cpgs_gen;

    COUT <= c(7);
    SUM  <= s;
end Wiring;
