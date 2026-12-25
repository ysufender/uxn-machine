entity nequ is
    port ( A   : in  bit_vector(7 downto 0);
           B   : in  bit_vector(7 downto 0);
           NEQ : in  bit;
           RES : out bit_vector(7 downto 0));
end nequ;

architecture Wiring of nequ is
begin
    res_gen : for i in 1 to 7 generate
        RES(i) <= '0';
    end generate res_gen;

    RES(0) <=     (    NEQ and     (A xor B))
               or (not NEQ and not (A xor B));
end Wiring;
