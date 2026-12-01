# AXI4-Lite Slave Design and Verification

A 32-bit AXI4-Lite slave implemented in SystemVerilog
with independent read/write FSMs and a self-checking
testbench.

## Features

- Five AXI4-Lite channels
- Independent read and write FSMs
- Three read/write registers and one read-only register
- Byte-level write control (WSTRB)
- Backpressure and error response handling
- Randomized functional verification

## Register Map

| Address | Register | Access |
|---------|----------|--------|
| 0x00 | REG0 | RW |
| 0x04 | REG1 | RW |
| 0x08 | REG2 | RW |
| 0x0C | REG3 | RO |

## Simulation Results

| Metric | Result |
|--------|--------|
| Tests Passed | 11/11 |
| Checks Passed | 1218/1218 |
| Random Accesses | 500 |
| Errors | 0 |

## Tools

SystemVerilog, Icarus Verilog, GTKWave,
EDA Playground, Ubuntu and VS Code.

## Run Simulation

```bash
cd sim
make
make wave
```

## Project Structure

- `rtl/` - RTL design
- `tb/` - Verification testbench
- `sim/` - Makefile and simulation logs
- `docs/` - Design documentation
