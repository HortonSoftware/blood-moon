@echo off
rem Builds the one file that a person downloads for Windows: out\bloodmoon-setup.exe, with the host and the window inside. It installs nothing.
setlocal
call "%~dp0env.cmd"
cd /d "%~dp0.."
rem The C runtime's part that Windows lacks goes into the programs, so nobody has to install it first. And Windows looks for
rem libraries only in its own folder, never beside a download.
set "LINK=/DEPENDENTLOADFLAG:0x800 libvcruntime.lib"
if not exist out mkdir out
blood build bloodmoon.win.pack.main -o out\pack.exe || exit /b 1
blood build --release bloodmoon.win.host.main -o out\bloodmoon-host.exe || exit /b 1
blood build --release bloodmoon.win.app.main -o out\bloodmoon.exe || exit /b 1
blood build --release bloodmoon.win.setup.main -o out\bloodmoon-setup.exe || exit /b 1
rem The notices of the compiler go along, because its library is in the programs, and those of the fonts.
set "blood=%BLOODMOON_TOOLS%\blood-0.0.28"
out\pack.exe host out\bloodmoon-host.exe || exit /b 1
out\pack.exe window out\bloodmoon.exe || exit /b 1
out\pack.exe fonts website\site\files\fonts out || exit /b 1
out\pack.exe setup out\bloodmoon-setup.exe out\bloodmoon-host.exe out\bloodmoon.exe out\openmono-kinky-400.ttf out\openmono-brand-700.ttf LICENSE THIRD-PARTY-NOTICES.md "%blood%\LICENSE" "%blood%\THIRD-PARTY-NOTICES.md" "%blood%\UNICODE-LICENSE.txt" website\site\files\fonts\OpenMono-OFL.txt website\site\files\fonts\anton-OFL.txt || exit /b 1
