-- 8-bit ALU verification testbench.
-- No IEEE packages required: uses bit, bit_vector and integer.
-- Default: directed tests only. Enable RUN_EXHAUSTIVE for all input pairs.

entity tb_alu is
    generic (
        RUN_EXHAUSTIVE : boolean := false;
        USE_CLA        : boolean := false
    );
end entity;

architecture sim of tb_alu is

    signal x1, x2    : bit_vector(7 downto 0);
    signal op        : bit_vector(2 downto 0);
    signal result    : bit_vector(7 downto 0);
    signal z, c, s, v : bit;
    signal test_done : bit := '0';

    -- Convert an integer to an 8-bit pattern (modulo 256).
    function to_bits8(value : integer) return bit_vector is
        variable bits : bit_vector(7 downto 0);
        variable n    : integer := value mod 256;
    begin
        for i in 0 to 7 loop
            if (n mod 2) = 1 then
                bits(i) := '1';
            else
                bits(i) := '0';
            end if;
            n := n / 2;
        end loop;
        return bits;
    end function;

    -- Convert an integer in [0, 7] to a 3-bit opcode.
    function to_bits3(value : integer) return bit_vector is
        variable bits : bit_vector(2 downto 0);
        variable n    : integer := value;
    begin
        for i in 0 to 2 loop
            if (n mod 2) = 1 then
                bits(i) := '1';
            else
                bits(i) := '0';
            end if;
            n := n / 2;
        end loop;
        return bits;
    end function;

    -- Interpret a bit_vector as an unsigned integer.
    function unsigned_value(bits : bit_vector) return integer is
        variable n : integer := 0;
    begin
        for i in bits'range loop
            n := n * 2;
            if bits(i) = '1' then
                n := n + 1;
            end if;
        end loop;
        return n;
    end function;

    -- Interpret the same bits as two's-complement signed integer.
    function signed8(bits : bit_vector(7 downto 0)) return integer is
        variable n : integer := unsigned_value(bits);
    begin
        if bits(7) = '1' then
            n := n - 256;
        end if;
        return n;
    end function;

    -- Reference result: arithmetic is calculated with integers rather
    -- than reproducing the hardware ripple-carry algorithm.
    function reference_result(
        a, b      : bit_vector(7 downto 0);
        operation : bit_vector(2 downto 0)
    ) return bit_vector is
        variable expected : bit_vector(7 downto 0);
    begin
        case operation is
            when "000" => expected := to_bits8(unsigned_value(a) + unsigned_value(b));
            when "001" => expected := to_bits8(unsigned_value(a) - unsigned_value(b));
            when "010" => expected := a and b;
            when "011" => expected := a or b;
            when "100" => expected := a xor b;
            when others => expected := (others => '0');
        end case;
        return expected;
    end function;

