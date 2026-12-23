entity dff_tb is
end dff_tb;

architecture Behavioral of dff_tb is
    component dff
        port ( D   : in  bit;
               CLK : in  bit;
               ENA : in  bit;
               Q   : out bit;
               Qn  : out bit);
    end component;
    
    signal d   : bit := '0';
    signal clk : bit := '0';
    signal q   : bit := '0';
    signal qn  : bit := '0';
begin
    ff0 : dff port map ( D   => d,
                         CLK => clk,
                         ENA => '1',
                         Q   => q,
                         Qn  => qn);

    clock : process
    begin
        wait for 1 ns;
        clk <= '0';
        wait for 1 ns;
        clk <= '1';
    end process;
    
    stim_proc : process
    begin
        wait for 2 ns;
        d <= '0'; wait for 2 ns;
        d <= '1'; wait for 2 ns;
        d <= '0';
    end process;
end Behavioral;
