entity demux8x256 is
    port ( DAT   : in  bit_vector(7 downto 0);
           DEMUX : out bit_vector(255 downto 0));
end demux8x256;

architecture Wiring of demux8x256 is
begin
    demux_gen : for i in 0 to 255 generate
        signal term : bit_vector(7 downto 0);
    begin
        bit_gen : for j in 0 to 7 generate
            term(j) <= DAT(j) xnor bit'val((i / (2 ** j)) mod 2);
        end generate bit_gen;

        DEMUX(i) <= term(0) and term(1) and term(2) and term(3)
                    and term(4) and term(5) and term(6) and term(7);
    end generate demux_gen;
end Wiring;

entity demux5x32 is
    port ( DAT   : in  bit_vector(4 downto 0);
           DEMUX : out bit_vector(31 downto 0));
end demux5x32;

architecture Wiring of demux5x32 is
begin
    demux_gen : for i in 0 to 31 generate
        signal term : bit_vector(4 downto 0);
    begin
        bit_gen : for j in 0 to 4 generate
            term(j) <= DAT(j) xnor bit'val((i / (2 ** j)) mod 2);
        end generate bit_gen;

        DEMUX(i) <= term(0) and term(1) and term(2)
                    and term(3) and term(4);
    end generate demux_gen;
end Wiring;
