#!/bin/bash
# Makes the small synthetic clips of the decoder tests again: mac/decode/clips/make.sh [OUTDIR]. They show ffmpeg's
# moving test pattern and nothing else, except the four of Apple's encoder: those show what docs/design-time/apple_clip.m
# paints. Next to each clip but apple_broken and apple_far lies `NAME.sums`: the Adler-32 (starting at 0) of every picture as ffmpeg's own
# software decoder gives it, planes Y, U and V one after the other.
# `big` as the second argument makes the 1080p and 4K clips for measuring instead; those are never committed.
set -euo pipefail
out=${1:-$(cd "$(dirname "$0")" && pwd)}
mkdir -p "$out"

sums() { # NAME FORMAT
  ffmpeg -hide_banner -loglevel error -hwaccel none -f "$2" -i "$out/$1.clip" -f framecrc - | awk -F, '!/^#/ { gsub(/ /, "", $6); print $6 }' > "$out/$1.sums"
}
# NAME SIZE FRAMES RATE PIXELS MATRIX RANGE X265-OPTIONS
hevc() {
  ffmpeg -hide_banner -loglevel error -y -f lavfi -i "testsrc2=size=$2:rate=60,scale=out_color_matrix=$6:out_range=$7,format=$5" \
    -frames:v "$3" -c:v libx265 -preset fast -b:v "$4" -color_primaries bt709 -color_trc bt709 -colorspace "$6" -color_range "$7" \
    -x265-params "log-level=error:info=0:keyint=300:repeat-headers=1:annexb=1:$8" -f hevc "$out/$1.clip"
  sums "$1" hevc
}
if [ "${2:-}" = big ]; then
  for s in 1920x1080 3840x2160; do
    hevc "big_${s#*x}" "$s" 300 "$([ "$s" = 1920x1080 ] && echo 20M || echo 60M)" yuv420p bt709 tv bframes=0 &
  done
  hevc big_2160_444 3840x2160 300 80M yuv444p bt709 tv bframes=0 &
  wait
  exit
fi
hevc plain 640x360 30 1500k yuv420p bt709 tv bframes=0
# Every second frame is one that nothing builds on, so a test can lose it. The order in the file is the decoding order.
hevc spare 640x360 31 1500k yuv420p bt709 tv bframes=1:b-adapt=0:b-pyramid=0:open-gop=0
hevc slices 638x358 12 1500k yuv420p smpte170m pc bframes=0:slices=3
hevc full444 640x360 12 1500k yuv444p bt709 tv bframes=0
ffmpeg -hide_banner -loglevel error -y -f lavfi -i "testsrc2=size=640x360:rate=60,scale=out_color_matrix=bt709:out_range=tv,format=yuv420p" \
  -frames:v 12 -c:v libx264 -preset veryfast -tune zerolatency -b:v 1500k -x264-params slices=2:keyint=300 -f h264 "$out/plain264.clip"
sums plain264 h264

# Single pictures with exactly known colours: six stripes, in the middle column half-bright red, cyan, green, magenta, blue
# and yellow, and lines one pixel
# wide, red in odd columns and blue in even ones.
still() { # NAME SOURCE PIXELS MATRIX RANGE
  ffmpeg -hide_banner -loglevel error -y -f lavfi -i "$2,format=gbrp,scale=out_color_matrix=$4:out_range=$5:flags=accurate_rnd+full_chroma_int,format=$3" \
    -frames:v 1 -c:v libx265 -crf 1 -color_primaries bt709 -color_trc bt709 -colorspace "$4" -color_range "$5" \
    -x265-params "log-level=error:info=0:repeat-headers=1:annexb=1" -f hevc "$out/$1.clip"
}
stripes="rgbtestsrc=size=640x360:complement=1"
still stripes709 "$stripes" yuv420p bt709 tv
still stripes601 "$stripes" yuv420p smpte170m pc
still stripes444 "$stripes" yuv444p smpte170m tv
# The same on screens of other shapes: a turned one, a wide one and an old one.
for s in 360x640 640x272 320x240; do still "screen$s" "rgbtestsrc=size=${s}:complement=1" yuv420p bt709 tv; done
still lines444 "color=black:size=640x360,format=gbrp,geq=r='255*mod(X,2)':g=0:b='255*(1-mod(X,2))'" yuv444p bt709 tv

# nvenc.clip and nvenc444.clip come from the RTX 2060 SUPER in the AI PC, with ffmpeg 9.1 there, and aren't made here:
#   -f lavfi -i "testsrc2=size=640x360:rate=60,scale=out_color_matrix=bt709:out_range=tv,format=nv12"   (or format=bgr0)
#   -c:v hevc_nvenc -preset p3 -tune ull -zerolatency 1 -delay 0 -bf 0 -g 300 -rc cbr -b:v 2M -frames:v 12
#   for 4:4:4 also: -rgb_mode yuv444 -profile:v rext, which gives BT.601 in the limited range

# apple.clip and apple444.clip come from the encoder of an M5 Max with macOS 27.2.1, and aren't made here:
#   docs/design-time/apple_clip.m: apple_clip apple.clip 640 360 27 2000000 repair=20:17 key=24   (and 444 for the other one)
# Frame 20 is made for a viewer that has nothing after frame 17, and builds on frame 15. Frame 24 is a complete picture on request.
# apple_broken.clip, from the same encoder, is a refresh that broke the stream: apple_clip apple_broken.clip 640 360 24 1000000 repair=18:14 key=22
# Frame 18 comes out complete, frames 19 to 21 name pictures from before it, and frame 22 is complete on request. It has no sums.
# apple_far.clip, from the same encoder, is a refresh that builds on a frame that a viewer on a Mac has forgotten: frame 50, for a viewer that has frame 38, builds on
# frame 1: apple_clip apple_far.clip 640 360 51 1000000 ack=12 repair=50:38. Frame 1 and each second one from 13 on had a token. It has no sums.
for n in nvenc nvenc444 apple apple444; do if [ -f "$out/$n.clip" ]; then sums $n hevc; fi; done
