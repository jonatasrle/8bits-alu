# 8-bit Arithmetic Logic Unit (ALU) in VHDL

A combinational 8-bit ALU implemented in VHDL, featuring interchangeable Ripple-Carry (RCA) and Carry-Lookahead (CLA) adders, shared addition/subtraction hardware, bitwise operations, and processor-style status flags.

The project covers RTL design, hierarchical functional verification, logic synthesis, and a comparative evaluation of arithmetic architectures using GHDL, Yosys, and ABC.

## Features

- Two 8-bit operands and an 8-bit result
- Five operations selected by a 3-bit opcode
- Configurable adder architecture through a VHDL generic
- Shared addition/subtraction hardware using two's complement
- Zero, Carry, Sign, and signed Overflow flags (`Z`, `C`, `S`, `V`)
- Self-checking testbenches with exhaustive input coverage
- Comparative synthesis of standalone adders and complete ALU configurations

The RTL uses the built-in `bit` and `bit_vector` types without IEEE arithmetic packages. The design is fully combinational, with no clock or internal storage.

## Architecture

The ALU selects its arithmetic implementation at elaboration time using `USE_CLA`:

| Generic | Arithmetic architecture |
| --- | --- |
| `USE_CLA = false` (default) | 8-bit Ripple-Carry Adder |
| `USE_CLA = true` | 8-bit Carry-Lookahead Adder |

The conditional `generate` statements instantiate only the selected adder. No runtime multiplexer is required to switch between the two architectures.

```mermaid
flowchart TD
    X[8-bit operands] --> A[Arithmetic path]
    X --> L[AND / OR / XOR]
    OP[3-bit opcode] --> A
    A --> S[Result selection]
    L --> S
    OP --> S
    S --> R[8-bit result]
    S --> F[Status flags]
    A --> F
    X --> F
    OP --> F
```

### Arithmetic architectures

Both adders implement the same interface: two 8-bit operands, a one-bit carry-in, an 8-bit sum, and a one-bit carry-out.

For each bit, propagate and generate are defined as:

- `P(i) = A(i) XOR B(i)`
- `G(i) = A(i) AND B(i)`
- `Sum(i) = P(i) XOR C(i)`

The RCA uses the recurrence `C(i+1) = G(i) OR (P(i) AND C(i))`, propagating the carry between consecutive stages.

The CLA expands the carry equations within two four-bit groups (bits 0–3 and 4–7). The second group uses `C(4)` as its carry-in, so a dependency remains between groups. This is a segmented CLA, not a fully expanded eight-bit lookahead network.

### Addition and subtraction

Both arithmetic operations share the selected adder:

```text
sub_mode = 1 for SUB, otherwise 0
B_modified(i) = x2(i) XOR sub_mode
arithmetic_result = x1 + B_modified + sub_mode
```

Arithmetic results wrap modulo 256. The same bit pattern can be interpreted as unsigned (`0` to `255`) or signed two's complement (`-128` to `127`).

### Operations

| Opcode | Operation | Description |
| --- | --- | --- |
| `000` | ADD | `x1 + x2` |
| `001` | SUB | `x1 - x2` |
| `010` | AND | Bitwise AND |
| `011` | OR | Bitwise OR |
| `100` | XOR | Bitwise XOR |
| `101`–`111` | Reserved | Result set to zero |

### Status flags

| Flag | Meaning | Behavior |
| --- | --- | --- |
| `Z` | Zero | Set when the selected result is zero |
| `C` | Carry | ADD: carry-out; SUB: set when there is no unsigned borrow |
| `S` | Sign | Most significant bit of the result |
| `V` | Signed overflow | Set when an ADD/SUB result exceeds the signed 8-bit range |

`Z` and `S` reflect the selected result for every opcode. `C` and `V` are cleared for logical and reserved operations. Reserved opcodes produce `Z = 1`.

## Project structure

```text
8bits-alu/
├── adder.vhd              # Ripple-Carry Adder
├── adder_cla.vhd          # Segmented Carry-Lookahead Adder
├── alu.vhd                # Configurable ALU and status flags
├── tb_adder_compare.vhd   # Exhaustive standalone adder verification
├── tb_alu.vhd             # Directed and exhaustive ALU verification
├── .gitignore
└── README.md
```

Generated netlists, simulation waveforms, and synthesis logs are kept locally and excluded from version control by `.gitignore`.

## Functional verification

The two testbenches validate the arithmetic components independently and then verify their integration into the complete ALU. Both use integer arithmetic as an independent reference for arithmetic results rather than duplicating the RTL carry equations.

| Testbench | Configuration | Exhaustive input combinations | Directed tests |
| --- | --- | ---: | ---: |
| `tb_adder_compare` | RCA and CLA together | 131,072 | — |
| `tb_alu` | RCA | 524,288 | 41 |
| `tb_alu` | CLA | 524,288 | 41 |

The standalone adder test covers all `256 × 256 × 2` operand and carry-in combinations. Each ALU configuration covers all `256 × 256 × 8` operand and opcode combinations, checking the result and all four flags. The ALU's exhaustive mode also runs the 41 directed tests, giving 524,329 cases per configuration.

### Running the simulations

