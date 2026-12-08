entity adder_cla is
    port (
        cin: in bit;
        a, b: in bit_vector(7 downto 0);
        sum: out bit_vector(7 downto 0);
        cout: out bit
    );
end entity;

architecture rtl of adder_cla is
    signal p, g: bit_vector(7 downto 0);
    signal c: bit_vector(8 downto 0);
begin
    c(0) <= cin;

    gen_pg: for i in 0 to 7 generate
        p(i) <= a(i) xor b(i);
        g(i) <= a(i) and b(i);
    end generate;

    -- Primeiro grupo CLA: bits 0 a 3

    c(1) <= g(0) or
            (p(0) and c(0));

    c(2) <= g(1) or
            (p(1) and g(0)) or
            (p(1) and p(0) and c(0));

    c(3) <= g(2) or
            (p(2) and g(1)) or
            (p(2) and p(1) and g(0)) or
            (p(2) and p(1) and p(0) and c(0));

    c(4) <= g(3) or
            (p(3) and g(2)) or
            (p(3) and p(2) and g(1)) or
            (p(3) and p(2) and p(1) and g(0)) or
            (p(3) and p(2) and p(1) and p(0) and c(0));

    -- Segundo grupo CLA: bits 4 a 7

    c(5) <= g(4) or
            (p(4) and c(4));

    c(6) <= g(5) or
            (p(5) and g(4)) or
            (p(5) and p(4) and c(4));

    c(7) <= g(6) or
            (p(6) and g(5)) or
            (p(6) and p(5) and g(4)) or
            (p(6) and p(5) and p(4) and c(4));

    c(8) <= g(7) or
            (p(7) and g(6)) or
            (p(7) and p(6) and g(5)) or
            (p(7) and p(6) and p(5) and g(4)) or
            (p(7) and p(6) and p(5) and p(4) and c(4));

    -- Saídas do somador

    gen_sum: for i in 0 to 7 generate
        sum(i) <= p(i) xor c(i);
    end generate;

    cout <= c(8);


end architecture rtl;
