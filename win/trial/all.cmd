@echo off
rem Development only: all of proof G, after clips.cmd. About three minutes. Nothing is shown on the screen.
setlocal
cd /d "%~dp0..\.."
call scripts\env.cmd
blood build remote.win.trial.main -o ..\..\out\trial-windecode.exe || exit /b 1
set "R=call win\trial\run.cmd"
set "S=powershell -NoProfile -ExecutionPolicy Bypass -File win\trial\desk.ps1"
nvidia-smi --query-gpu=name,driver_version,utilization.gpu,utilization.decoder,utilization.encoder,clocks.video,pstate --format=csv,noheader
for %%c in ("420 x420.hevc 1920 1080 709 x420.raw" "420 nv420.hevc 3840 2160 709 nv420.raw" "444 x444.hevc 1920 1080 709 x444.raw" "444 nv444.hevc 3840 2160 709 nv444.raw" "444 lines444.hevc 1920 1080 709 lines444.raw" "444 rgb444.hevc 1920 1080 601 rgb444.raw") do (
    echo == compare %%~c
    %R% compare %%~c || exit /b 1
)
for %%c in ("444 lines444.hevc 1920 1080 709 lines444.src" "444 rgb444.hevc 1920 1080 601 rgb444.src" "420 x420.hevc 1920 1080 709 rgb444.src") do (
    echo == draw %%~c
    %R% draw %%~c || exit /b 1
)
echo == must fail: wrong matrix, wrong layout, another clip's pictures
%R% compare 444 rgb444.hevc 1920 1080 709 rgb444.raw
%R% compare 444 nv420.hevc 3840 2160 709 nv444.raw
%R% compare 444 rgb444.hevc 1920 1080 601 x444.raw
for %%c in ("420 nv420.hevc 3840 2160 709" "444 nv444.hevc 3840 2160 709") do for %%p in ("16667 1" "0 1" "0 3") do (
    echo == speed %%~c %%~p
    %R% speed %%~c %%~p || exit /b 1
)
echo == chain
%S% chain
for %%c in ("420 x420.hevc 1920 1080 709 16667 10" "420 nv420.hevc 3840 2160 709 16667 0" "444 nv444.hevc 3840 2160 709 16667 0") do (
    echo == sink %%~c
    %S% sink %%~c
)
