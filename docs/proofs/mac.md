# Proof: the Mac viewer

Date: December 30, 2026. MacBook with an M5 Max (Mac17,6), macOS 27.2.1, Blood 0.0.28. Everything is Blood; no C or
Objective-C.

**Result.** The Mac decodes HEVC 4:2:0, HEVC 4:4:4 and H.264 in hardware, byte for byte like a software decoder, and Metal
draws from the decoder's own memory. A 4K frame takes about 3 to 5 ms (median) from the call until the card has drawn it.
The window, full screen, keys and mouse are written. They ran only in a window that was never on the screen: **nobody has
seen a picture in a window, pressed a key in it or measured the time to the display.**

## Commands

    . scripts/env.sh
    scripts/check.sh                                   # check, lint, all tests
    blood test bloodmoon.mac.decode bloodmoon.mac.show bloodmoon.mac.input bloodmoon.keys
    blood test bloodmoon.mac.show -k lossy --seeds 0:300
    blood test bloodmoon.keys --seeds 0:300
    mac/decode/clips/make.sh out/clips big             # the big_* clips for measuring (ffmpeg with x265)
    blood build bloodmoon.mac.proof.main -o out/proof
    out/proof measure out/clips/big_2160.clip          # no window
    out/proof measure out/clips/big_2160_444.clip hevc444
    out/proof hidden  out/clips/big_2160.clip          # the whole window for 4 seconds, never on the screen

**Later, when the person at this Mac agrees:**

    mac/proof/open-window.sh

It shows a window, takes the focus and plays a clip until Command-Q or the red button. It draws a test pointer at the
mouse and writes each key and button to the terminal. At the end it prints how long pictures took to the display.

## What the tests show

The last full run passed 63 of 63 tests, 36 of them from this track, with check and lint clean. On the AI PC
`scripts\check.cmd` passed 35 and skipped 28, which are marked for macOS.

- **Decoding.** Every picture of the small clips has the same bytes as ffmpeg's software decoder gives, NVENC's included.
  The same check on five large clips of 300 frames (1080p, 4K, 4K 4:4:4, and two 4K clips from NVENC) matched 1,500 of
  1,500. That one was run once with a temporary test, because the clips are too large for git.
- **No copy.** The textures and the decoder's picture are the same IOSurface for every frame, in the tests and in every
  measurement (300 of 300 each time).
- **Colour.** Within 3 of 255 for BT.709 limited, BT.601 full and BT.601 limited 4:4:4. One-pixel red and blue lines
  survive 4:4:4 in all 640 columns, within 6 of 255.
- **Lost and late.** A late frame, one of another stream and one without its base are not tried. A stream in real packets
  over the simulated lossy link reports every frame, in 300 random runs. Random damage never crashed it (8 seeds).
- **Keys.** Real `NSEvent` objects, made in the test and sent nowhere, give different codes for number-pad and upper digits
  and for left and right Shift. 300 random key sequences leave nothing held down on the host.
- **Mouse.** Buttons, moves and both kinds of scrolling are read from real event objects. Every pixel column of screens up
  to 8192 wide comes back exactly.

## Numbers

Milliseconds, release build, 300 frames, drawn into a 3456x2168 texture. "Decode" is the decoder alone. "Drawn" is from
the call of `show` until the card finished. **The Mac was very busy with other work** (load 50 to 60 on 18 cores), so read
the slow ends as upper bounds for this state, not as the hardware's.

| Clip, at 60 a second | Decode: median, p95 | Drawn: median, p95, worst | First drawn |
|---|---|---|---|
| 1080p 4:2:0, 20 Mbit/s, x265 | 1.8, 7.8 | 2.9, 8.8, 29.7 | 25.0 |
| 4K 4:2:0, 60 Mbit/s, x265 | 2.9, 15.6 | 3.8, 8.5, 44.2 | 44.2 |
| 4K 4:2:0, 60 Mbit/s, NVENC | 2.9, 5.4 | 3.6, 6.5, 37.8 | 37.8 |
| 4K 4:4:4, 80 Mbit/s, x265 | 4.3, 6.6 | 5.4, 10.2, 44.7 | 44.7 |
| 4K 4:4:4, 80 Mbit/s, NVENC | 4.1, 5.4 | 5.3, 8.6, 38.9 | 38.9 |

An earlier round under more load (76 to 84) was worse: for 4K at 60 a second, drawn p95 15 to 29 ms and worst 55 to 83 ms.
One earlier run of the NVENC 4:2:0 clip at load 50 gave median 2.4, p95 3.0, worst 19.2. Peak memory there was 330 MB.

The hidden window played 240 frames of 4K 4:2:0 and 239 of 4:4:4 in 4 seconds, none broken, with the picture on its own
thread; the slowest call took 22 and 31 ms. The front app was the same before, during and after. macOS gives no display time
for a window that isn't seen, so all but one frame of each run count as not shown.

## What failed or surprised

- **After VideoToolbox refuses one frame, it refuses all that follow until a complete picture**, even those with a good base.
  Frames that are simply lost do no harm. So a request for a frame on an older base helps after loss, but not after damage.
- The first picture costs 25 to 50 ms. No warm-up was built.
- Tests found two bugs, both fixed: a Metal command buffer was given back while still in use (a crash), and Ctrl was let go
  too early when both Ctrl and Command were used.

## Limits and what is untested

- Not run: a visible window, full screen, focus changes, dragging or resizing, a second display, the real keyboard, mouse
  and trackpad, and the time to the display. For the AppKit calls that need a visible window, a test only checks that the
  methods exist with the right number of arguments.
- Not run: a real host's stream, HDR, a run longer than 5 seconds, a search for leaks, any other Mac.
- The host's pointer is drawn where the host says it is, so it trails the hand by the round trip.
- For 4:2:0 the colour samples are taken as left-sited. Nobody has confirmed that for the host's encoder.
- Command acts as Ctrl with A C F S V X Z and as the Windows key otherwise. Command-L does nothing, Command-Q closes the
  window and Control-Command-F is full screen. Clear and the volume keys send nothing.

## For whoever joins the parts

- A package that depends on `bloodmoon.mac.decode`, `bloodmoon.mac.show` or `bloodmoon.mac.input` needs `allow_ffi: true` there.
- AppKit belongs to the main thread and stops the loop while someone drags the window. Run the session and `MetalSink` on
  another thread, as `mac/proof/proof.blood` does. `Board` and the inbox of `Hands` are the only things they share.
- `mac/decode/nal.blood` cuts Annex B data into units. `bloodmoon.stream` may take that over.

## Contract changes wanted (none made here)

1. `SinkEvent.Broken { frame }` should also say which base still works, for example `last_good: u32` with 0 for "only a
   complete picture". Without it a session can keep asking for frames that the decoder will refuse.
2. `docs/CONTRACTS.md` should say that `Skipped` also covers late frames that were never decoded and frames in a window that
   nobody sees, so that the session doesn't take them for trouble on the network.
3. The sink keeps 512 pointer images and forgets the oldest. Either the contract sets that limit or the sink can ask again.
4. There is no message to lock the host, which Command-L could send.

## Test clips

All clips are synthetic (ffmpeg's `testsrc2` and drawn stripes). `mac/decode/clips/make.sh` makes them and says how the two
NVENC clips were made on the AI PC.
