# Proof B: capture and encode on the AI PC

Measured on December 30, 2026, on Blood 0.0.28. RTX 2060 SUPER, driver 621.47, desktop 3840x2160 at 60 Hz, one encoder session
(ours, so Sunshine was not streaming). The processor was at 91 to 100% from other work in every run.

**Result: 4K at 60 new pictures a second holds in HEVC 4:2:0, in HEVC 4:4:4 and in H.264, under heavy motion at 40 Mbit/s.
One-pixel coloured lines survive in 4:4:4 and are ruined in 4:2:0.** The weak spot is a quiet desktop: the card slows itself down
there, and a picture then often takes 20 to 60 ms. The TV being off, a 1440p mode, an idle processor and Sunshine streaming
alongside are **not tested**, so proof B as the design words it is only partly passed.

## What was built

- `win/capture`: the desktop through Desktop Duplication, the pointer apart from the picture, the clock, and test pictures drawn
  on the card without a window.
- `win/encode`: NVENC, called from Blood, and `WinSource`, which is the contract's `HostSource`. Capture and encode run on two
  threads made by Windows. A new picture replaces one that still waits. After encoding nothing is thrown away.
- `win/hostproof`: the measuring program. It also checks every frame's number and base, and sends every part through `wire`.
- `win/input` was not part of this task and is still empty.

Settings: preset P1, ultra low latency, constant bitrate with a buffer of one frame, no B-frames, complete pictures only on
request. The card converts the desktop's BGRA itself.

## Commands

On the Mac: `scripts/to-windows.sh 'call scripts\env.cmd && blood build remote.win.hostproof.main -o ..\..\out\hostproof.exe'`.
On the AI PC: `powershell -File win\hostproof\run.ps1 -Runs "RUN;RUN"`, where a run is
`CONTENT CODEC SECONDS MBIT RENEW_MS LATER_MBIT [check|card]`. Each run is a one-off task without a window, removed afterwards.
A stream written for `check` is decoded and deleted at once. Only the test card is ever kept, never the screen.

- `shuffle`: every block of the picture changes each time, so the bitrate limit is always reached. `scroll`: moving stripes.
- `@60` draws 60 a second, `@12` 12 a second, `@0` as fast as they can be encoded.

## Numbers

Shown to encoded, in ms: from the moment Windows showed (or we drew) the picture until its bytes are in memory. The first three
seconds of each run are left out, because the card's speed changes then; they were faster in most runs. 40 Mbit/s.

| Run | New pictures/s | Median | 95% | 99% | Worst |
|---|---|---|---|---|---|
| `desktop 420 20` | 58 (all that Windows showed) | 11.0 | 12.5 | 14.4 | 19.1 |
| `desktop 444 20` | 58 (all that Windows showed) | 13.2 | 15.7 | 16.6 | 27.7 |
| `shuffle@60 420 15` | 60 | 11.8 | 12.4 | 12.7 | 15.6 |
| `shuffle@60 444 15` | 60 | 14.2 | 14.6 | 16.0 | 19.9 |
| `shuffle@60 h264 15` | 60 | 14.1 | 14.5 | 14.9 | 15.4 |
| **`shuffle@60 444 180`** | **60, slowest second 59** | **14.2** | **15.6** | **17.7** | **30.5** |

- As fast as possible (`@0`, 8 s): 160 pictures a second in 4:2:0, 112 in 4:4:4, 117 in H.264.
- In the three-minute run 10 of 10,811 pictures were replaced by a newer one before encoding. Memory use was not measured.
- In `desktop`, about 58 pictures a second were shown because something on the desktop was moving. In earlier runs it was 12 to 14.
- The first, complete picture takes 26 to 46 ms at 60 a second, and up to 570 ms in the `@0` runs. It is not in the table.
- Bitrate with `shuffle@60`: 38.8 Mbit/s of 40, largest frame 83.6 KB where one frame's share is 83.3 KB.
- `shuffle@60 444 12 40 1000 10 check`: 11 complete pictures asked for, 11 given. Half way the bitrate
  went from 40 to 10 Mbit/s without a new stream: 39.4, then 9.75 Mbit/s.
