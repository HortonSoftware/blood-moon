# Proof: what Apple's encoder makes, in our viewers

Date: January 1, 2027. Question 0.1 of [MACHOST.md](../MACHOST.md). M5 Max, macOS 27.2.1, with other work running. One chip and one version of macOS: nothing here speaks for others.

**Yes.** Our reader understands the hardware encoder's HEVC in low latency. The Mac's decoder and the Windows decoder, on an RTX 2060 SUPER and an RTX 5080, give byte for byte what ffmpeg's software decoder gives,
also after a loss mended with a long-term frame. **4:4:4 works the same way**, in low latency and with long-term frames.

**Four things are not as the design hoped:** a refresh that the encoder can't do breaks the stream, a refresh that it can do often builds on a frame that a viewer on a Mac has forgotten, 5K doesn't reach 60 pictures a second, and the encoder leaves pictures out by itself.

## How

`docs/design-time/apple_clip.m` paints a moving picture, and compresses it. Its first lines say how to build and run it. It looks at no screen and asks for no permission. `apple.clip` and `apple444.clip` in `mac/decode/clips` come from it: 27 frames, 640x360.
The two lines that made them are in `mac/decode/clips/make.sh`, and made the same bytes again in a second run. Frame 20 is asked for as if frames 18 and 19 were lost, and builds on frame 15. Frame 24 is a complete picture on request.

    blood test bloodmoon.stream -k "a clip of Apple's encoder is understood"
    blood test bloodmoon.stream -k "a refresh that Apple's encoder couldn't do"
    blood test bloodmoon.mac.decode -k "what Apple's encoder makes"
    trial-windecode compare 420 apple.clip 640 360 709s RAW 18 19      (on Windows, off screen. RAW is ffmpeg's NV12)

| Windows decoder, both cards | Bytes compared | Different |
|---|---|---|
| 4:2:0, 640x360, all 27 frames / without 18 and 19 | 9,331,200 / 8,640,000 | 0 / 0 |
| 4:4:4, 640x360, all 27 frames / without 18 and 19 | 18,662,400 / 17,280,000 | 0 / 0 |
| 4:2:0, 1920x1080, all 60 frames / without 38 and 39 | 186,624,000 / 180,403,200 | 0 / 0 |
| 4:4:4, 1920x1080, without 38 and 39 | 360,806,400 | 0 |

It can fail: with another clip's pictures 6,812,639 bytes differ, without frame 15 frame 20 is refused, and when BT.709's curve is announced instead of sRGB's the Windows decoder refuses the stream.
**The Mac's decoder doesn't notice that:** it decodes the same bytes and labels the picture with the wrong curve. So its test says nothing about the curve. The test in `pkg/stream` does (curve 13), and a host has to compare the SPS itself. Drawn by the real shader, the colours are within 0.57 of 255 of the formula.

## Settings

| | Low latency | Normal mode, to compare |
|---|---|---|
| Hardware required, all eight that must be taken, `MaxKeyFrameInterval` 7200 | taken | taken |
| `EnableLTR` | taken | refused, -12900 |
| `PrioritizeEncodingSpeedOverQuality`, `AllowOpenGOP`, `MaximumRealTimeFrameRate` | refused, -12900 | taken |
| `UsingHardwareAcceleratedVideoEncoder` | **can't be read, -12900** | yes |
| `EncoderID`, after `com.apple.videotoolbox.videoencoder.` | `hevc.rtvc` | `ave.hevc` |

4:4:4 (`444v`, `HEVC_Main444_AutoLevel`) gives the same answers. That low latency is hardware follows from two things: it opens with hardware required, and Apple's encoder service used 0.3 s of processor time in 6 s of 4K at 66 a second. That was measured for 4:2:0; 4:4:4 takes the same time for each frame. No log of the processor time was kept, and it wasn't measured again.

## What the stream says

- Primaries 1, curve 13 (sRGB), matrix 1, **limited range**: what hosts announce (`STREAM_COLOR`). The picture is cut to its size by the SPS, from the left and the top edge.
- One slice, all of temporal layer 0. An SPS with two sub-layers, rows in parallel, and a number of kept pictures, the newest one counted, that depends on the size and the bitrate: see the next section.
- No long-term references in the sense of HEVC. Apple's "long-term" frame is an ordinary one that is kept for longer, and the next frame names it by its distance.

## Long-term frames

Each line in code is what follows `apple_clip OUT.hevc`. What a frame was made from was read out of the clip with `Hevc.plan`.

| Size and bitrate | Kept pictures | Frames with a token, without any acknowledgement | |
|---|---|---|---|
| 640x360 at 2 Mbit/s, 1280x720 at 2 | 12 | 1, 15, 29: each 14th | `640 360 60 2000000`, `1280 720 600 2000000 rate=200:600000` |
| 1920x1080 at 2, 10 and 20 Mbit/s | **6** | 1, 41, 81: **each 40th** | `1920 1080 90 20000000` |
| 1920x1080 at 30 and 40 Mbit/s | 16 | 1, 11, 21: each 10th | `1920 1080 90 40000000` |
| 3840x2160 at 40 Mbit/s | **6** | 1, 41, 81: **each 40th** | `3840 2160 90 40000000` |
| 5120x2880 at 20 and 40 Mbit/s | 12 | 1, 15, 29: each 14th | `5120 2880 90 40000000 fast` |

- The token is the picture's number, from 0. After an acknowledgement more frames have one: each, every second or every third.
- A refresh builds on the newest acknowledged frame **that the encoder still keeps**, and on nothing newer. At 640x360 it took about 2 kB, where a complete picture takes 13.
- **Only the first 16 tokens of a list count.** With 28, oldest first, frame 34 built on frame 18, the 16th, and not on frame 30: `640 360 40 2000000 ack=3 all repair=34:30`.

**A refresh can be right and still useless.** The encoder keeps the frame that it was told of last for as long as no newer one is acknowledged in time. A viewer on a Mac remembers only its 16 newest frames (`mac/decode/decode.blood:22`), and refuses a frame that builds on an older one. Tried once on the Mac with the first clip of this table, in a test that isn't kept: frames 1 to 33 were decoded, and frame 36 gave `BaseMissing`.

| Asked for | Built on | |
|---|---|---|
| 1080p at 10 Mbit/s and 4K at 40, no acknowledgement before the loss, all up to frame 33 is there | **frame 1, 32 older than 33: refused on a Mac** | `1920 1080 70 10000000 repair=36:33`, `3840 2160 70 40000000 repair=36:33` |
| The same sizes, each frame acknowledged when it is 6 frames old, all up to frame 44 or 45 is there | **frame 1** | `1920 1080 60 10000000 ack=6 repair=50:44`, the same with `all`, `3840 2160 60 40000000 ack=6 repair=51:45` |
| The same sizes, acknowledged when 3 frames old | frame 47, good | `1920 1080 60 10000000 ack=3 repair=50:47`, `3840 2160 60 40000000 ack=3 repair=50:47` |
| 720p, 5K, and 1080p at 30 Mbit/s, acknowledged when 6 frames old | frame 44, good | `1280 720 60 10000000 ack=6 repair=50:44`, `5120 2880 60 40000000 ack=6 repair=50:44 fast`, `1920 1080 60 30000000 ack=6 repair=50:44` |
| 640x360, acknowledged when 12 frames old | frame 1 | `640 360 60 2000000 ack=12 repair=50:38` |

With 6 kept pictures an acknowledgement has to be back while its frame is one of the 5 before the newest: about 80 ms at 60 a second, and the repair itself has to be asked for in that time too. With a token only each 40th frame and no acknowledgements
before a loss, the newest usable frame is at most 15 older than the last good one in 16 of 40 cases, and even then the encoder may not have it any more. **So at 4K, and at 1080p up to 20 Mbit/s, many repairs have to be complete pictures.** How many is a question for a real network.

**A refresh without an acknowledged frame that the encoder still keeps breaks the stream.** The encoder gives a complete picture, and the frames after it name pictures from before it. The same happens with `EnableLTR` off. `ForceKeyFrame` mends it, also in the frame right after the broken one.

| Broken | |
|---|---|
| The newest long-term frame was lost, and the one before it is gone | `640 360 24 1000000 repair=18:14 key=22`, which is `apple_broken.clip`, also with `444`; `640 360 40 2000000 repair=34:20`; `640 360 60 2000000 repair=55:42` |
| Nothing acknowledged | `640 360 40 2000000 repair=20:0` |
| No long-term frames | `640 360 40 2000000 noltr repair=20:17` |
| Mended in the next frame | `640 360 40 2000000 repair=34:20 key=35` |

Our reader answers `NoReference` for these frames, and for some `Damaged`: in frame 20 of the clip the distance to a kept picture is 4,294,967,295. So any failure of `Hevc.plan` has to lead to `ForceKeyFrame`, not only `NoReference`.

**The rule that follows.** A refresh only when one long-term frame is all of this: at or before the last good frame, at most 15 older than it, still in `refs` of `Hevc.plan` of the newest frame, and its token is at hand. Name only such tokens, at most 16.
Else `ForceKeyFrame`. Then look at what the frame that comes out was really made from, because the encoder may still choose another one.

## Speed and bitrate

The time in the encoder, median of about 190 pictures at rest, one at a time: `3840 2160 200 40000000 still=4 fast quiet`, also with `444` or `normal`, and the same for 5120 2880 and 6016 3384. The first line is `1920 1080 90 20000000`. The first picture takes 35 to 120 ms.
A second run, with the Mac under load, was within 0.5 ms of each number, in the normal mode too.

| | Low latency, 4:2:0 | Low latency, 4:4:4 | Normal mode, 4:2:0 |
|---|---|---|---|
| 1920x1080, moving | 5.5 ms | 5.5 ms | |
| 3840x2160 | 15.1 ms | 15.2 ms | 7.3 ms |
| 5120x2880 | 25.9 ms, **38 a second** | 26.0 ms | 11.7 ms |
| 6016x3384 | 38.1 ms, **26 a second** | 38.4 ms | 15.8 ms |

Three at once make low latency no faster: at 5K still 38 a second, where the normal mode then does over 140: `5120 2880 200 40000000 still=4 deep=3 fast quiet`, also with `normal`.

After a complete picture the encoder left out every second picture, up to six of them, when the bitrate was tight: `1920 1080 90 3000000 key=40`, `5120 2880 90 20000000 key=40`. At 1080p and 2 Mbit/s it left out ten, three in a row. It says so in the callback. Another `AverageBitRate` in the middle needed no complete picture: from 2 to 0.6 Mbit/s the last 200 frames came to 0.58: `1280 720 600 2000000 rate=200:600000`.

## Not tried

Other chips, macOS 15 and 26, a real screen, a real network, several pictures in the encoder during a refresh, and how good text looks.
