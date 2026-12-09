@echo off
setlocal
cd /d "%~dp0"

if not exist "sim\noc_router.vcd" (
    echo [ERROR] Waveform file sim\noc_router.vcd not found. Run .\run.ps1 first.
    pause
    exit /b 1
)

if exist "C:\tools\oss-cad-suite\environment.bat" (
    call "C:\tools\oss-cad-suite\environment.bat"
)
start "" gtkwave "sim\noc_router.vcd" "sim\view.gtkw"
