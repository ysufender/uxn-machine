entity counter_tb is
end counter_tb;

architecture Behavioral of counter_tb is
    component counter
        port ( RST : in  bit;
               CLK : in  bit;
               CTR : out bit_vector(7 downto 0));
    end component;

    signal clk : bit := '0';
    signal ctr : bit_vector(7 downto 0);
begin
    counter0 : counter port map ( RST => '0', CLK => clk, CTR => ctr );

    clk_gen : process
    begin
        wait for 1 ns; clk <= '1';
        wait for 1 ns; clk <= '0';
    end process;
end Behavioral;
