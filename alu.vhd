
entity alu is port (
    a, b: in bit_vector (7 downto 0);
    op: in bit_vector (2 downto 0);
    result: out bit_vector (7 downto 0)
);
end entity;

architecture rtl of alu is
    signal soma: bit_vector (7 downto 0);
    signal sub: bit_vector (7 downto 0);
    signal and_result: bit_vector (7 downto 0);
    signal or_result: bit_vector (7 downto 0);
    signal xor_result: bit_vector (7 downto 0);

begin

    process(a, b, op)
    begin
        if op = "000" then
            soma <= a + b;
        elsif op = "001" then
            sub <= a - b;
        elsif op = "010" then
            and_result <= a and b;
        elsif op = "011" then
            or_result <= a or b;
        elsif op = "100" then
            xor_result <= a xor b;
        end if;
    end process;

end architecture rtl;
