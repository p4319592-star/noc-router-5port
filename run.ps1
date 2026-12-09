# Run full open-source verification, waveform generation, and Yosys synthesis
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

# Add OSS CAD Suite to PATH for this session
$OssCad = "C:\tools\oss-cad-suite"
if (Test-Path "$OssCad\bin") {
    $env:PATH = "$OssCad\bin;$OssCad\lib;$env:PATH"
    $env:VERILATOR_ROOT = "$OssCad\share\verilator"
} else {
    Write-Error "OSS CAD Suite not found at $OssCad"
}

New-Item -ItemType Directory -Force -Path "$Root\sim" | Out-Null

Write-Host "`n[1/4] Verilator lint check..." -ForegroundColor Cyan
verilator_bin.exe --lint-only -Wall rtl\vc_fifo.v rtl\xy_route.v rtl\noc_arbiter.v rtl\noc_router.v
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "`n[2/4] Functional simulation & benchmark (Icarus Verilog)..." -ForegroundColor Cyan
iverilog -g2005 -Wall -o sim\noc_sim.vvp rtl\vc_fifo.v rtl\xy_route.v rtl\noc_arbiter.v rtl\noc_router.v tb\tb_noc_router.v
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
vvp sim\noc_sim.vvp
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "`n[3/4] Yosys SkyWater 130nm synthesis (Basic vs Adaptive)..." -ForegroundColor Cyan
yosys -s synth\synth_compare.ys
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "`n[4/4] Generating comparison summary..." -ForegroundColor Cyan
python scripts\analyze_results.py
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "`nDone! Interactive viewers:" -ForegroundColor Green
Write-Host "  Waveforms (GTKWave) : .\open_waveforms.bat"
if ((Test-Path "$Root\openroad\6_final.gds") -or (Test-Path "$Root\openroad\orfs_out\results\6_final.gds")) {
    Write-Host "  Layout (KLayout)    : .\open_klayout.bat"
}
