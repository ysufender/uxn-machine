entity uxn_machine is
end uxn_machine;

architecture Wiring of uxn_machine is
    component ram
        port ( ADR : in  bit_vector(7 downto 0);
               PL  : in  bit_vector(7 downto 0);
               CLK : in  bit;
               R   : in  bit;
               W   : in  bit;
               DAT : out bit_vector(7 downto 0));
    end component;

    component rom
        port ( ADR : in  bit_vector(7 downto 0);
               CLK : in  bit;
               R   : in  bit;
               DAT : out bit_vector(7 downto 0));
    end component;
begin
end Wiring;
