# 8-bit Arithmetic Logic Unit (ALU) in VHDL

An 8-bit combinational ALU implemented in VHDL, with a custom ripple-carry adder, shared addition/subtraction hardware, bitwise operations, and status flags.

The design uses the built-in `bit` and `bit_vector` types without IEEE arithmetic packages. It has been functionally verified with GHDL and synthesized using GHDL, Yosys, and ABC.

## Features

- Two 8-bit operands (`x1`, `x2`) and an 8-bit result
- Five operations selected by a 3-bit opcode
- Shared ripple-carry adder for addition and subtraction
- Zero, Carry, Sign, and signed Overflow flags (`Z`, `C`, `S`, `V`)
- Self-checking testbench with directed and exhaustive verification

### Operations

| `op` | Operation | Description |
| --- | --- | --- |
| `000` | ADD | `x1 + x2` |
| `001` | SUB | `x1 - x2` |
| `010` | AND | Bitwise AND |
| `011` | OR | Bitwise OR |
| `100` | XOR | Bitwise XOR |
| `101`–`111` | Reserved | Result set to zero |

Arithmetic results wrap modulo 256. The same 8-bit pattern may be interpreted as unsigned (`0` to `255`) or signed two's complement (`-128` to `127`).

### Status flags

| Flag | Meaning | Behavior |
| --- | --- | --- |
| `Z` | Zero | `1` when the selected result is zero |
| `C` | Carry | ADD: carry-out; SUB: `1` when there is **no unsigned borrow** |
| `S` | Sign | Copies `result(7)` |
| `V` | Signed overflow | `1` when an ADD/SUB result overflows the signed 8-bit range |

`Z` and `S` reflect the selected result for every opcode. `C` and `V` are zero for logical and reserved operations; reserved operations consequently set `Z = 1`.

## Architecture

The arithmetic path uses an 8-bit **ripple-carry adder** built with XOR, AND, and OR equations and a VHDL `for generate` statement. Addition and subtraction share this hardware through two's complement:

```text
sub_mode = 1 for SUB, otherwise 0
B_modified = x2 XOR sub_mode
arithmetic_result = x1 + B_modified + sub_mode
```

The ALU selects between the arithmetic and bitwise results according to `op`. Flags are derived from the selected result, carry-out, and operand sign bits. The design is fully combinational: it contains no registers or clock.

## Project files

```text
8bits-alu/
├── adder.vhd       # 8-bit ripple-carry adder
├── alu.vhd         # Operations, output selection, and flags
├── tb_alu.vhd      # Self-checking verification testbench
└── README.md
```

Generated netlists, logs, and waveforms can be kept in a local `build/` directory.

## Simulation and verification

**Requirements:** [GHDL](https://github.com/ghdl/ghdl); [GTKWave](https://gtkwave.sourceforge.net/) is optional for waveforms.

From the repository root:

```bash
ghdl -a --std=08 adder.vhd alu.vhd tb_alu.vhd
ghdl -e --std=08 tb_alu
```

Run **41 directed tests** and generate a waveform:

```bash
ghdl -r --std=08 tb_alu --assert-level=error --vcd=alu_debug.vcd
```

Run **exhaustive verification**, testing all `256 × 256 × 8 = 524,288` operand/opcode combinations:

```bash
ghdl -r --std=08 tb_alu -gRUN_EXHAUSTIVE=true --assert-level=error
```

Exhaustive mode also runs the directed cases, for **524,329 total test cases**. Expected results and flags come from an independent integer-based reference model. Both verification modes passed in GHDL. Avoid generating a VCD during exhaustive testing because of the file size.

## Logic synthesis

**Tools:** GHDL (VHDL synthesis), [Yosys](https://yosyshq.net/yosys/), and ABC (logic optimization). The commands below assume `ghdl` and `yosys` are available in the terminal.

First translate the VHDL design to a Verilog netlist (excluding the testbench):

```bash
mkdir -p build
ghdl --synth --std=08 --out=verilog -o=build/alu_synth.v adder.vhd alu.vhd -e alu
```

Then synthesize and inspect the complete ALU:

```bash
yosys -l build/alu_yosys.log -p "read_verilog build/alu_synth.v; hierarchy -check -top alu; synth -top alu; stat; write_verilog -noattr build/alu_mapped.v"
```

For comparable topological-depth measurements, run synthesis and `ltp` in the same Yosys session:

```bash
yosys -l build/alu_depth.log -p "read_verilog build/alu_synth.v; hierarchy -check -top alu; synth -top alu; flatten; ltp -noff; stat"
yosys -l build/adder_depth.log -p "read_verilog build/alu_synth.v; hierarchy -check -top adder_Brtl; synth -top adder_Brtl; ltp -noff; stat"
```

### Results

| Design | Generic logic cells | Longest topological path | Path endpoints |
| --- | ---: | ---: | --- |
| 8-bit ripple-carry adder (standalone) | 40 | 17 levels | `a[0]` → `cout` |
| Complete 8-bit ALU | 143 | 25 levels | `op[2]` → `z` |

The standalone adder mapped to **24 NAND + 16 XOR** cells. The complete ALU contains **no flip-flops**. The ALU cell count includes its adder instance.

These results come from **generic logic synthesis**, not a target FPGA or ASIC library. Cell counts are not equivalent to LUT counts, chip area, or transistor counts. `ltp` reports logical depth, **not physical propagation delay or maximum clock frequency**.

## Next steps

- Implement and verify an 8-bit carry-lookahead adder (CLA)
- Compare ripple-carry and CLA using the same synthesis flow
- Extend architecture experiments to wider datapaths

## Tools

VHDL · GHDL · GTKWave · Yosys · ABC · Graphviz (optional) · Git / GitHub
