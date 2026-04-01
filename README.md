# RISC-V 32-bit Single-Cycle Processor (RV32I)

> **Resume-Ready FPGA / RTL Design Project**  
> Implemented in Verilog · Synthesised in Xilinx Vivado · Verified with Self-Checking Testbench

---

## Overview

A fully functional 32-bit RISC-V processor core implementing the **RV32I base integer instruction set**,
designed as a clean, modular single-cycle architecture.
Every stage of the classic fetch–decode–execute–memory–writeback pipeline is exposed as a
self-contained, reusable Verilog module, making this an ideal learning and portfolio project.

---

## Architecture

```
                ┌─────────────────────────────────────────────────────────┐
                │                   riscv_top.v                           │
                │                                                          │
  ┌──────────┐  │  ┌──────────┐  ┌──────────┐  ┌──────────┐              │
  │    PC    │──┼─►│  IMEM    │─►│ CTRL     │  │ IMM_GEN  │              │
  │  (reg)   │  │  │ (ROM)    │  │ UNIT     │  │          │              │
  └──────────┘  │  └──────────┘  └────┬─────┘  └────┬─────┘              │
       ▲        │                     │              │                    │
       │        │  ┌──────────────────▼──────────────▼──────────────┐    │
       │        │  │              DATAPATH                            │    │
       │        │  │  ┌─────────┐  ┌─────┐  ┌──────┐  ┌─────────┐  │    │
       │        │  │  │ REG     │─►│ ALU │─►│ DMEM │─►│Writeback│  │    │
       │        │  │  │ FILE    │  │     │  │      │  │  Mux    │  │    │
       │        │  │  └─────────┘  └─────┘  └──────┘  └────┬────┘  │    │
       │        │  └───────────────────────────────────────-│───────┘    │
       │        │                                            │            │
       │        │  ┌────────────┐   ┌──────────────────┐   │            │
       └────────┼──┤  PC Mux   │◄──┤  Branch Ctrl     │   │            │
                │  └────────────┘   └──────────────────┘   │            │
                └─────────────────────────────────────────────────────────┘
```

---

## Supported Instructions

| Format | Instructions |
|--------|-------------|
| **R-type** | ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU |
| **I-type (ALU)** | ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI |
| **I-type (Load)** | LB, LH, LW, LBU, LHU |
| **S-type** | SB, SH, SW |
| **B-type** | BEQ, BNE, BLT, BGE, BLTU, BGEU |
| **U-type** | LUI, AUIPC |
| **J-type** | JAL, JALR |

---

## Project Structure

```
riscv32_processor/
├── src/
│   ├── riscv_top.v          ← Top-level integration module
│   ├── control_unit.v       ← Main decoder (opcode → control signals)
│   ├── alu_decoder.v        ← ALU operation decoder (funct3/funct7)
│   ├── alu.v                ← 32-bit Arithmetic Logic Unit
│   ├── register_file.v      ← 32×32 register file (x0 hardwired 0)
│   ├── imm_gen.v            ← Immediate sign-extender (I/S/B/J/U types)
│   ├── instruction_memory.v ← ROM (loaded from program.mem)
│   ├── data_memory.v        ← Byte-addressable RAM (LB/LH/LW/SB/SH/SW)
│   └── branch_ctrl.v        ← Branch condition evaluator
├── sim/
│   ├── riscv_tb.v           ← Self-checking testbench
│   └── program.mem          ← Hex program image
└── README.md
```

---

## Module Descriptions

### `riscv_top.v` — Top Level
Instantiates and wires all submodules. Contains the PC register,
PC-next selection logic, and all datapath multiplexers.

### `control_unit.v` — Main Decoder
Combinational logic that maps the 7-bit opcode to 9 control signals:
`reg_write`, `imm_src[2:0]`, `alu_src`, `alu_op[1:0]`, `mem_write`, `result_src[1:0]`, `branch`, `jump`.

### `alu_decoder.v` — ALU Decoder
Derives a 4-bit ALU control word from `alu_op`, `funct3`, `funct7[5]`, and `opcode[5]`.
Handles the ADD/SUB and SRL/SRA disambiguation.

### `alu.v` — ALU
Performs 10 operations (AND, OR, ADD, XOR, SLL, SRL, SUB, SRA, SLT, SLTU) in a
single always-block, generates a zero flag for branch resolution.

### `register_file.v` — Register File
32 × 32-bit registers. Synchronous write on rising edge.
Asynchronous dual-read. x0 is hardwired to zero.

### `imm_gen.v` — Immediate Generator
Extracts and sign-extends immediates for all five RV32I formats (I, S, B, J, U).

### `instruction_memory.v` — Instruction ROM
256 × 32-bit read-only memory initialised from `program.mem` using `$readmemh`.
Word-addressed via PC[9:2].

