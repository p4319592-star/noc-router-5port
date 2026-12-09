@echo off
setlocal
cd /d "%~dp0"

set "KLAYOUT_EXE=C:\tools\klayout\klayout-0.30.13-win64\klayout_app.exe"
if not exist "%KLAYOUT_EXE%" (
    for %%I in (klayout_app.exe) do set "KLAYOUT_EXE=%%~$PATH:I"
)
if not defined KLAYOUT_EXE (
    echo [ERROR] KLayout not found. Install KLayout or update open_klayout.bat.
    pause
    exit /b 1
)
if not exist "%KLAYOUT_EXE%" (
    echo [ERROR] KLayout not found at "%KLAYOUT_EXE%".
    pause
    exit /b 1
)

set "GDS_FILE="
if exist "openroad\6_final.gds" set "GDS_FILE=openroad\6_final.gds"
if not defined GDS_FILE if exist "openroad\orfs_out\results\6_final.gds" set "GDS_FILE=openroad\orfs_out\results\6_final.gds"

set "KLAYOUT_ARGS="
if exist "openroad\klayout_dark.rc" set "KLAYOUT_ARGS=%KLAYOUT_ARGS% -t -c "openroad\klayout_dark.rc""
if exist "openroad\sky130hd.lyp" set "KLAYOUT_ARGS=%KLAYOUT_ARGS% -l "openroad\sky130hd.lyp""

if defined GDS_FILE (
    start "" "%KLAYOUT_EXE%"%KLAYOUT_ARGS% "%GDS_FILE%"
) else (
    echo [WARN] No GDSII layout found at openroad\6_final.gds. Opening empty KLayout...
    start "" "%KLAYOUT_EXE%"%KLAYOUT_ARGS%
)
