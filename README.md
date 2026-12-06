# 5-Port Network-on-Chip (NoC) Router with Virtual Channels

A clean, open-source Verilog HDL implementation and verification suite for a **5-port NoC router** (`North`, `South`, `East`, `West`, `Local`) with **2 Virtual Channels per input port**, **XY routing**, and a comparison between **Basic Round-Robin** and **Congestion-Aware Adaptive** arbitration.

## Project Structure

```text
NOC 4 port/
├── rtl/
│   ├── vc_fifo.v       # Parameterized synchronous FIFO per virtual channel
│   ├── xy_route.v      # Dimension-order XY routing logic
│   ├── noc_arbiter.v   # Basic Round-Robin (ARB_MODE=0) & Adaptive (ARB_MODE=1)
│   └── noc_router.v    # Top-level 5-port router with 2 VCs/port & crossbar
├── tb/
│   └── tb_noc_router.v # Self-checking testbench + latency/throughput benchmark
├── synth/
│   ├── synth_compare.ys                # Yosys Sky130 synthesis comparison script
│   └── sky130_fd_sc_hd__tt_025C_1v80.lib
├── openroad/           # Optional physical design (RTL-to-GDSII) configs for OpenROAD
│   ├── config.mk
│   └── constraint.sdc
├── scripts/
│   └── analyze_results.py
└── run.ps1             # One-command lint, simulate, synthesize, and report
```

## Tool Workflow

1. **VS Code** — Edit RTL & testbenches (`rtl/`, `tb/`).
2. **Verilator / Icarus Verilog** — Lint, compile, and simulate the router (`tb/tb_noc_router.v`).
3. **GTKWave** — Inspect packet transfers, VC bypass, and arbitration waveforms (`sim/noc_router.vcd`).
4. **Yosys** — Synthesize Basic vs Adaptive routers to **SkyWater 130nm** (`sky130_fd_sc_hd`) standard cells and compare area/cell counts.
5. **OpenROAD + KLayout (Optional Physical Design)** — Place, route, and inspect final GDSII layout (requires Linux/WSL2 or Docker for OpenROAD; native KLayout on Windows).

## Quick Start (Windows PowerShell)

```powershell
.\run.ps1
```

To inspect waveforms interactively:

```powershell
.\open_waveforms.bat
```

## Optional Physical Design (OpenROAD -> GDSII -> KLayout)

OpenROAD runs on Linux (WSL2 Ubuntu or Docker on Windows 11). Once OpenROAD-flow-scripts (`ORFS`) is installed in WSL2/Docker:

```bash
cp -r rtl/* $ORFS/flow/designs/src/noc_router/
mkdir -p $ORFS/flow/designs/sky130hd/noc_router
cp openroad/* $ORFS/flow/designs/sky130hd/noc_router/
cd $ORFS/flow
make DESIGN_CONFIG=designs/sky130hd/noc_router/config.mk
```

Then open the generated `results/sky130hd/noc_router/base/6_final.gds` in **KLayout** (or view in the OpenROAD GUI).
