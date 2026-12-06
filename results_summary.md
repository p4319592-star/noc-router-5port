# 5-Port NoC Router (2 VCs) — Simulation & Synthesis Summary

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