begin

    UUT: entity work.alu
        generic map (
            USE_CLA => USE_CLA
        )
        port map (
            x1     => x1,
            x2     => x2,
            op     => op,
            result => result,
            z      => z,
            c      => c,
            s      => s,
            v      => v
        );

    stimulus: process
        variable test_count : natural := 0;

        -- Apply one test and check each output independently.
        procedure check_alu (
            constant test_name : in string;
            constant a, b      : in bit_vector(7 downto 0);
            constant operation : in bit_vector(2 downto 0);
            constant expected  : in bit_vector(7 downto 0);
            constant ez, ec, es, ev : in bit;
            constant interval  : in time := 10 ns
        ) is
        begin
            x1 <= a;
            x2 <= b;
            op <= operation;

            wait for interval;

            assert result = expected
                report test_name & ": result failed"
                severity error;
            assert z = ez
                report test_name & ": Z flag failed"
                severity error;
            assert c = ec
                report test_name & ": C flag failed"
                severity error;
            assert s = es
                report test_name & ": S flag failed"
                severity error;
            assert v = ev
                report test_name & ": V flag failed"
                severity error;

            test_count := test_count + 1;
        end procedure;

        -- Automatically calculate expectations from a reference model.
        -- C on SUB means NO unsigned borrow; V means signed overflow.
        procedure check_reference (
            constant a, b      : in bit_vector(7 downto 0);
            constant operation : in bit_vector(2 downto 0)
        ) is
            variable expected : bit_vector(7 downto 0);
            variable ez, ec, es, ev : bit;
            variable ua, ub, sa, sb : integer;
            variable signed_math    : integer;
        begin
            ua := unsigned_value(a);
            ub := unsigned_value(b);
            sa := signed8(a);
            sb := signed8(b);
            expected := reference_result(a, b, operation);

            ez := '0';
            ec := '0';
            es := expected(7);
            ev := '0';

            if expected = "00000000" then
                ez := '1';
            end if;

            if operation = "000" then
                if ua + ub >= 256 then
                    ec := '1';
                end if;
                signed_math := sa + sb;
                if signed_math < -128 or signed_math > 127 then
                    ev := '1';
                end if;
            elsif operation = "001" then
                if ua >= ub then
                    ec := '1';
                end if;
                signed_math := sa - sb;
                if signed_math < -128 or signed_math > 127 then
                    ev := '1';
                end if;
            end if;

            check_alu(
                "AUTO op=" & integer'image(unsigned_value(operation)) &
                " a=" & integer'image(ua) &
                " b=" & integer'image(ub),
                a, b, operation, expected, ez, ec, es, ev, 1 ns
            );
        end procedure;

    begin
        -- Original twelve tests (same expected outputs and flags).
        check_alu("ADD 5+3",         "00000101", "00000011", "000", "00001000", '0','0','0','0');
        check_alu("SUB 5-3",         "00000101", "00000011", "001", "00000010", '0','1','0','0');
        check_alu("AND 5,3",         "00000101", "00000011", "010", "00000001", '0','0','0','0');
        check_alu("OR 5,3",          "00000101", "00000011", "011", "00000111", '0','0','0','0');
        check_alu("XOR 5,3",         "00000101", "00000011", "100", "00000110", '0','0','0','0');
        check_alu("ADD carry",       "11111111", "00000001", "000", "00000000", '1','1','0','0');
        check_alu("SUB borrow",      "00000011", "00000101", "001", "11111110", '0','0','1','0');
        check_alu("Invalid 101",     "00000011", "00000101", "101", "00000000", '1','0','0','0');
        check_alu("Invalid 110",     "00000011", "00000101", "110", "00000000", '1','0','0','0');
        check_alu("Invalid 111",     "00000011", "00000101", "111", "00000000", '1','0','0','0');
        check_alu("ADD overflow",    "01111111", "00000001", "000", "10000000", '0','0','1','1');
        check_alu("SUB overflow",    "10000000", "00000001", "001", "01111111", '0','1','0','1');

        -- More ADD cases: zero, signs, carry and both overflow directions.
        check_alu("ADD zero+zero",   "00000000", "00000000", "000", "00000000", '1','0','0','0');
        check_alu("ADD zero+one",    "00000000", "00000001", "000", "00000001", '0','0','0','0');
        check_alu("ADD max+zero",    "11111111", "00000000", "000", "11111111", '0','0','1','0');
        check_alu("ADD 127+zero",    "01111111", "00000000", "000", "01111111", '0','0','0','0');
        check_alu("ADD 64+64",       "01000000", "01000000", "000", "10000000", '0','0','1','1');
        check_alu("ADD -128+-128",   "10000000", "10000000", "000", "00000000", '1','1','0','1');
        check_alu("ADD -3+5",        "11111101", "00000101", "000", "00000010", '0','1','0','0');
        check_alu("ADD -1+-1",       "11111111", "11111111", "000", "11111110", '0','1','1','0');
        check_alu("ADD -128+127",    "10000000", "01111111", "000", "11111111", '0','0','1','0');
        check_alu("ADD zero+max",    "00000000", "11111111", "000", "11111111", '0','0','1','0');

        -- More SUB cases: equality, borrow and both overflow directions.
        check_alu("SUB 5-5",         "00000101", "00000101", "001", "00000000", '1','1','0','0');
        check_alu("SUB zero-zero",   "00000000", "00000000", "001", "00000000", '1','1','0','0');
        check_alu("SUB zero-one",    "00000000", "00000001", "001", "11111111", '0','0','1','0');
        check_alu("SUB max-max",     "11111111", "11111111", "001", "00000000", '1','1','0','0');
        check_alu("SUB max-one",     "11111111", "00000001", "001", "11111110", '0','1','1','0');
        check_alu("SUB 127-(-1)",    "01111111", "11111111", "001", "10000000", '0','0','1','1');
        check_alu("SUB -128-(-1)",   "10000000", "11111111", "001", "10000001", '0','0','1','0');
        check_alu("SUB 0-(-128)",    "00000000", "10000000", "001", "10000000", '0','0','1','1');
        check_alu("SUB 127-(-128)",  "01111111", "10000000", "001", "11111111", '0','0','1','1');
        check_alu("SUB -128-127",    "10000000", "01111111", "001", "00000001", '0','1','0','1');
        check_alu("SUB -128-(-128)", "10000000", "10000000", "001", "00000000", '1','1','0','0');

        -- Logical operations: zero and most significant bit.
        check_alu("AND with zero",   "11111111", "00000000", "010", "00000000", '1','0','0','0');
        check_alu("AND high bit",    "10000000", "11111111", "010", "10000000", '0','0','1','0');
        check_alu("OR zero-zero",    "00000000", "00000000", "011", "00000000", '1','0','0','0');
        check_alu("OR high bit",     "10000000", "00000001", "011", "10000001", '0','0','1','0');
        check_alu("XOR equal",       "11111111", "11111111", "100", "00000000", '1','0','0','0');
        check_alu("XOR high bit",    "10000000", "00000001", "100", "10000001", '0','0','1','0');
        check_alu("XOR zero-zero",   "00000000", "00000000", "100", "00000000", '1','0','0','0');

        -- Invalid operations should ignore arbitrary nonzero operands.
        check_alu("Invalid high bits","11111111", "10000000", "111", "00000000", '1','0','0','0');

        report "Directed ALU tests passed: " & integer'image(test_count)
            severity note;

        -- Optional exhaustive mode: 256 x 256 x 8 = 524288 cases.
        -- Do not request a VCD for this mode: the trace would be enormous.
        if RUN_EXHAUSTIVE then
            for ai in 0 to 255 loop
                for bi in 0 to 255 loop
                    for oi in 0 to 7 loop
                        check_reference(to_bits8(ai), to_bits8(bi), to_bits3(oi));
                    end loop;
                end loop;
            end loop;
        end if;

        report "All ALU tests passed: " & integer'image(test_count)
            severity note;

        test_done <= '1';
        wait;
    end process;

end architecture sim;
