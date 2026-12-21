# A 64-bit RISC-V CPU

This is a five-stage RISC-V processor written in SystemVerilog for the 2025 Computer Architecture course (Arch 2025).

The core fetches instructions, decodes them, executes them, accesses memory, and writes results back to registers. Several instructions can be in the pipeline at once. Much of the design deals with what happens when one instruction needs a result that another is still working on.

## Where to start reading

Start with [core.sv](a%20risc-v%20cpu/vsrc/src/core.sv) to see how the stages fit together. From there, follow whichever part of the design interests you.

- [Pipeline stages](a%20risc-v%20cpu/vsrc/src/pipeline/) and [pipeline registers](a%20risc-v%20cpu/vsrc/src/piperegs/) show how instructions and control signals move through the core.
- [forwardControl.sv](a%20risc-v%20cpu/vsrc/src/forwardControl.sv) detects dependencies like the ones above and selects where each operand comes from.
- [CSRregfile.sv](a%20risc-v%20cpu/vsrc/src/CSR/CSRregfile.sv) and [InterruptEvaluation.sv](a%20risc-v%20cpu/vsrc/src/InterruptEvaluation.sv) handle control and status registers and interrupt checks.
- [SimTop.sv](a%20risc-v%20cpu/vsrc/SimTop.sv) shows how the core connects to the memory management unit and how instruction and data requests share the memory bus.

## Simulation

The Verilator simulation wrapper in `SimTop.sv` expects a memory module called `RAMHelper2`. This repository includes the CPU source but leaves out that module and the simulation harness. To run a program, you'll need the course simulation environment or compatible replacements. The reset address is `0x80000000`, defined in [common.sv](a%20risc-v%20cpu/vsrc/include/common.sv).