Requirements: [GHDL](https://github.com/ghdl/ghdl) with VHDL-2008 support and optionally [GTKWave](https://gtkwave.sourceforge.net/) for waveform inspection. Run the following from the repository root with the tools on your PATH.

```bash
ghdl -a --std=08 adder.vhd adder_cla.vhd alu.vhd tb_adder_compare.vhd tb_alu.vhd
ghdl -e --std=08 tb_adder_compare
ghdl -e --std=08 tb_alu
```

Exhaustive verification of both adders:

```bash
ghdl -r --std=08 tb_adder_compare --assert-level=error
```

Exhaustive verification of each ALU configuration:

```bash
ghdl -r --std=08 tb_alu -gRUN_EXHAUSTIVE=true -gUSE_CLA=false --assert-level=error
ghdl -r --std=08 tb_alu -gRUN_EXHAUSTIVE=true -gUSE_CLA=true --assert-level=error
```

For directed tests and waveform inspection:

```bash
ghdl -r --std=08 tb_alu -gUSE_CLA=false --assert-level=error --vcd=alu_debug.vcd
gtkwave alu_debug.vcd
```

Avoid waveform generation during exhaustive simulation because of the resulting file size.

## Logic synthesis and architectural comparison

The two ALU configurations were elaborated using GHDL and synthesized independently using Yosys 0.71+211 (`bc7e35f27`) and its default ABC mapping flow. Standalone adder synthesis was performed by selecting each adder as the top module of its corresponding generated Verilog netlist.

### Synthesis results

| Metric | Ripple-Carry | Carry-Lookahead |
| --- | ---: | ---: |
| Standalone adder — generic logic cells | 40 | 41 |
| Standalone adder — longest topological path | 17 | 17 |
| ALU logic excluding the adder — cells | 103 | 103 |
| Complete ALU — generic logic cells | 143 | 144 |
| Complete ALU — longest topological path | 25 | 25 |
| Flip-flops / latches | 0 / 0 | 0 / 0 |

Both standalone adders have a reported longest path from `a[0]` to `cout`. Both complete ALUs have a reported longest path from `op[2]` to `z`. Yosys reported zero structural problems in all four synthesis runs.

### Standalone adder cell distribution

| Cell type | RCA | CLA |
| --- | ---: | ---: |
| NAND | 24 | 22 |
| XOR | 16 | 14 |
| AND | 0 | 3 |
| OR | 0 | 1 |
| XNOR | 0 | 1 |
| **Total** | **40** | **41** |

Before ABC mapping, 40 logic gates were extracted for the RCA and 76 for the CLA. After mapping, the RCA contained 40 cells and the CLA 41 cells. The CLA's mapped cell count was therefore 46.05% lower than its pre-ABC gate count; this is a count comparison across different representations, not a physical area reduction.

### Discussion

Under the evaluated generic synthesis flow, the segmented CLA did not reduce the longest topological path. It required one additional cell relative to the RCA (+2.50% for the standalone adder and +0.70% for the complete ALU).

The RCA is therefore the preferred default for this particular 8-bit implementation based on the measured cell count and logical depth. The CLA remains available for architectural comparison.

The result does not establish that ripple-carry is universally superior. Boolean optimization, gate mapping, and the carry dependency between the two CLA groups may influence the final structure. The exact cause of the identical depth was not isolated in this experiment.

These measurements are **technology-independent synthesis metrics**. Cell counts are not physical silicon area or FPGA LUT utilization, and the longest topological path is not propagation delay in nanoseconds. Physical timing, power consumption, and maximum operating frequency were not evaluated.

### Reproducing the synthesis

Requirements: GHDL, [Yosys](https://yosyshq.net/yosys/) and its ABC integration. Create the `build` directory if it does not exist (`mkdir -p build` in a POSIX shell, or `mkdir build` in Windows CMD).

Generate the two Verilog netlists:

```bash
ghdl --synth --std=08 -gUSE_CLA=false --out=verilog -o=build/alu_rca_synth.v adder.vhd adder_cla.vhd alu.vhd -e alu
ghdl --synth --std=08 -gUSE_CLA=true --out=verilog -o=build/alu_cla_synth.v adder.vhd adder_cla.vhd alu.vhd -e alu
```

Synthesize the complete ALUs and measure logical depth:

```bash
yosys -l build/alu_rca_analysis.log -p "read_verilog build/alu_rca_synth.v; hierarchy -check -top alu; synth -top alu; stat; flatten; ltp -noff"
yosys -l build/alu_cla_analysis.log -p "read_verilog build/alu_cla_synth.v; hierarchy -check -top alu; synth -top alu; stat; flatten; ltp -noff"
```

Synthesize the standalone adders:

```bash
yosys -l build/adder_rca_analysis.log -p "read_verilog build/alu_rca_synth.v; hierarchy -check -top adder_Brtl; synth -top adder_Brtl; stat; ltp -noff"
yosys -l build/adder_cla_analysis.log -p "read_verilog build/alu_cla_synth.v; hierarchy -check -top adder_cla_Brtl; synth -top adder_cla_Brtl; stat; ltp -noff"
```

The module names `adder_Brtl` and `adder_cla_Brtl` correspond to the GHDL-generated netlists used in this experiment. Other tool versions may generate different names or mapping results. For depth measurements, synthesis and `ltp` are run in the same Yosys session without exporting and reimporting the mapped netlist.

## Future work

- Parameterizable operand width and scalable adder architectures
- Additional carry architectures and comparisons at larger operand widths
- SystemVerilog implementation
- Target-specific FPGA or ASIC synthesis and physical timing analysis

These extensions are outside the scope of the completed 8-bit architecture study.

## Tools

VHDL-2008 · GHDL · GTKWave · Yosys · ABC · Graphviz (optional) · Git · GitHub
