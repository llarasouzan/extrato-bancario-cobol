@echo off
setlocal
cd /d "%~dp0"
call "%~dp0ambiente.cmd" || exit /b 1
if not exist bin mkdir bin
cobc -x -Wall -I copybooks -o bin\extrato.exe src\extrato.cbl src\valida.cbl