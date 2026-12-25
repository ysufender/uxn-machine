entity comparator is
    port ( A : in  bit_vector(7 downto 0);
           B : in  bit_vector(7 downto 0);
           G : out bit;
           E : out bit;
           L : out bit);
end comparator;

architecture Wiring of comparator is
    signal xorred : bit_vector(7 downto 0) := "00000000";
    signal greater: bit_vector(7 downto 0) := "00000000";
    signal lesser : bit_vector(7 downto 0) := "00000000";
    signal equal  : bit_vector(7 downto 0) := "00000000";
begin
    xorred  <= A xor B;
    greater <= xorred and A;
    lesser  <= xorred and B;
    equal   <= not xorred;

    G <= greater(7)
      or (equal(7) and greater(6))
      or (equal(7) and equal(6) and greater(5))
      or (equal(7) and equal(6) and equal(5) and greater(4))
      or (equal(7) and equal(6) and equal(5) and equal(4) and greater(3))
      or (equal(7) and equal(6) and equal(5) and equal(4) and equal(3) and greater(2))
      or (equal(7) and equal(6) and equal(5) and equal(4) and equal(3) and equal(2) and greater(1))
      or (equal(7) and equal(6) and equal(5) and equal(4) and equal(3) and equal(2) and equal(1) and greater(0));

    L <= lesser(7)
      or (equal(7) and lesser(6))
      or (equal(7) and equal(6) and lesser(5))
      or (equal(7) and equal(6) and equal(5) and lesser(4))
      or (equal(7) and equal(6) and equal(5) and equal(4) and lesser(3))
      or (equal(7) and equal(6) and equal(5) and equal(4) and equal(3) and lesser(2))
      or (equal(7) and equal(6) and equal(5) and equal(4) and equal(3) and equal(2) and lesser(1))
      or (equal(7) and equal(6) and equal(5) and equal(4) and equal(3) and equal(2) and equal(1) and lesser(0));

    E <= equal(7) and equal(6) and equal(5) and equal(4)
     and equal(3) and equal(2) and equal(1) and equal(0);
end Wiring;
