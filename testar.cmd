@echo off
setlocal
cd /d "%~dp0"
call "%~dp0ambiente.cmd" || exit /b 1
call "%~dp0compilar.cmd" || exit /b 1
python -m unittest discover -s testes -v