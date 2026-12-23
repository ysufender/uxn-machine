entity cpu is
    port ( CLK : in  bit;

           -- Datapath
           DIN : in  bit_vector(7 downto 0);
           DOUT: out bit_vector(7 downto 0);

           -- Request Flags
           -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Toggle (0)
           RFLG: out bit_vector(7 downto 0);

           -- Status Flags
           SFLG: out bit_vector(7 downto 0);
end cpu;

architecture Wiring of cpu is
    component gpr
        port ( PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Toggle (0)
               FLG : in  bit_vector(7 downto 0);
               DAT : out bit_vector(7 downto 0));
    end component;

    component cycle_ctr
        port ( RST : in  bit;
               CLK : in  bit;
               CTR : out bit_vector(7 downto 0));
    end component;

    signal dbus_in  : bit_vector(7 downto 0) := "00000000";
    signal dbus_out : bit_vector(7 downto 0) := "00000000";

    signal rflg_in  : bit_vector(7 downto 0) := "00000000";
    signal rflg_out : bit_vector(7 downto 0) := "00000000";

    signal sflg_in  : bit_vector(7 downto 0) := "00000000";
    signal sflg_out : bit_vector(7 downto 0) := "00000000";

    signal pc_in    : bit_vector(7 downto 0) := "00000000";
    signal pc_out   : bit_vector(7 downto 0) := "00000000";
    signal pc_stat  : bit_vector(7 downto 0) := "00000000";

    signal ir_in    : bit_vector(7 downto 0) := "00000000";
    signal ir_out   : bit_vector(7 downto 0) := "00000000";
    signal ir_stat  : bit_vector(7 downto 0) := "00000000";

    signal wsp_in   : bit_vector(7 downto 0) := "00000000";
    signal wsp_out  : bit_vector(7 downto 0) := "00000000";
    signal wsp_stat : bit_vector(7 downto 0) := "00000000";

    signal rsp_in   : bit_vector(7 downto 0) := "00000000";
    signal rsp_out  : bit_vector(7 downto 0) := "00000000";
    signal rsp_stat : bit_vector(7 downto 0) := "00000000";

    signal sub_cycle: bit_vector(7 downto 0) := "00000000";
    signal sub_rst  : bit                    := '0';
begin
    pcr : gpr port map ( PL => pc_in,  CLK => CLK, FLG => pc_stat,  DAT => pc_out );
    irr : gpr port map ( PL => ir_in,  CLK => CLK, FLG => ir_stat,  DAT => ir_out );
    wspr: gpr port map ( PL => wsp_in, CLK => CLK, FLG => wsp_stat, DAT => wsp_out );
    rspr: gpr port map ( PL => rsp_in, CLK => CLK, FLG => rsp_stat, DAT => rsp_out );

    dbus_in <= DIN;
    DOUT    <= dbus_out;

    RFLG    <= rflg_out;
    SFLG    <= sflg_out;

    dbus_gen : for i in 0 to 7 generate
    end generate dbus_gen;
end Wiring;

--entity cpu is
--    port ( CLK : in  bit;
--
--           -- Datapath
--           DIN : in  bit_vector(7 downto 0);
--           DOUT: out bit_vector(7 downto 0);
--
--           -- Request Flags
--           -- Read (7), Write (6), Invert (5), ShiftR (4), ShiftL (3), Inc (2), Dcr (1), Toggle (0)
--           RFLG: out bit_vector(7 downto 0);
--
--           -- Status Flags
--           SFLG: out bit_vector(7 downto 0);
--end cpu;
