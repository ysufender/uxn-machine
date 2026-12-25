entity alu is
    port ( A   : in  bit_vector(7 downto 0);
           B   : in  bit_vector(7 downto 0);
           OP  : in  bit_vector(3 downto 0);
           -- UXN Instruction Modifiers
           MODF: in  bit_vector(2 downto 0);
           -- Reserved Status Flags
           SFLG: out bit_vector(3 downto 0);
           RES : out bit_vector(7 downto 0));
end alu;

architecture Wiring of alu is
begin
    
end Wiring;
