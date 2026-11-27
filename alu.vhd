entity alu is port (
    x1, x2: in bit_vector (7 downto 0);
    op: in bit_vector (2 downto 0);
    result: out bit_vector (7 downto 0)
);
end entity;

architecture rtl of alu is
    signal sum_result: bit_vector (7 downto 0);
    signal and_result: bit_vector (7 downto 0);
    signal or_result: bit_vector (7 downto 0);
    signal xor_result: bit_vector (7 downto 0);
    signal carry_sum: bit;
    signal sub_mode: bit;
    signal b_modified: bit_vector (7 downto 0);

begin

    gen_invert: for i in 0 to 7 generate
        b_modified(i) <= x2(i) xor sub_mode;
    end generate;

    with op select
        result <= sum_result when "000", -- addition
                  sum_result when "001", -- subtraction
                  and_result when "010", -- bitwise AND
                  or_result when "011", -- bitwise OR
                  xor_result when "100", -- bitwise XOR
                  (others => '0') when others; -- default case

        sub_mode <= '1' when op = "001" else '0'; -- set sub_mode for subtraction

    and_result <= x1 and x2;
    or_result <= x1 or x2;
    xor_result <= x1 xor x2;

    U_ADDER: entity work.adder
        port map (
            cin => sub_mode,
            a => x1,
            b => b_modified,
            sum => sum_result,
            cout => carry_sum
        );

end architecture rtl;
