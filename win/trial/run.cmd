@echo off
rem Development only: run.cmd ARGUMENTS... runs the trial in the clips' folder, waits for it and shows what it said.
setlocal
cd /d C:\Users\Stephen\projects\blood-remote\out\windecode || exit /b 1
set "REPORT=%CD%\said-%RANDOM%%RANDOM%.txt"
start "" /b /wait ..\trial-windecode.exe %* "report=%REPORT%"
set "code=%ERRORLEVEL%"
if exist "%REPORT%" ( type "%REPORT%" & del "%REPORT%" )
exit /b %code%
