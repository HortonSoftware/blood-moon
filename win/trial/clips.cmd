@echo off
rem Development only: makes the synthetic clips for proof G, and ffmpeg's software decode of each to compare with.
rem About 4 GB in ROOT\out\windecode, shared by the checkouts in ROOT\src. A finished file is not made again. `clips.cmd clean` removes them. A few threads at low priority: other work runs here.
setlocal
for %%d in ("%~dp0..\..\..\..\out\windecode") do set "D=%%~fd"
if "%1"=="clean" (
    del /q "%D%\*.hevc" "%D%\*.raw" "%D%\*.src" "%D%\part.tmp" & exit /b 0
)
if not exist "%D%" mkdir "%D%"
cd /d "%D%"
set "F=start "" /b /wait /belownormal ffmpeg -hide_banner -loglevel error -nostdin -y -filter_threads 4"
set "BT=scale=out_color_matrix=bt709:out_range=tv:threads=4"
set "TAGS=-color_primaries bt709 -color_trc bt709 -colorspace bt709 -color_range tv"
set "NV=-c:v hevc_nvenc -preset p1 -tune ull -rc cbr -bf 0 -g 9999 -zerolatency 1"
set "X5=-c:v libx265 -preset fast"
set "MOVE=testsrc2=size=3840x2160:rate=60,noise=alls=12:allf=t"
set "SMALL=testsrc2=size=1920x1080:rate=60"
rem Red and blue lines one pixel wide, on the left half upright and on the right half lying.
set "LINES=nullsrc=size=1920x1080:rate=60,format=gbrp,geq=r='255*eq(mod(if(lt(X,960),X,Y),4),0)':g=0:b='255*eq(mod(if(lt(X,960),X,Y),4),2)'"

if not exist nv420.hevc (%F% -f lavfi -i "%MOVE%" -vf "%BT%,format=yuv420p" -frames:v 600 %TAGS% %NV% -b:v 100M -f hevc part.tmp && ren part.tmp nv420.hevc) || exit /b 1
if not exist nv444.hevc (%F% -f lavfi -i "%MOVE%" -vf "%BT%,format=yuv444p" -frames:v 600 %TAGS% %NV% -b:v 100M -f hevc part.tmp && ren part.tmp nv444.hevc) || exit /b 1
if not exist rgb444.hevc (%F% -f lavfi -i "%SMALL%" -vf "format=bgr0" -frames:v 120 %NV% -rgb_mode yuv444 -profile:v rext -b:v 40M -f hevc part.tmp && ren part.tmp rgb444.hevc) || exit /b 1
if not exist lines444.hevc (%F% -f lavfi -i "%LINES%" -vf "%BT%,format=yuv444p" -frames:v 30 %TAGS% %NV% -b:v 100M -f hevc part.tmp && ren part.tmp lines444.hevc) || exit /b 1
if not exist x420.hevc (%F% -f lavfi -i "%SMALL%" -vf "%BT%,format=yuv420p" -frames:v 120 %TAGS% %X5% -x265-params "pools=4:log-level=error:bframes=0:ref=5:slices=4:amp=1:rect=1:weightp=1:tskip=1:keyint=50:constrained-intra=1:cbqpoffs=2:crqpoffs=-3" -b:v 8M -f hevc part.tmp && ren part.tmp x420.hevc) || exit /b 1
if not exist x444.hevc (%F% -f lavfi -i "%SMALL%" -vf "%BT%,format=yuv444p" -frames:v 60 %TAGS% %X5% -x265-params "pools=4:log-level=error:bframes=0:ref=3:amp=1:rect=1:tskip=1:keyint=50:cu-lossless=1" -b:v 8M -f hevc part.tmp && ren part.tmp x444.hevc) || exit /b 1

for %%c in (nv420 x420) do if not exist %%c.raw (%F% -hwaccel none -threads 4 -c:v hevc -i %%c.hevc -fps_mode passthrough -frames:v 120 -pix_fmt nv12 -f rawvideo part.tmp && ren part.tmp %%c.raw) || exit /b 1
for %%c in (nv444 rgb444 lines444 x444) do if not exist %%c.raw (%F% -hwaccel none -threads 4 -c:v hevc -i %%c.hevc -fps_mode passthrough -frames:v 60 -pix_fmt yuv444p -f rawvideo part.tmp && ren part.tmp %%c.raw) || exit /b 1
if not exist rgb444.src (%F% -f lavfi -i "%SMALL%" -vf "format=bgr0" -frames:v 3 -f rawvideo part.tmp && ren part.tmp rgb444.src) || exit /b 1
if not exist lines444.src (%F% -f lavfi -i "%LINES%" -vf "format=bgr0" -frames:v 3 -f rawvideo part.tmp && ren part.tmp lines444.src) || exit /b 1
for %%c in (nv420 nv444 rgb444 lines444 x420 x444) do ffprobe -v error -show_entries stream=profile,level,width,height,pix_fmt,color_range,color_space,refs,has_b_frames -of csv %%c.hevc
dir "%D%"
