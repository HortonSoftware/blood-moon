# Proof: what Apple's encoder makes, in our viewers

Date: January 1, 2027. Question 0.1 of [MACHOST.md](../MACHOST.md). M5 Max, macOS 27.2.1, with other work running. One chip and one version of macOS: nothing here speaks for others.

**Yes.** Our reader understands the hardware encoder's HEVC in low latency. The Mac's decoder and the Windows decoder, on an RTX 2060 SUPER and an RTX 5080, give byte for byte what ffmpeg's software decoder gives,
also after a loss mended with a long-term frame. **4:4:4 works the same way**, in low latency and with long-term frames.

**Three things are not as the design hoped:** a refresh that the encoder can't do breaks the stream, 5K doesn't reach 60 pictures a second, and the encoder leaves pictures out by itself.

## How

`docs/design-time/apple_clip.m` paints a moving picture, and compresses it. Its first lines say how to build and run it. It looks at no screen and asks for no permission. `apple.clip` and `apple444.clip` in `mac/decode/clips` come from it: 27 frames, 640x360.
Frame 20 is asked for as if frames 18 and 19 were lost, and builds on frame 15. Frame 24 is a complete picture on request.

    blood test bloodmoon.stream -k "a clip of Apple's encoder is understood"
    blood test bloodmoon.mac.decode -k "what Apple's encoder makes"
    trial-windecode compare 420 apple.clip 640 360 709s RAW 18 19      (on Windows, off screen. RAW is ffmpeg's NV12)

| Windows decoder, both cards | Bytes compared | Different |
|---|---|---|
| 4:2:0, 640x360, all 27 frames / without 18 and 19 | 9,331,200 / 8,640,000 | 0 / 0 |
| 4:4:4, 640x360, all 27 frames / without 18 and 19 | 18,662,400 / 17,280,000 | 0 / 0 |
| 4:2:0, 1920x1080, all 60 frames / without 38 and 39 | 186,624,000 / 180,403,200 | 0 / 0 |
| 4:4:4, 1920x1080, without 38 and 39 | 360,806,400 | 0 |

It can fail: with another clip's pictures 6,812,639 bytes differ, without frame 15 frame 20 is refused, and when BT.709's curve is announced instead of sRGB's the stream is refused. Drawn by the real shader, the colours are within 0.57 of 255 of the formula.

## Settings

| | Low latency | Normal mode, to compare |
|---|---|---|
| Hardware required, all eight that must be taken, `MaxKeyFrameInterval` 7200 | taken | taken |
| `EnableLTR` | taken | refused, -12900 |
| `PrioritizeEncodingSpeedOverQuality`, `AllowOpenGOP`, `MaximumRealTimeFrameRate` | refused, -12900 | taken |
| `UsingHardwareAcceleratedVideoEncoder` | **can't be read, -12900** | yes |
| `EncoderID`, after `com.apple.videotoolbox.videoencoder.` | `hevc.rtvc` | `ave.hevc` |

4:4:4 (`444v`, `HEVC_Main444_AutoLevel`) gives the same answers. That low latency is hardware follows from two things: it opens with hardware required, and Apple's encoder service used 0.3 s of processor time in 6 s of 4K at 66 a second. That was measured for 4:2:0; 4:4:4 takes the same time for each frame.

## What the stream says

- Primaries 1, curve 13 (sRGB), matrix 1, **limited range**: what hosts announce (`STREAM_COLOR`). The picture is cut to its size by the SPS, from the left and the top edge.
- One slice, all of temporal layer 0. An SPS with two sub-layers, rows in parallel, and 12 kept pictures up to 1080p and at 5K, 6 at 4K.
- No long-term references in the sense of HEVC. Apple's "long-term" frame is an ordinary one that is kept for longer, and the next frame names it by its distance.

## Long-term frames

- The token is the picture's number, from 0. Without any acknowledgement each 14th frame had one at 640x360 and 5K, each 10th at 1080p at 40 Mbit/s, and each 40th at 4K or 1080p at less. After one, every second or every frame has one.
- A refresh builds on the newest frame that was ever acknowledged, and on nothing newer. At 640x360 it took about 2 kB, where a complete picture takes 13.
- **Only the first 16 tokens of a list count.** With 27, oldest first, it built on the 16th.
- **A refresh without an acknowledged frame that the encoder still keeps breaks the stream.** The encoder gives a complete picture, and the frames after it name pictures from before it. Our reader and ffmpeg both refuse them, until the next `ForceKeyFrame`. The same happens with `EnableLTR` off.
  The encoder keeps few: as soon as a newer long-term frame is there, the one before it soon goes. A loss that includes the newest long-term frame is such a case, so it isn't rare.
- What is still kept can be read in the newest frame, from `refs` of `Hevc.plan`. In all eight trials at 640x360 that was the answer: with an acknowledged frame in `refs` the refresh was good, without one it broke. `ForceKeyFrame`, also in the frame right after the broken one, was always good.

## Speed and bitrate

The time in the encoder, median of 190 pictures at rest, one at a time. The first picture takes 45 to 110 ms.

| | Low latency, 4:2:0 | Low latency, 4:4:4 | Normal mode, 4:2:0 |
|---|---|---|---|
| 1920x1080, moving | 5.5 ms | 5.5 ms | |
| 3840x2160 | 15.1 ms | 15.2 ms | 7.3 ms |
| 5120x2880 | 25.9 ms, **38 a second** | 26.0 ms | 11.7 ms |
| 6016x3384 | 38.1 ms, **26 a second** | 38.4 ms | 15.8 ms |

Three at once make low latency no faster: at 5K still 38 a second, where the normal mode then does 141.

After a complete picture the encoder left out every second picture, up to six of them, when the bitrate was tight (1080p at 3 Mbit/s, 5K at 20). It says so in the callback. Another `AverageBitRate` in the middle needed no complete picture: from 2 to 0.6 Mbit/s the stream went to 0.64.

## Not tried

Other chips, macOS 15 and 26, a real screen, a real network, several pictures in the encoder during a refresh, and how good text looks.
