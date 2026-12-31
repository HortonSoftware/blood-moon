@echo off
rem Development only: run.cmd ARGUMENTS... runs the trial in the clips' folder, waits for it and shows what it said.
setlocal
set "EXE=%~dp0..\..\out\trial-windecode.exe"
cd /d "%~dp0..\..\..\..\out\windecode" || exit /b 1
set "REPORT=%CD%\said-%RANDOM%%RANDOM%.txt"
start "" /b /wait "%EXE%" %* "report=%REPORT%"
set "code=%ERRORLEVEL%"
if exist "%REPORT%" ( type "%REPORT%" & del "%REPORT%" )
exit /b %code%
