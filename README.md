# 8-bit Arithmetic Logic Unit (ALU) in VHDL

A combinational 8-bit ALU designed in VHDL, featuring a custom ripple-carry adder, shared addition/subtraction hardware, bitwise operations, and processor-style status flags.

The design uses the built-in `bit` and `bit_vector` types, without IEEE arithmetic packages. Its behavior was verified with GHDL through directed tests and exhaustive input testing.

## Features

- 8-bit operands (`x1`, `x2`) and an 8-bit result
- Five operations selected by a 3-bit opcode
- Shared ripple-carry adder for addition and subtraction
- Zero, Carry, Sign, and signed Overflow flags (`Z`, `C`, `S`, `V`)
- Self-checking testbench with an independent integer-based reference model

### Operations

| `op` | Operation | Description |
| --- | --- | --- |
| `000` | ADD | `x1 + x2` |
| `001` | SUB | `x1 - x2` |
| `010` | AND | Bitwise AND |
| `011` | OR | Bitwise OR |
| `100` | XOR | Bitwise XOR |
| `101`–`111` | Reserved | Result set to zero |

Arithmetic results are calculated modulo 256. The same 8-bit pattern can be interpreted as an unsigned value (`0` to `255`) or as a signed two's-complement value (`-128` to `127`). The adder itself does not distinguish between them.

### Status flags

| Flag | Meaning | Behavior |
| --- | --- | --- |
| `Z` | Zero | `1` if the 8-bit result is zero |
| `C` | Carry | ADD: carry out; SUB: `1` if there is **no unsigned borrow** |
| `S` | Sign bit | Copies `result(7)` |
| `V` | Signed overflow | `1` when an ADD/SUB result is outside the signed 8-bit range |

`Z` and `S` reflect the selected result for all opcodes. `C` and `V` are zero for bitwise and reserved operations. The reserved opcodes therefore produce `Z = 1`.

## Design

The arithmetic unit is an 8-bit **ripple-carry adder**, built from bitwise XOR, AND, and OR equations using a VHDL `for generate` statement. Subtraction reuses that same adder through two's complement:

```text
sub_mode = 1 for SUB, otherwise 0
B_modified = x2 XOR sub_mode
arithmetic_result = x1 + B_modified + sub_mode
```

The ALU computes the arithmetic and bitwise results, then selects one using `op`. Flags are derived from the selected result, adder carry-out, and operand sign bits.

## Project files

```text
8bits-alu/
├── adder.vhd       # 8-bit ripple-carry adder
├── alu.vhd         # ALU operations, selection logic, and flags
├── tb_alu.vhd      # Directed and exhaustive self-checking tests
└── README.md
```

## Simulation and verification

**Requirements:** [GHDL](https://github.com/ghdl/ghdl) and, optionally, [GTKWave](https://gtkwave.sourceforge.net/) for waveform inspection.

From the repository root, analyze and elaborate the design:

```bash
ghdl -a --std=08 adder.vhd alu.vhd tb_alu.vhd
ghdl -e --std=08 tb_alu
```

Run the **41 directed tests** and generate a VCD waveform:

```bash
ghdl -r --std=08 tb_alu --assert-level=error --vcd=alu_debug.vcd
```

Open `alu_debug.vcd` in GTKWave to inspect the operands, opcode, result, and flags.

Run **exhaustive verification**, covering all `256 × 256 × 8 = 524,288` combinations of operands and opcodes:

```bash
ghdl -r --std=08 tb_alu -gRUN_EXHAUSTIVE=true --assert-level=error
```

Exhaustive mode also runs the 41 directed tests, for **524,329 total test cases**. It calculates expected results and flags using integer arithmetic and compares every ALU output with `assert`. Avoid generating a VCD file in this mode because of its size.

**Verification result:** Both directed and exhaustive simulations passed in GHDL. These are functional simulation results; synthesis, physical timing, and FPGA resource usage have **not** yet been evaluated.

## Next steps

- Run synthesis and inspect the inferred hardware structure
- Analyze the ripple-carry critical path and resource usage
- Compare the architecture with a faster adder implementation
- Add an architecture diagram and representative GTKWave captures

## Tools

VHDL · GHDL · GTKWave · Git / GitHub
