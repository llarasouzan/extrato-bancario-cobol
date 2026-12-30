@echo off
rem Prepara o GnuCOBOL. Se ele nao estiver no PATH, usa o do MSYS2 na
rem pasta padrao, que precisa ser avisado de onde fica a configuracao.
where cobc >nul 2>nul && exit /b 0
if not exist C:\msys64\ucrt64\bin\cobc.exe (
  echo GnuCOBOL nao encontrado. Veja o README.
  exit /b 1
)
set "PATH=C:\msys64\ucrt64\bin;%PATH%"
set "COB_CONFIG_DIR=C:\msys64\ucrt64\share\gnucobol\config"
set "COB_COPY_DIR=C:\msys64\ucrt64\share\gnucobol\copy"