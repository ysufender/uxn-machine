entity cpu_tb is
end cpu_tb;

architecture Behavioral of cpu_tb is
    component cpu
        port ( CLK : in  bit;
               RST : in  bit;

               -- Datapath
               DIN : in  bit_vector(7 downto 0);
               DOUT: out bit_vector(15 downto 0);

               -- Request Flags
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               RFLG: out bit_vector(7 downto 0));
    end component;

    signal clk : bit := '0';
    signal rst : bit := '1';
begin
    oscillator : process
    begin
        wait for 1 ns; clk <= '1';
        wait for 1 ns; clk <= '0';
    end process;

    startup : process
    begin
        wait for 5 ns;
        rst <= '0';
        wait;
    end process;

    cpu_phy : cpu port map ( CLK => clk,
                             RST => rst,
                             DIN => "00000000",
                             DOUT => open,
                             RFLG => open);
end Behavioral;
