--
-- DLatch
--
entity dlatch is
    port ( D : in  bit;
           E : in  bit;
           Q : out bit;
           Qn: out bit);
end dlatch;

architecture Wiring of dlatch is
    signal s, r   : bit;
    signal Qint   : bit := '0';
    signal Qnint  : bit := '1';
begin
    s     <= D nand E after 1 ps;
    r     <= (not D) nand E after 1 ps;
    Qint  <= s nand Qnint after 1 ps;
    Qnint <= r nand Qint after 1 ps;

    Q  <= Qint;
    Qn <= Qnint;
end Wiring;
                                
--
-- DFF
--
entity dff is
    port ( D   : in  bit;
           CLK : in  bit;
           ENA : in  bit;
           Q   : out bit;
           Qn  : out bit);
end dff;

architecture Wiring of dff is
    component dlatch
        port ( D : in  bit;
               E : in  bit;
               Q : out bit;
               Qn: out bit);
    end component;
    
    signal slave_q : bit := '0';
    signal clk_not : bit := '0';
    signal clk_yes : bit := '0';
begin
    clk_yes <= CLK and ENA;
    clk_not <= not clk_yes;

    slave : dlatch port map ( D  => D,
                              E  => clk_yes,
                              Q  => slave_q,
                              Qn => open);

    master : dlatch port map ( D  => slave_q,
                               E  => clk_not,
                               Q  => Q,
                               Qn => Qn);
end Wiring;
