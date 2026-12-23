entity and16 is
    port ( A : in  bit_vector(15 downto 0);
           B : in  bit_vector(15 downto 0);
           R : out bit_vector(15 downto 0));
end and16;

architecture Wiring of and16 is
begin
    res_gen : for i in 0 to 15 generate
        R(i) <= A(i) and B(i);
    end generate res_gen;
end Wiring;
