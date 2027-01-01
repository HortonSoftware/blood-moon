@echo off
rem Call this first in a cmd window on the AI PC. It changes that window only.
rem This checkout is ROOT\src\BRANCH, so the folder with the tools and caches is found from here.
for %%r in ("%~dp0..\..\..") do set "BLOODMOON_ROOT=%%~fr"
set "BLOODMOON_TOOLS=%BLOODMOON_ROOT%\tools"
set "PATH=%BLOODMOON_TOOLS%\blood-0.0.30\bin;%BLOODMOON_TOOLS%\shim;%PATH%"
set "BLOOD_CC=%BLOODMOON_TOOLS%\shim\clang.exe"
set "BLOOD_TOOLCHAIN=local"
set "BLOOD_CACHE_DIR=%BLOODMOON_ROOT%\cache\store"
set "BLOOD_PKG_CACHE=%BLOODMOON_ROOT%\cache\pkgs"
set "ZIG_GLOBAL_CACHE_DIR=%BLOODMOON_ROOT%\cache\zig"
set "ZIG_LOCAL_CACHE_DIR=%BLOODMOON_ROOT%\cache\zig"
set "NO_COLOR=1"
rem Other work runs on this PC: use a few threads only.
if not defined BLOOD_JOBS set "BLOOD_JOBS=4"
set "studio=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools"
for /f "usebackq" %%v in ("%studio%\VC\Auxiliary\Build\Microsoft.VCToolsVersion.default.txt") do set "VCToolsInstallDir=%studio%\VC\Tools\MSVC\%%v\"
