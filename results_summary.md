# 5-Port NoC Router (2 VCs) — Simulation, Synthesis & Layout Summary

## 1. Functional Verification
- All 5 ports (`North`, `South`, `East`, `West`, `Local`) verified with XY routing.
- Both Virtual Channels (`VC0`, `VC1`) verified for independent flow control and zero Head-of-Line blocking.
- Lossless packet delivery verified under skewed hot-spot congestion.

## 2. Performance Comparison (Simulation)
| Metric | Basic Round-Robin | Adaptive Congestion-Aware | Delta |
|---|---:|---:|---:|
| Packets Delivered | 527 | 527 | +0 |
| Average Latency (cycles) | 58.42 | 55.40 | +5.16% improvement |
| Max Latency (cycles) | 145 | 135 | -10 cycles |
| Throughput (flits/cycle) | 1.317 | 1.317 | +0.00% |
| Input Stall Cycles | 462 | 434 | -28 |

## 3. SkyWater 130nm (`sky130_fd_sc_hd`) Synthesis Resource Comparison
| Resource Metric | Basic Round-Robin | Adaptive Congestion-Aware | Overhead |
|---|---:|---:|---:|
| Standard Cells | 4175 | 10090 | +5915 (+141.68%) |
| Flip-Flops (`dfrtp_1`) | 770 | 770 | +0 |
| Wires | 3332 | 9242 | +5910 |
| Chip Area (um^2) | 44048.50 | 78300.10 | +34251.60 (+77.76%) |

## 4. Physical Design — OpenROAD Sky130 (`sky130hd`, `noc_router`)
| Physical Design Metric | Result |
|---|---:|
| Die Dimensions | 352.265 x 352.265 um (124,090.63 um^2) |
| Pre-CTS Synthesized Cells | 5859 (730 FFs, 55207.95 um^2) |
| Achieved Clock (`Fmax`) | 98.88 MHz (min period 10.11 ns) |
| Reg-to-Reg Worst Setup Slack | +1.40 ns (MET) |
| Global WNS / TNS (I/O-constrained) | -0.11 ns / -0.23 ns (3 I/O setup paths) |
| Hold Violations | 0 |
| Detailed Route DRC Violations | 0 |
| Antenna Violations | 0 |
| Total Power (100 MHz) | 12.60 mW |
| Final GDSII (`openroad/6_final.gds`) | 8.35 MB |
