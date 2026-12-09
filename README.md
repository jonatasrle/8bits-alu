# ⚡ 8-bit ALU in VHDL

<p align="center">
  <img src="assets/alu-overview.svg" width="100%" alt="8-bit ALU architecture study: RCA versus CLA, with an ADD example and status flags." />
</p>

<p align="center">
  <kbd>VHDL-2008</kbd> &nbsp; <kbd>Combinational RTL</kbd> &nbsp; <kbd>GHDL</kbd> &nbsp; <kbd>Yosys + ABC</kbd>
</p>

## 🎯 The question behind the project

**Does a more elaborate carry network actually improve a small ALU after synthesis?**

I built the same 8-bit ALU around two interchangeable adders: **Ripple-Carry (RCA)** and **Carry-Lookahead (CLA)**. Both share the same interface, operations and flags, so the comparison starts with the arithmetic architecture.

The result was interesting: in the recorded generic synthesis flow, the segmented CLA used **one additional cell** and reached the **same longest topological path** as the RCA. That made the RCA the default for this implementation.

This project is part of my work in **digital design and computer architecture**: building a datapath, verifying its behavior and examining what the synthesis tools produce.

## 🧩 What is inside

| Feature | Implementation |
| :--- | :--- |
| **Datapath** | Two 8-bit inputs and one 8-bit result |
| **Operations** | ADD, SUB, AND, OR and XOR |
| **Arithmetic** | One shared addition/subtraction path |
| **Adder selection** | RCA or segmented CLA through the `USE_CLA` generic |
| **Status flags** | Zero, Carry, Sign and signed Overflow: `Z C S V` |
| **Verification** | Directed tests and exhaustive binary input coverage |
| **Storage** | None: no clock, registers or latches |

The RTL uses the built-in `bit` and `bit_vector` types, without IEEE arithmetic packages. These are **two-state types**: verification covers binary inputs, without modeling unknown or high-impedance states.

## ⚙️ Architecture

`USE_CLA` selects the adder **at elaboration time**:

| Generic | Instantiated hardware |
| :--- | :--- |
| `USE_CLA = false` — default | 8-bit Ripple-Carry Adder |
| `USE_CLA = true` | 8-bit segmented Carry-Lookahead Adder |

Only the selected adder is instantiated by the conditional `generate` statements.

```mermaid
flowchart TD
    X["x1 and x2 · 8 bits each"] --> A["Shared ADD / SUB path"]
    X --> L["Bitwise AND / OR / XOR"]
    OP["op · 3 bits"] --> A
    A --> M["Result selection"]
    L --> M
    OP --> M
    M --> R["result · 8 bits"]
    M --> F["Flags · Z C S V"]
    A --> F
    X --> F
    OP --> F
```

### Operations

| Opcode | Operation | Result |
| :--- | :--- | :--- |
| `000` | ADD | `x1 + x2` |
| `001` | SUB | `x1 - x2` |
| `010` | AND | `x1 AND x2` |
| `011` | OR | `x1 OR x2` |
| `100` | XOR | `x1 XOR x2` |
| `101`–`111` | Reserved | Zero |

Arithmetic wraps **modulo 256**. The same 8-bit pattern can represent an unsigned number from `0` to `255`, or a two's-complement signed number from `-128` to `127`.

### Four flags, two interpretations of arithmetic

| Flag | Meaning | Rule |
| :--- | :--- | :--- |
| `Z` | Zero | Set when the selected result is zero |
| `C` | Carry | ADD: carry-out; SUB: set when there is **no unsigned borrow** |
| `S` | Sign | Most significant bit of the selected result |
| `V` | Signed overflow | Set when an ADD/SUB result exceeds the signed 8-bit range |

`Z` and `S` follow the selected result for every opcode. Logical and reserved operations clear `C` and `V`. Reserved operations produce `Z = 1`.

