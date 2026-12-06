@echo off
cd /d "%~dp0"
if exist "openroad\6_final.gds" (
    start "" "C:\tools\klayout\klayout-0.30.13-win64\klayout_app.exe" "openroad\6_final.gds"
) else (
    start "" "C:\tools\klayout\klayout-0.30.13-win64\klayout_app.exe"
)
