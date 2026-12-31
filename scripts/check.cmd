@echo off
rem Check, lint and test this checkout on Windows.
setlocal
call "%~dp0env.cmd"
cd /d "%~dp0.."
blood check --all-errors || exit /b 1
blood lint || exit /b 1
blood test || exit /b 1
