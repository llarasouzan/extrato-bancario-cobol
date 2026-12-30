@echo off
rem Uso: rodar [contas] [lancamentos] [pasta de saida]
setlocal
cd /d "%~dp0"
call "%~dp0ambiente.cmd" || exit /b 1
if not exist bin\extrato.exe call "%~dp0compilar.cmd" || exit /b 1
bin\extrato.exe %*