@echo off
rem Call this first in a cmd window on the AI PC. It changes that window only.
set "REMOTE_ROOT=C:\Users\Stephen\projects\blood-remote"
set "REMOTE_TOOLS=%REMOTE_ROOT%\tools"
set "PATH=%REMOTE_TOOLS%\blood-0.0.28\bin;%REMOTE_TOOLS%\shim;%PATH%"
set "BLOOD_CC=%REMOTE_TOOLS%\shim\clang.exe"
set "BLOOD_TOOLCHAIN=local"
set "BLOOD_CACHE_DIR=%REMOTE_ROOT%\cache\store"
set "BLOOD_PKG_CACHE=%REMOTE_ROOT%\cache\pkgs"
set "ZIG_GLOBAL_CACHE_DIR=%REMOTE_ROOT%\cache\zig"
set "ZIG_LOCAL_CACHE_DIR=%REMOTE_ROOT%\cache\zig"
set "NO_COLOR=1"
rem Other work runs on this PC: use a few threads only.
if not defined BLOOD_JOBS set "BLOOD_JOBS=4"
set "studio=C:\Program Files (x86)\Microsoft Visual Studio\2022\BuildTools"
for /f "usebackq" %%v in ("%studio%\VC\Auxiliary\Build\Microsoft.VCToolsVersion.default.txt") do set "VCToolsInstallDir=%studio%\VC\Tools\MSVC\%%v\"
