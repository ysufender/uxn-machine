entity varvareal is
    port ( CLK      : in bit;
           RST      : in bit;
           BOOT_EN  : in bit;
           BOOT_ADR : in bit_vector(15 downto 0);
           BOOT_DAT : in bit_vector(7 downto 0));
end varvareal;

architecture Wiring of varvareal is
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

    component ram_ext_opt
        port ( ADR : in  bit_vector(15 downto 0);
               PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Reset (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(7 downto 0));
    end component;

    signal cpu_dbus : bit_vector(23 downto 0);
    signal cpu_din  : bit_vector(7 downto 0);
    signal rflg     : bit_vector(7 downto 0);

    signal ram_adr  : bit_vector(15 downto 0);
    signal ram_pl   : bit_vector(7 downto 0);
    signal ram_flg  : bit_vector(7 downto 0);
    signal ram_dbus : bit_vector(7 downto 0);
begin
    cpu0 : cpu port map ( CLK  => CLK,
                          RST  => RST,
                          DIN  => cpu_din,
                          DOUT => cpu_dbus,
                          RFLG => rflg );

    ram0 : ram_ext_opt port map ( ADR => ram_adr,
                                  PL  => ram_pl,
                                  CLK => CLK,
                                  FLG => ram_flg,
                                  DAT => ram_dbus );

    ram_adr <= BOOT_ADR when BOOT_EN = '1'
               else cpu_dbus(15 downto 0);

    ram_pl <= BOOT_DAT when BOOT_EN = '1'
              else cpu_dbus(23 downto 16);

    ram_flg <= "01000000" when BOOT_EN = '1'
               else rflg;

    cpu_din <= ram_dbus when rflg(7) = '1'
               else cpu_dbus(23 downto 16);

end Wiring;
