@echo off
rem Builds what the virtual machine needs into out\vm: the real setup, one whose host can't work, and the stand-ins. Nothing is installed here.
setlocal
call "%~dp0..\..\scripts\env.cmd"
cd /d "%~dp0..\.."
call scripts\build-setup.cmd || exit /b 1
set "LINK=/DEPENDENTLOADFLAG:0x800 libvcruntime.lib"
if not exist out\vm mkdir out\vm
blood build --release bloodmoon.win.standin.main -o out\vm\standin.exe || exit /b 1
blood build --release bloodmoon.win.standenc --emit cdylib -o out\vm\nvEncodeAPI64.dll || exit /b 1
copy /y out\bloodmoon-setup.exe out\vm\bloodmoon-setup.exe >nul || exit /b 1
blood build --release bloodmoon.win.setup.main -o out\vm\broken-setup.exe || exit /b 1
set "blood=%BLOODMOON_TOOLS%\blood-0.0.28"
out\pack.exe setup out\vm\broken-setup.exe out\vm\standin.exe out\bloodmoon.exe out\openmono-kinky-400.ttf out\openmono-brand-700.ttf LICENSE THIRD-PARTY-NOTICES.md "%blood%\LICENSE" "%blood%\THIRD-PARTY-NOTICES.md" "%blood%\UNICODE-LICENSE.txt" website\site\files\fonts\OpenMono-OFL.txt website\site\files\fonts\anton-OFL.txt || exit /b 1
dir /b out\vm
