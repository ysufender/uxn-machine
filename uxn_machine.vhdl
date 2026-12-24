entity uxn_machine is
end uxn_machine;

architecture Behavioral of uxn_machine is
    component cpu
        port ( CLK : in  bit;
               RST : in  bit;

               -- Datapath
               DIN : in  bit_vector(7 downto 0);
               DOUT: out bit_vector(23 downto 0);

               -- Request Flags
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               RFLG: out bit_vector(7 downto 0));
    end component;

    component rom_opt
        port ( ADR  : in  bit_vector(15 downto 0);
               R    : in  bit;
               DAT  : out bit_vector(7 downto 0);
               SIZE : out bit_vector(15 downto 0));
    end component;

    component ram_ext_opt
        port ( ADR : in  bit_vector(15 downto 0);
               PL  : in  bit_vector(7 downto 0);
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

    constant boot_start : bit_vector(15 downto 0) := "0000000100000000";

    signal rom_size : bit_vector(15 downto 0) := (others => '0');

    signal boot_init   : bit := '1';
    signal boot_active : bit := '0';
    signal boot_done   : bit := '0';

    signal boot_addr_ctrl  : bit_vector(7 downto 0) := (others => '0');
    signal boot_count_ctrl : bit_vector(7 downto 0) := (others => '0');

    signal boot_addr_out  : bit_vector(15 downto 0) := (others => '0');
    signal boot_count_out : bit_vector(15 downto 0) := (others => '0');

    signal hard_rst : bit := '1';
    signal clk      : bit := '0';

    signal dbus    : bit_vector(23 downto 0) := (others => '0');
    signal rflg    : bit_vector(7 downto 0)  := (others => '0');
    signal ram_flg : bit_vector(7 downto 0)  := (others => '0');

    signal rom_dbus : bit_vector(7 downto 0) := (others => '0');
    signal ram_dbus : bit_vector(7 downto 0) := (others => '0');
    signal cpu_dbus : bit_vector(23 downto 0) := (others => '0');

    -- CPU (7), RAM (6), ROM (5)
    signal dbus_sel : bit_vector(7 downto 0) := (others => '0');
begin
    boot_addr_reg : gpr_ext port map ( PL  => boot_start,
                                       CLK => clk,
                                       FLG => boot_addr_ctrl,
                                       DAT => boot_addr_out );

    boot_count_reg : gpr_ext port map ( PL  => rom_size,
                                        CLK => clk,
                                        FLG => boot_count_ctrl,
                                        DAT => boot_count_out );

    rom0 : rom_opt port map ( ADR  => dbus(15 downto 0),
                              R    => boot_active,
                              DAT  => rom_dbus,
                              SIZE => rom_size );

    ram0 : ram_ext_opt port map ( ADR => dbus(15 downto 0),
                                  PL  => dbus(23 downto 16),
                                  CLK => clk,
                                  FLG => ram_flg,
                                  DAT => ram_dbus );

    cpu0 : cpu port map ( CLK  => clk,
                          RST  => hard_rst,
                          DIN  => dbus(23 downto 16),
                          DOUT => cpu_dbus,
                          RFLG => rflg );

    boot_addr_ctrl(7) <= '1';
    boot_addr_ctrl(6) <= boot_init;
    boot_addr_ctrl(5 downto 3) <= "000";
    boot_addr_ctrl(2) <= boot_active;
    boot_addr_ctrl(1 downto 0) <= "00";

    boot_count_ctrl(7) <= '1';
    boot_count_ctrl(6) <= boot_init;
    boot_count_ctrl(5 downto 2) <= "0000";
    boot_count_ctrl(1) <= boot_active;
    boot_count_ctrl(0) <= '0';

    bootload : process(clk)
    begin
        if clk'event and clk = '0' then
            if boot_init = '1' then
                boot_init   <= '0';
                boot_active <= '1';
            elsif boot_active = '1' then
                if boot_count_out = "0000000000000001" then
                    boot_active <= '0';
                    boot_done   <= '1';
                end if;
            end if;
        end if;
    end process;

    hard_rst <= not boot_done;

    dbus_addr_gen : for i in 0 to 15 generate
        dbus(i) <= boot_addr_out(i) when boot_active = '1' else cpu_dbus(i);
    end generate dbus_addr_gen;

    dbus_sel(5) <= boot_active;
    dbus_sel(6) <= rflg(7) and boot_done;
    dbus_sel(7) <= not dbus_sel(6) and not dbus_sel(5);
    dbus_sel(4 downto 0) <= (others => '0');

    dbus_data_gen : for i in 16 to 23 generate
        dbus(i) <=    (dbus_sel(7) and cpu_dbus(i))
                   or (dbus_sel(6) and ram_dbus(i - 16))
                   or (dbus_sel(5) and rom_dbus(i - 16));
    end generate dbus_data_gen;

    ram_flg <= "01000000" when boot_active = '1'
               else rflg when boot_done = '1'
               else "00000000";

    oscillator : process
    begin
        wait for 1 ns; clk <= '1';
        wait for 1 ns; clk <= '0';
    end process;
end Behavioral;
