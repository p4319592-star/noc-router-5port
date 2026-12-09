# 5-Port Network-on-Chip (NoC) Router with Virtual Channels

A clean, open-source **Verilog-2001** RTL, verification, SkyWater 130nm synthesis, and **RTL-to-GDSII physical layout** project for a **5-port NoC router** (`North`, `South`, `East`, `West`, `Local`) with **2 Virtual Channels per input port**, **dimension-order XY routing**, and a comparison between **Basic Round-Robin** (`ARB_MODE=0`) and **Congestion-Aware Adaptive** (`ARB_MODE=1`) arbitration.

---

## Architecture Overview

- **Ports**: `0 = North`, `1 = South`, `2 = East`, `3 = West`, `4 = Local`
- **Virtual Channels**: `2` independent VCs per input port (`4`-flit synchronous `vc_fifo` per VC), eliminating Head-of-Line (HoL) blocking
- **16-bit Flit Format**: `[15:14] = dst_x`, `[13:12] = dst_y`, `[11:8] = src_id`, `[7:0] = payload`
- **Routing (`xy_route.v`)**: Dimension-order XY routing (`X` first, then `Y`, then `Local`)
- **Arbitration (`noc_arbiter.v`)**:
  - `ARB_MODE = 0`: Basic Round-Robin across `10` input VC requesters per output port
  - `ARB_MODE = 1`: Congestion-Aware Adaptive (scores requesters by FIFO occupancy + anti-starvation age boost)

---

## Project Structure

```text
NOC 4 port/
├── .github/workflows/
│   └── gdsii.yml               # GitHub Actions CI: OpenROAD Sky130 RTL-to-GDSII
├── rtl/
│   ├── vc_fifo.v               # Parameterized synchronous VC FIFO
│   ├── xy_route.v              # Dimension-order XY routing logic
│   ├── noc_arbiter.v           # Basic Round-Robin & Adaptive congestion-aware arbiter
│   └── noc_router.v            # Top-level 5-port router with 2 VCs/port & crossbar
├── tb/
│   └── tb_noc_router.v         # Self-checking testbench + 400-cycle skewed traffic benchmark
├── synth/
│   ├── synth_compare.ys        # Yosys Sky130 synthesis comparison script
│   ├── report_basic_sky130.txt
│   ├── report_adaptive_sky130.txt
│   ├── noc_router_basic_sky130.v
│   └── noc_router_adaptive_sky130.v
├── openroad/
│   ├── config.mk               # OpenROAD-flow-scripts (ORFS) sky130hd config
│   ├── constraint.sdc          # 100 MHz (10 ns) timing constraints
│   ├── 6_final.gds             # Final routed GDSII layout (SkyWater 130nm)
│   ├── sky130hd.lyp            # KLayout layer properties for sky130hd
│   ├── klayout_dark.rc         # Dark theme configuration for KLayout
│   └── orfs_out/reports/       # Post-route timing, DRC, power & layout renders
├── sim/
│   ├── perf_results.csv        # Benchmark metrics exported by testbench
│   └── view.gtkw               # GTKWave signal layout preset
├── scripts/
│   └── analyze_results.py      # Generates results_summary.md from sim, synth & layout
├── run.ps1                     # One-command lint, sim, Yosys synthesis & summary
├── open_waveforms.bat          # Launch GTKWave with preconfigured signals
├── open_klayout.bat            # Launch KLayout with dark theme & sky130hd layers
└── results_summary.md          # Generated verification, synthesis & layout report
```

---

## Quick Start (Windows PowerShell)

### 1. Run Lint, Simulation, Synthesis & Report

Requires [OSS CAD Suite](https://github.com/YosysHQ/oss-cad-suite-build) at `C:\tools\oss-cad-suite` and Python 3:

```powershell
.\run.ps1
```

This executes:
1. **Verilator** (`--lint-only -Wall`) across all RTL modules
2. **Icarus Verilog** (`iverilog -g2005 -Wall` + `vvp`) functional & 400-cycle congestion benchmark
3. **Yosys** SkyWater 130nm (`sky130_fd_sc_hd`) synthesis comparing `ARB_MODE=0` vs `ARB_MODE=1`
4. **`scripts/analyze_results.py`** to refresh [`results_summary.md`](results_summary.md)

### 2. Inspect Waveforms & GDSII Layout

```powershell
.\open_waveforms.bat   # Opens sim\noc_router.vcd in GTKWave
.\open_klayout.bat     # Opens openroad\6_final.gds in KLayout (sky130hd.lyp + dark theme)
```

---

## Physical Design (OpenROAD RTL-to-GDSII, Sky130HD)

The repository includes a complete **SkyWater 130nm (`sky130hd`)** physical design flow via **OpenROAD-flow-scripts** (automatically built on push via [`.github/workflows/gdsii.yml`](.github/workflows/gdsii.yml)):

- **Die Area**: `352.265 × 352.265 µm` (`124,090.63 µm²`) — from `6_final.def` (`352265 × 352265 DBU`)
- **DRC & Antenna Violations**: `0` DRC (`5_route_drc.rpt`), `0` Antenna (`drt_antennas.log`), `0` Hold violations
- **Timing**: `+1.40 ns` worst reg-to-reg setup slack (`Fmax = 98.88 MHz` at 100 MHz target with 20% external I/O delay)
- **Full Summary**: See [`results_summary.md`](results_summary.md)

| Full Routed Layout (`final_all.webp`) | Metal Routing (`final_routing.webp`) |
|---|---|
| ![Final Layout](openroad/orfs_out/reports/final_all.webp) | ![Final Routing](openroad/orfs_out/reports/final_routing.webp) |

### Rebuilding GDSII Locally (WSL2 / Docker)

```bash
cp -r rtl/* $ORFS/flow/designs/src/noc_router/
mkdir -p $ORFS/flow/designs/sky130hd/noc_router
cp openroad/config.mk openroad/constraint.sdc $ORFS/flow/designs/sky130hd/noc_router/
cd $ORFS/flow
make DESIGN_CONFIG=designs/sky130hd/noc_router/config.mk
```
