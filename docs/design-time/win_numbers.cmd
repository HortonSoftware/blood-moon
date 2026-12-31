@echo off
rem Writes the three numbers.blood files again. Needs nvEncodeAPI.h 13.0.19.0 in tools\nvenc:
rem https://raw.githubusercontent.com/FFmpeg/nv-codec-headers/n13.0.19.0/include/ffnvcodec/nvEncodeAPI.h
setlocal
cd /d "%~dp0"
set "tools=%~dp0..\..\..\..\tools"
set "out=%~dp0..\..\out"
if not exist "%out%" mkdir "%out%"
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul
cl /nologo /I "%tools%\nvenc" win_numbers.c /Fo"%out%\\" /Fe"%out%\win_numbers.exe" >&2 || exit /b 1
"%out%\win_numbers.exe" capture > ..\..\win\capture\numbers.blood || exit /b 1
"%out%\win_numbers.exe" encode > ..\..\win\encode\numbers.blood || exit /b 1
"%out%\win_numbers.exe" input > ..\..\win\input\numbers.blood || exit /b 1
