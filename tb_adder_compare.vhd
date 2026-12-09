entity tb_adder_compare is
end entity;

architecture sim of tb_adder_compare is

    signal a, b: bit_vector(7 downto 0);
    signal cin: bit;

    signal rca_sum: bit_vector(7 downto 0);
    signal rca_cout: bit;

    signal cla_sum: bit_vector(7 downto 0);
    signal cla_cout: bit;

    -- Convert an integer into an 8-bit vector.
    function to_bits8(value: integer) return bit_vector is
        variable result: bit_vector(7 downto 0);
        variable n: integer := value mod 256;
    begin
        for i in 0 to 7 loop
            if (n mod 2) = 1 then
                result(i) := '1';
            else
                result(i) := '0';
            end if;

            n := n / 2;
        end loop;

        return result;
    end function;

begin

    -- Ripple-Carry Adder
    U_RCA: entity work.adder
        port map (
            cin  => cin,
            a    => a,
            b    => b,
            sum  => rca_sum,
            cout => rca_cout
        );

    -- Carry-Lookahead Adder
    U_CLA: entity work.adder_cla
        port map (
            cin  => cin,
            a    => a,
            b    => b,
            sum  => cla_sum,
            cout => cla_cout
        );

    stimulus: process

        variable expected_total: integer;
        variable expected_sum: bit_vector(7 downto 0);
        variable expected_cout: bit;
        variable test_count: natural := 0;

    begin

        for ai in 0 to 255 loop
            for bi in 0 to 255 loop
                for ci in 0 to 1 loop

                    -- Apply input values
                    a <= to_bits8(ai);
                    b <= to_bits8(bi);

                    if ci = 0 then
                        cin <= '0';
                    else
                        cin <= '1';
                    end if;

                    -- Independent reference model
                    expected_total := ai + bi + ci;
                    expected_sum := to_bits8(expected_total);

                    if expected_total >= 256 then
                        expected_cout := '1';
                    else
                        expected_cout := '0';
                    end if;

                    -- Allow combinational logic to settle
                    wait for 1 ns;

                    -- Verify Ripple-Carry Adder
                    assert rca_sum = expected_sum
                        report "RCA sum mismatch: A=" &
                               integer'image(ai) &
                               " B=" & integer'image(bi) &
                               " Cin=" & integer'image(ci)
                        severity error;

                    assert rca_cout = expected_cout
                        report "RCA carry mismatch: A=" &
                               integer'image(ai) &
                               " B=" & integer'image(bi) &
                               " Cin=" & integer'image(ci)
                        severity error;

                    -- Verify Carry-Lookahead Adder
                    assert cla_sum = expected_sum
                        report "CLA sum mismatch: A=" &
                               integer'image(ai) &
                               " B=" & integer'image(bi) &
                               " Cin=" & integer'image(ci)
                        severity error;

                    assert cla_cout = expected_cout
                        report "CLA carry mismatch: A=" &
                               integer'image(ai) &
                               " B=" & integer'image(bi) &
                               " Cin=" & integer'image(ci)
                        severity error;

                    test_count := test_count + 1;

                end loop;
            end loop;
        end loop;

        report "Exhaustive adder verification passed: " &
               integer'image(test_count) & " cases"
            severity note;

        wait;

    end process;

end architecture sim;