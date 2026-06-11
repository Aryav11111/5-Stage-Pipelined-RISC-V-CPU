# 5-Stage Pipelined RISC-V CPU

SystemVerilog implementation of a 5-stage RV32I processor targeting Vivado
and Verilator simulation. The core separates instruction fetch, decode,
execute, memory, and writeback stages, with forwarding, load-use interlocks,
and control-flow flushing for branch and jump redirects.

## Highlights

- RV32I integer datapath for arithmetic, logic, shifts, comparisons, loads,
  stores, branches, `jal`, `jalr`, `lui`, and `auipc`
- Classic IF/ID/EX/MEM/WB pipeline registers with valid-bit bubbles
- EX/MEM and MEM/WB forwarding for ALU operands, branch operands, and store data
- Load-use hazard detection with PC and IF/ID stalls
- Branch, `jal`, and `jalr` redirect handling with wrong-path instruction flushes
- Byte, halfword, and word load/store data alignment with sign/zero extension
- Directed simulation programs for arithmetic, memory, branch/jump, and hazard-heavy sequences
- Vivado batch project script for FPGA-oriented development

## Repository Layout

```text
rtl/                 Synthesizable SystemVerilog CPU modules
tb/                  Self-checking SystemVerilog testbench
tests/asm/           Directed assembly programs
tests/hex/           Generated instruction-memory hex files
tools/assemble.py    Small RV32I assembler for the directed tests
scripts/run_tests.py Verilator build and test runner
vivado/              Vivado project creation script
```

## Run Directed Tests

The tests do not require a RISC-V GCC toolchain. A small local assembler turns
the directed assembly files into `$readmemh`-compatible instruction images.

```sh
python tools/assemble.py tests/asm/arithmetic.S -o tests/hex/arithmetic.hex
python scripts/run_tests.py
```

On this Codex desktop workspace, Python may live in the bundled runtime instead
of the global `PATH`; use the Python executable reported by the workspace
dependency helper if `python` is unavailable.

`scripts/run_tests.py` expects `verilator` to be available on `PATH`. Each test
stores `1` to the memory-mapped `tohost` address `0x10000000` on success; any
other value is treated as failure by the testbench.

## Build A Vivado Project

```sh
vivado -mode batch -source vivado/create_project.tcl
```

The script creates `vivado/rv32i_pipeline` and adds all RTL sources with
`riscv_core` as the synthesis top.

## Core Interface

`riscv_core` exposes simple separate instruction and data memory interfaces:

- `imem_addr` and `imem_rdata` for instruction fetch
- `dmem_addr`, `dmem_wdata`, `dmem_wstrb`, `dmem_we`, and `dmem_rdata` for data memory
- writeback debug signals for waveform inspection

The included testbench models combinational instruction and data reads with
registered byte-lane writes. FPGA integrations can wrap the interface with
block RAM or a bus adapter as needed.
