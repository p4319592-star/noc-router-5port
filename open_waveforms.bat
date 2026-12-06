@echo off
cd /d "%~dp0"
call "C:\tools\oss-cad-suite\environment.bat"
start "" gtkwave "sim\noc_router.vcd" "sim\view.gtkw"