- **A complete picture can break the limit.** With `scroll@60 420 6 MBIT 1000 0` it takes 308 KB at 10, 40 and 120 Mbit/s: 3.7 times
  a frame's share at 40, so about 62 ms to send. It is already at quantizer 51, the coarsest there is, so no setting makes it
  smaller; two-pass encoding changed nothing. Other `scroll` frames reached 99 KB. The desktop's first picture took 79 KB in earlier
  runs. The sender must spread such a frame out.
- Decoded by FFmpeg: 5 streams, every frame there, 0 errors. Frames against the contract: 0 in every run.
- Our program used 4 to 12% of one processor core at 60 pictures a second.

### One-pixel lines

`card@60 CODEC 4 40 0 0 card`, then `win/hostproof/card.py CODEC card-CODEC.yuv`. Red, green and blue lines one pixel wide, upright
and level, on black, white and grey. The largest error of any pixel, out of 255:

| | Lines | Ground beside them | A red upright line, drawn (255, 0, 0) |
|---|---|---|---|
| 4:4:4 | 5 | 4 | (253, 1, 0) |
| 4:2:0 | 180 | 120 | (105, 41, 42) |

This is what FFmpeg decodes. A Mac's decoder and screen are not part of this test.

Colour: the card really converts to BT.709, limited range, as the stream says. Red gives Y 63, U 102, V 240. The design feared
BT.601.

## Two findings

**1. One Direct3D device for both threads does not work.** While `AcquireNextFrame` waits for a picture it holds the device's lock,
and NVENC stands still. With one device: 3.4 pictures a second, median 286 ms. Now capture and encoder each have a device, and
share textures that carry their own lock. Handing a picture to NVENC went from 151 ms to 0.3 ms.

**2. On a quiet desktop the card slows down.** NVENC alone is too light a load, so the card drops from 1365 MHz to 540 MHz. As a
partial remedy the encoder keeps a CUDA context open and clears 64 KB on the card every 8 ms, until 3 seconds after the last
change. No setting is changed. `scroll@12 420 12 40 0 0`, five runs of each kind in mixed order:

| | Mean of the medians | Range of the medians | Mean 95% | Worst | Power half way |
|---|---|---|---|---|---|
| Without | 21.3 ms | 16.6 to 26.5 | 40.8 ms | 61.1 ms | 17 to 42 W |
| **64 KB (in use)** | 15.2 ms | 7.9 to 20.5 | 29.0 ms | 78.3 ms | 46 to 54 W |
| 4 MB | 15.0 ms | 11.1 to 18.9 | 36.2 ms | 60.4 ms | 46 to 47 W |

- The gain is real on average but small, the ranges overlap, and the slow single pictures stay. Their cause is not known: the
  clock read half way was 1365 MHz in all runs with the remedy.
- Two comparisons before this one said nothing or misled, because other programs were keeping the card fast at the time.
- To remove it, delete `Waker` in `win/encode/encode.blood` and its three uses in `threads.blood`.
- Encoding the last picture again 60 times a second instead gave a median of 19 ms and kept the encoder about 65% busy.

## Not tested

- The TV off. Its state during these runs is unknown.
- A 1440p mode or any other mode, an idle processor, and Sunshine streaming at the same time.
- Lock screen, administrator prompts, and losing the screen. The code reopens everything and says so, but it never ran for real.
- A live pointer: Windows reported none during the runs. Only the conversion of its image has tests.
- Failures of the encoder half way, a stream longer than three minutes, memory use over time, and the main PC.

## Limits

- After a loss the host sends a complete picture. NVENC can also leave out only the lost frames, which is not built.
- A frame is handed over whole, as one slice, because `Frame` in the contract holds a whole picture.
- One screen, the first one. NVIDIA only.
- Waits in `HostSource.next` can end up to about 15 ms late on Windows when nothing arrives. A frame ends the wait at once.
