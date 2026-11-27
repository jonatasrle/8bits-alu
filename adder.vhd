entity adder is
    port (
        cin: in bit;
        a, b: in bit_vector (7 downto 0);
        sum: out bit_vector (7 downto 0);
        cout: out bit
    );
end entity;

architecture rtl of adder is
    signal c: bit_vector (8 downto 0);

begin
    c(0) <= cin;

    gen_adder: for i in 0 to 7 generate
        sum(i) <= a(i) xor b(i) xor c(i); -- sum bit
        c(i + 1) <= (a(i) and b(i)) or (c(i) and (a(i) xor b(i))); -- carry bit
    end generate;

    cout <= c(8);

end architecture rtl;