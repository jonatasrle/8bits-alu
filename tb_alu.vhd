entity tb_alu is
end entity;

architecture sim of tb_alu is

    signal x1, x2 : bit_vector(7 downto 0);
    signal op     : bit_vector(2 downto 0);
    signal result : bit_vector(7 downto 0);
    signal z, c, s, v : bit;
    signal test_done : bit := '0';

begin

    UUT: entity work.alu
        port map (
            x1 => x1,
            x2 => x2,
            op => op,
            result => result,
            z => z,
            c => c,
            s => s,
            v => v
        );

    
stimulus: process
begin

    -- Test 1: Addition (5 + 3 = 8)
    x1 <= "00000101";
    x2 <= "00000011";
    op <= "000";

    wait for 10 ns;

    assert result = "00001000"
        report "ADD test failed"
        severity error;


    assert (z = '0' and c = '0' and s = '0' and v = '0')
    report "ADD flags failed"
    severity error;

    -- Test 2: Subtraction (5 - 3 = 2)
    op <= "001";

    wait for 10 ns;

    assert result = "00000010"
        report "SUB test failed"
        severity error;

    assert (z = '0' and c = '1' and s = '0' and v = '0')
    report "SUB flags failed"
    severity error;

    -- Test 3: Bitwise AND (5 AND 3 = 1)
    op <= "010";

    wait for 10 ns;

    assert result = "00000001"
        report "AND test failed"
        severity error;

    assert (z = '0' and c = '0' and s = '0' and v = '0')
    report "AND flags failed"
    severity error;

    -- Test 4: Bitwise OR (5 OR 3 = 7)
    op <= "011";

    wait for 10 ns;

    assert result = "00000111"
        report "OR test failed"
        severity error;

    assert (z = '0' and c = '0' and s = '0' and v = '0')
    report "OR flags failed"
    severity error;

    -- Test 5: Bitwise XOR (5 XOR 3 = 6)
    op <= "100";

    wait for 10 ns;

    assert result = "00000110"
        report "XOR test failed"
        severity error;

    assert (z = '0' and c = '0' and s = '0' and v = '0')
    report "XOR flags failed"
    severity error;

    -- Test 6: Unsigned addition carry (255 + 1)
    x1 <= "11111111";
    x2 <= "00000001";
    op <= "000";

    wait for 10 ns;

    assert result = "00000000"
        report "ADD boundary test failed"
        severity error;


    assert (z = '1' and c = '1' and s = '0' and v = '0')
    report "ADD boundary flags failed"
    severity error;


    -- Test 7: Unsigned subtraction borrow (3 - 5)
    x1 <= "00000011";
    x2 <= "00000101";
    op <= "001";

    wait for 10 ns;

    assert result = "11111110"
        report "SUB boundary test failed"
        severity error;

    assert (z = '0' and c = '0' and s = '1' and v = '0')
    report "SUB boundary flags failed"
    severity error;

    -- Test 8: Invalid operation 101
    op <= "101";

    wait for 10 ns;

    assert result = "00000000"
        report "Invalid OP 101 failed"
        severity error;

    assert (z = '1' and c = '0' and s = '0' and v = '0')
    report "Invalid OP 101 flags failed"
    severity error;

    -- Test 9: Invalid operation 110
    op <= "110";

    wait for 10 ns;

    assert result = "00000000"
        report "Invalid OP 110 failed"
        severity error;

    assert (z = '1' and c = '0' and s = '0' and v = '0')
    report "Invalid OP 110 flags failed"
    severity error;

    -- Test 10: Invalid operation 111
    op <= "111";

    wait for 10 ns;

    assert result = "00000000"
        report "Invalid OP 111 failed"
        severity error;

    assert (z = '1' and c = '0' and s = '0' and v = '0')
    report "Invalid OP 111 flags failed"
    severity error;
    
    -- Test 11: Signed addition overflow (127 + 1)
    x1 <= "01111111";
    x2 <= "00000001";
    op <= "000";

    wait for 10 ns;

    assert result = "10000000"
        report "Signed ADD overflow result failed"
        severity error;

    assert (z = '0' and c = '0' and s = '1' and v = '1')
    report "Signed ADD overflow flags failed"
    severity error;


    -- Test 12: Signed subtraction overflow (-128 - 1)
    x1 <= "10000000";
    x2 <= "00000001";
    op <= "001";

    wait for 10 ns;

    assert result = "01111111"
        report "Signed SUB overflow result failed"
        severity error;

    assert (z = '0' and c = '1' and s = '0' and v = '1')
    report "Signed SUB overflow flags failed"
    severity error;


    report "All ALU tests completed"
        severity note;

    test_done <= '1';

    wait;

end process;


end architecture sim;