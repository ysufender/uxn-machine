entity varvareal_tb is
end varvareal_tb;

architecture Behavioral of varvareal_tb is
    constant boot_start : bit_vector(15 downto 0) := "0000000100000000";

    signal clk      : bit := '0';
    signal rst      : bit := '1';

    signal boot_en  : bit := '1';
    signal boot_adr : bit_vector(15 downto 0) := "0000000100000000";
    signal boot_dat : bit_vector(7 downto 0);

    signal rom_dat  : bit_vector(7 downto 0);
    signal rom_size : bit_vector(15 downto 0);

    function to_int(v : bit_vector) return natural is
        variable res : natural := 0;
    begin
        for i in v'range loop
            res := res * 2 + bit'pos(v(i));
        end loop;
        return res;
    end function to_int;

    function to_bv16(n : natural) return bit_vector is
        variable res : bit_vector(15 downto 0);
        variable val : natural := n;
    begin
        for i in 0 to 15 loop
            res(i) := bit'val(val mod 2);
            val := val / 2;
        end loop;
        return res;
    end function to_bv16;

begin
    varvareal0 : entity work.varvareal
        port map ( CLK      => clk,
                   RST      => rst,
                   BOOT_EN  => boot_en,
                   BOOT_ADR => boot_adr,
                   BOOT_DAT => boot_dat );

    rom0 : entity work.rom_opt
        port map ( CLK  => clk,
                   ADR  => boot_adr,
                   R    => boot_en,
                   DAT  => rom_dat,
                   SIZE => rom_size );

    boot_dat <= rom_dat;

    clock_gen : process
    begin
        loop
            wait for 5 ns;
            clk <= not clk;
        end loop;
    end process;

    bootload : process
        variable image_size : natural;
    begin
        rst     <= '1';
        boot_en <= '1';

        wait for 1 ns;

        image_size := to_int(rom_size);

        assert image_size > 0
            report "Cannot boot: ROM image is empty"
            severity failure;

        for i in 0 to integer(image_size) - 1 loop
            boot_adr <= to_bv16(to_int(boot_start) + i);

            -- Allow ROM output to settle.
            wait for 1 ns;

            -- RAM writes on the falling edge.
            wait until clk'event and clk = '0';
        end loop;

        -- Last RAM write has completed.
        boot_en <= '0';

        -- Keep CPU reset asserted for another falling edge.
        wait until clk'event and clk = '0';
        wait for 1 ns;

        rst <= '0';

        report "Bootloaded " & integer'image(integer(image_size))
               & " bytes into RAM." severity note;

        wait;
    end process;
end Behavioral;