For example, **`0x7F + 0x01 = 0x80`** sets `S = 1` and `V = 1`, while `C = 0`: the unsigned sum fits in eight bits, but signed `127 + 1` exceeds the signed range.

<details>
<summary><b>🔎 A closer look at carry propagation and shared subtraction</b></summary>

### Ripple-Carry versus segmented Carry-Lookahead

Both adders expose the same ports: `a`, `b`, `cin`, `sum` and `cout`.

For each bit:

- `P(i) = A(i) XOR B(i)`
- `G(i) = A(i) AND B(i)`
- `Sum(i) = P(i) XOR C(i)`

The RCA propagates carry using:

`C(i+1) = G(i) OR (P(i) AND C(i))`

The CLA expands the carry equations inside **two four-bit groups**, covering bits 0–3 and 4–7. The upper group still receives `C(4)` from the lower group. This is a **segmented CLA** with a dependency between groups.

### One arithmetic path for ADD and SUB

For SUB, the second operand is inverted and the carry-in is set:

```text
sub_mode = 1 for SUB, otherwise 0
B_modified(i) = x2(i) XOR sub_mode
arithmetic_result = x1 + B_modified + sub_mode
```

That implements two's-complement subtraction with the same adder used for addition.

</details>

## ✅ Verification

Verification starts with the standalone adders, then checks their integration into the complete ALU.

| Testbench | Configuration | Exhaustive cases | Directed cases |
| :--- | :--- | ---: | ---: |
| `tb_adder_compare` | RCA and CLA together | 131,072 | — |
| `tb_alu` | RCA | 524,288 | 41 |
| `tb_alu` | CLA | 524,288 | 41 |

**1,179,730 total test cases** across the three runs, including the directed cases.

- **Adders:** all `256 × 256 × 2` combinations of operands and carry-in.
- **Each ALU configuration:** all `256 × 256 × 8` combinations of operands and opcode, checking the result and all four flags.
- **Directed tests:** zero results, carries, borrows, signed overflow in both directions, logical operations and reserved opcodes.

Arithmetic expectations come from an **independent integer reference model**, rather than copying the RTL carry equations. The exhaustive ALU mode also runs the 41 directed cases, giving **524,329 cases per configuration**.

The existing testbenches were rerun successfully with **GHDL 6.1.0** during the December 2026 review. The `1 ns` waits in exhaustive mode let the combinational simulation settle; they are stimulus intervals, not measured propagation delays.

## 🧪 Run the simulations

