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
        port ( ADR : in  bit_vector(15 downto 0);
               R   : in  bit;
               DAT : out bit_vector(7 downto 0));
    end component;

    component ram_opt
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

    constant rom_size : bit_vector(15 downto 0) := "0000000000000000";

    signal hard_rst : bit                       := '1';
    signal clk      : bit                       := '0';

    signal dbus     : bit_vector(23 downto 0)   := "000000000000000000000000";
    signal rflg : bit_vector(7 downto 0)        := "00000000";

    signal rom_dbus : bit_vector(7 downto 0)    := "00000000";
    signal ram_dbus : bit_vector(7 downto 0)    := "00000000";
    signal cpu_dbus : bit_vector(23 downto 0)   := "000000000000000000000000";

    -- CPU (7), RAM (6), ROM(5)
    signal dbus_sel : bit_vector(7 downto 0)    := "00000000";
begin
    oscillator : process
    begin
        wait for 1 ns; clk <= '1';
        wait for 1 ns; clk <= '0';
    end process;

    bootload : process
    begin
        wait for 5 ns;
        hard_rst <= '0';
        wait;
    end process;

    boot_ctr : gpr_ext port ( PL  => ;
                              CLK : in  bit;
                              -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
                              FLG : in  bit_vector(7 downto 0);
                              DAT : out bit_vector(15 downto 0));

    rom0 : rom_opt port map ( ADR => dbus(15 downto 0),
                              R => '1',
                              DAT => rom_dbus);

    ram0 : ram_opt port map ( ADR => dbus(15 downto 0),
                              PL  => dbus(23 downto 16),
                              CLK => clk,
                              FLG => rflg,
                              DAT => ram_dbus);

    cpu0 : cpu port map ( CLK   => clk,
                          RST   => hard_rst,
                          DIN   => dbus(23 downto 16),
                          DOUT  => cpu_dbus,
                          RFLG  => rflg);

    dbus_addr_gen : for i in 0 to 15 generate
        dbus(i) <=  cpu_dbus(i);
    end generate dbus_addr_gen;

    dbus_data_gen : for i in 16 to 23 generate
        dbus(i) <=    (dbus_sel(7) and cpu_dbus(i))
                   or (dbus_sel(6) and ram_dbus(i - 16))
                   or (dbus_sel(5) and rom_dbus(i - 16));
    end generate dbus_data_gen;

    dbus_sel(7) <= not dbus_sel(6) and not dbus_sel(5);
    dbus_sel(6) <= rflg(7);
end Behavioral;