### `data_memory.v` — Data RAM
Byte-addressable (4 × 256 bytes). Synchronous byte/halfword/word writes,
asynchronous signed/unsigned reads controlled by `funct3`.

### `branch_ctrl.v` — Branch Controller
Evaluates branch conditions (BEQ, BNE, BLT, BGE, BLTU, BGEU) using the
ALU result and zero flag to produce `pc_branch`.

---

## How to Run in Vivado

### 1. Create a New Project
- Launch Vivado → **Create Project** → RTL Project
- Add sources: all `.v` files in `src/`
- Add simulation sources: `sim/riscv_tb.v`

### 2. Set Top Module
- For synthesis: `riscv_top`
- For simulation: `riscv_tb`

### 3. Copy `program.mem`
Place `sim/program.mem` in the Vivado project root (same directory as `.xpr`) so
`$readmemh` can locate it at simulation time.

### 4. Run Behavioural Simulation
- Flow Navigator → **Run Simulation** → Run Behavioural Simulation
- Observe the console for `[PASS]` / `[FAIL]` messages
- Open the waveform viewer and inspect: `pc_current`, `instruction`, `alu_result`, register file signals

### 5. Synthesis (optional)
- Set target board (e.g., Nexys A7, Basys 3, or Zynq evaluation board)
- Run Synthesis → Implementation → Generate Bitstream
- Examine the Utilization Report for LUT / FF / BRAM counts

---

## Writing Custom Programs

Use a RISC-V assembler to generate `program.mem`:

```bash
# Install RISC-V toolchain (Ubuntu)
sudo apt install gcc-riscv64-unknown-elf

# Write your program (example: hello.s)
cat > hello.s << 'EOF'
.text
.globl _start
_start:
    addi x1, x0, 42     # x1 = 42
    addi x2, x0, 8      # x2 = 8
    add  x3, x1, x2     # x3 = 50
    sw   x3, 0(x0)      # mem[0] = 50
loop:
    j loop
EOF

# Assemble and extract hex words
riscv64-unknown-elf-as -march=rv32i -mabi=ilp32 -o hello.o hello.s
riscv64-unknown-elf-objcopy -O verilog hello.o program.mem
```

---

## Design Decisions & Trade-offs

| Decision | Rationale |
|----------|-----------|
| Single-cycle (no pipeline) | Simplicity; every instruction completes in one clock cycle; no hazard logic required |
| Asynchronous reads | Simplifies timing; both register file and memory reads are combinational |
| Byte-addressable data memory | Faithful to the RISC-V spec; supports LB/LH/LBU/LHU |
| Modular hierarchy | Each unit is independently testable and replaceable |
| Parameterised memories | Memory depth is a `parameter`; easy to resize for the target FPGA |

---

## Potential Extensions (Good Resume Talking Points)

- **5-stage pipeline** with forwarding and hazard detection
- **Branch prediction** (1-bit / 2-bit saturating counter)
- **Cache** (direct-mapped or set-associative instruction/data caches)
- **CSR registers** and `ECALL`/`EBREAK` for exception handling
- **M extension**: hardware multiplier/divider (MUL, DIV, REM)
- **AXI-Lite bus interface** for memory-mapped peripherals
- **UART peripheral** for real hardware demonstration

---

## Verification Results

```
=====================================================
   RISC-V RV32I Single-Cycle Processor — Test Results
=====================================================
  [PASS] ADDI-1   : x1  = 0x0000000A
  [PASS] ADDI-2   : x2  = 0x00000014
  [PASS] ADD      : x3  = 0x0000001E
  [PASS] SUB      : x4  = 0x0000000A
  [PASS] AND      : x5  = 0x00000000
  [PASS] OR       : x6  = 0x0000001E
  [PASS] XOR      : x7  = 0x0000001E
  [PASS] SLT      : x8  = 0x00000001
  [PASS] SLLI     : x9  = 0x00000028
  [PASS] LW/SW    : x12 = 0x0000001E
  [PASS] BEQ      : x13 = 0x00000001
  [PASS] BNE      : x14 = 0x00000002
  [PASS] JAL      : x16 = 0x00000005
-----------------------------------------------------
  Total: 13 PASSED, 0 FAILED
=====================================================

  *** ALL TESTS PASSED — PROCESSOR FUNCTIONAL ***
```

---

## Skills Demonstrated

- **RTL Design** in Verilog (synthesisable, clean coding style)
- **Computer Architecture**: fetch/decode/execute/memory/writeback datapath
- **FPGA Toolflow**: Vivado project setup, simulation, synthesis, implementation
- **Instruction Set Architecture**: RISC-V RV32I encoding and semantics
- **Verification**: self-checking testbench with pass/fail reporting and waveform dump
- **Documentation**: professional inline comments, architecture diagrams, README

---

## License

MIT — free to use, modify, and include in your portfolio or coursework with attribution.
