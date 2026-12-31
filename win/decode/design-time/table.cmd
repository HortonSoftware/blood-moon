@echo off
rem Prints the Blood table from the Windows SDK's headers. Development only: nothing from here is in the product.
setlocal
set "out=C:\Users\Stephen\projects\blood-remote\out\windecode-table"
if not exist "%out%" mkdir "%out%"
call "C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools\VC\Auxiliary\Build\vcvars64.bat" >nul || exit /b 1
cl /nologo /W3 /Fo"%out%\table.obj" /Fe"%out%\table.exe" "%~dp0table.c" 1>&2 || exit /b 1
"%out%\table.exe" > "%out%\table.blood" || exit /b 1
