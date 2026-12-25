entity shf is
    port ( A   : in  bit_vector(7 downto 0);
           B   : in  bit_vector(7 downto 0);
           RES : out bit_vector(7 downto 0));
end shf;

architecture Wiring of shf is
    signal shr1_data : bit_vector(7 downto 0);
    signal shr2_data : bit_vector(7 downto 0);
    signal shr4_data : bit_vector(7 downto 0);
    signal shr8_data : bit_vector(7 downto 0);

    signal shr1 : bit_vector(7 downto 0);
    signal shr2 : bit_vector(7 downto 0);
    signal shr4 : bit_vector(7 downto 0);
    signal shr8 : bit_vector(7 downto 0);

    signal shl1_data : bit_vector(7 downto 0);
    signal shl2_data : bit_vector(7 downto 0);
    signal shl4_data : bit_vector(7 downto 0);
    signal shl8_data : bit_vector(7 downto 0);

    signal shl1 : bit_vector(7 downto 0);
    signal shl2 : bit_vector(7 downto 0);
    signal shl4 : bit_vector(7 downto 0);
    signal shl8 : bit_vector(7 downto 0);
begin
    shr1_data <= '0' & A(7 downto 1);
    shr2_data <= "00" & shr1(7 downto 2);
    shr4_data <= "0000" & shr2(7 downto 4);
    shr8_data <= (others => '0');

    shr1_gen : for i in 0 to 7 generate
        shr1(i) <= (A(i) and not B(0)) or (shr1_data(i) and B(0));
        shr2(i) <= (shr1(i) and not B(1)) or (shr2_data(i) and B(1));
        shr4(i) <= (shr2(i) and not B(2)) or (shr4_data(i) and B(2));
        shr8(i) <= (shr4(i) and not B(3)) or (shr8_data(i) and B(3));
    end generate shr1_gen;

    shl1_data <= shr8(6 downto 0) & '0';
    shl2_data <= shl1(5 downto 0) & "00";
    shl4_data <= shl2(3 downto 0) & "0000";
    shl8_data <= (others => '0');

    shl1_gen : for i in 0 to 7 generate
        shl1(i) <= (shr8(i) and not B(4)) or (shl1_data(i) and B(4));
        shl2(i) <= (shl1(i) and not B(5)) or (shl2_data(i) and B(5));
        shl4(i) <= (shl2(i) and not B(6)) or (shl4_data(i) and B(6));
        shl8(i) <= (shl4(i) and not B(7)) or (shl8_data(i) and B(7));
    end generate shl1_gen;

    RES <= shl8;
end Wiring;