Requirements: [GHDL](https://github.com/ghdl/ghdl) with VHDL-2008 support. [GTKWave](https://gtkwave.sourceforge.net/) is optional for waveform inspection. Run from the repository root with the tools on your PATH.

Analyze and elaborate:

```bash
ghdl -a --std=08 adder.vhd adder_cla.vhd alu.vhd tb_adder_compare.vhd tb_alu.vhd
ghdl -e --std=08 tb_adder_compare
ghdl -e --std=08 tb_alu
```

Run the three exhaustive checks:

```bash
ghdl -r --std=08 tb_adder_compare --assert-level=error
ghdl -r --std=08 tb_alu -gRUN_EXHAUSTIVE=true -gUSE_CLA=false --assert-level=error
ghdl -r --std=08 tb_alu -gRUN_EXHAUSTIVE=true -gUSE_CLA=true --assert-level=error
```

For the directed tests and a smaller waveform:

```bash
ghdl -r --std=08 tb_alu -gUSE_CLA=false --assert-level=error --vcd=alu_debug.vcd
gtkwave alu_debug.vcd test.gtkw
```

The waveform setup uses relative paths. Avoid generating waveforms during exhaustive simulation because of the resulting file size.

## 📊 RCA versus CLA: the recorded synthesis results

The two ALU configurations were elaborated with GHDL and synthesized separately using **Yosys 0.71+211 (`bc7e35f27`)** and its default ABC mapping flow. Standalone adders were also synthesized as separate top modules from the generated Verilog.

| Metric | Ripple-Carry | Carry-Lookahead |
| :--- | ---: | ---: |
| Standalone adder · generic logic cells | **40** | **41** |
| Standalone adder · longest topological path | 17 | 17 |
| ALU logic excluding the adder · cells | 103 | 103 |
| Complete ALU · generic logic cells | **143** | **144** |
| Complete ALU · longest topological path | 25 | 25 |
| Flip-flops / latches | 0 / 0 | 0 / 0 |

Both standalone adders reported a longest path from `a[0]` to `cout`. Both complete ALUs reported a longest path from `op[2]` to `z`. Yosys reported zero structural problems in all four recorded runs.

### What the comparison shows

For this **8-bit implementation and generic mapping flow**, the segmented CLA did not reduce the longest topological path. Its extra cell represents **+2.50%** for the standalone adder and **+0.70%** for the complete ALU.

Those results support keeping the **RCA as the default** here. The CLA remains available for comparison and future experiments.

Boolean optimization, gate mapping and the carry dependency between the CLA groups may influence the final structure. The experiment did not isolate the exact cause of the identical depth, and the result does not establish a universal ranking of adder architectures.

**Measurement scope:** generic cell counts and logical depth. Physical silicon area, FPGA LUT utilization, propagation delay in nanoseconds, power and maximum operating frequency were not measured.

<details>
<summary><b>📋 Cell distribution and pre-/post-ABC counts</b></summary>

| Cell type | RCA | CLA |
| :--- | ---: | ---: |
| NAND | 24 | 22 |
| XOR | 16 | 14 |
| AND | 0 | 3 |
| OR | 0 | 1 |
| XNOR | 0 | 1 |
| **Total** | **40** | **41** |

Before ABC mapping, 40 gates were extracted for the RCA and 76 for the CLA. After mapping, the counts were 40 and 41 cells.

For the CLA, that is a **46.05% reduction in count across those two representations**. It is not a physical area reduction.

</details>

<details>
<summary><b>🛠️ Reproduce the synthesis flow</b></summary>

Requirements: GHDL, [Yosys](https://yosyshq.net/yosys/) and its ABC integration.

Create `build` first: `mkdir -p build` in a POSIX shell, or `mkdir build` in Windows CMD.

Generate the Verilog netlists:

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

The names `adder_Brtl` and `adder_cla_Brtl` refer to the modules generated by GHDL in the recorded experiment. Tool versions may produce different names or mapping results. The netlist-generation commands were also checked with GHDL 6.1.0.

Synthesis and `ltp` run in the same Yosys session. For a hierarchical complete ALU, `flatten` is applied before `ltp`.

</details>

## 🗂️ Repository guide

| File | Purpose |
| :--- | :--- |
| [`adder.vhd`](adder.vhd) | Ripple-Carry Adder |
| [`adder_cla.vhd`](adder_cla.vhd) | Two-group Carry-Lookahead Adder |
| [`alu.vhd`](alu.vhd) | Configurable ALU and status flags |
| [`tb_adder_compare.vhd`](tb_adder_compare.vhd) | Exhaustive standalone adder verification |
| [`tb_alu.vhd`](tb_alu.vhd) | Directed and exhaustive ALU verification |
| [`test.gtkw`](test.gtkw) | Portable GTKWave signal setup |
| [`assets/alu-overview.svg`](assets/alu-overview.svg) | Project overview |

Generated netlists, waveforms and synthesis logs stay in local working files and are excluded by `.gitignore`.

## 🔭 Next experiments

- Parameterizable operand width.
- Other carry architectures and comparisons at larger widths.
- A SystemVerilog implementation.
- FPGA- or ASIC-specific synthesis and physical timing analysis.

These are future extensions to the completed 8-bit study.

---

<p align="center">
  <b>Designed and investigated by <a href="https://github.com/jonatasrle">Jônatas Eduardo</a></b><br />
  <sub>RTL design · Functional verification · Architecture trade-offs</sub>
</p>
