# Proof G: HEVC decoded by Direct3D 11 from Blood

**On the RTX 2060 SUPER it works, 4:2:0 and 4:4:4.** Every compared picture is byte for byte what a software decoder makes,
and 4K holds 60 a second. **This does not settle the RTX 5080**, which the design names for proof G: that PC wasn't available.
**Nothing was shown in a visible window** either. So proof G is not complete.

Run on 30 December 2026 on the AI PC: RTX 2060 SUPER, driver 621.47, i7-14700F, Windows 10.0.26200, Blood 0.0.28. Other work
was using that PC the whole time, including its card and at first all of its processor.

## How to run it again

On the AI PC, in this checkout:

    win\trial\clips.cmd          makes the clips and ffmpeg's software decode of them, about 4.6 GB
    win\trial\all.cmd            builds the trial and runs everything below, about three minutes
    win\trial\clips.cmd clean    removes the clips

The clips lie in `ROOT\out\windecode`, for a checkout in `ROOT\src\BRANCH`. `desk.ps1` runs one trial in the signed-in session
through a one-off task, without a visible window, and removes the task. `win\trial` is for development and isn't shipped.

## What the card offers

`trial modes`: HEVC Main to NV12, yes. HEVC Main 4:4:4 to AYUV, yes, through Microsoft's standard mode, so no NVIDIA library
is needed. 10-bit and 12-bit 4:4:4 to AYUV, no.

## Same picture as a software decoder

`trial compare` copies each decoded texture back and compares every byte with `ffmpeg -hwaccel none`.

| Clip | Size | Encoder | Frames compared | Bytes compared | Different |
| --- | --- | --- | --- | --- | --- |
| `x420` | 1920x1080 4:2:0 | x265, 4 slices, 5 references | 120 of 120 | 373,248,000 | 0 |
| `nv420` | 3840x2160 4:2:0 | NVENC, 100 Mbit/s | first 120 of 600 | 1,492,992,000 | 0 |
| `x444` | 1920x1080 4:4:4 | x265, lossless blocks allowed | 60 of 60 | 373,248,000 | 0 |
| `nv444` | 3840x2160 4:4:4 | NVENC, 100 Mbit/s | first 60 of 600 | 1,492,992,000 | 0 |
| `lines444` | 1920x1080 4:4:4 | NVENC, lines one pixel wide | 30 of 30 | 186,624,000 | 0 |
| `rgb444` | 1920x1080 4:4:4 | NVENC, from RGB | first 60 of 120 | 373,248,000 | 0 |

The comparison can fail: against another clip's pictures it found 295,987,223 different bytes. A wrong matrix or a wrong layout
in the announcement is refused.

## Right colours

`trial draw` draws three frames with the real shader into a texture and compares them, in steps of 255.

| Clip | From the exact formula: mean, worst | From the picture before encoding: mean, worst |
| --- | --- | --- |
| `lines444`, BT.709 | 0.07, 0.53 | 0.17, 2 |
| `rgb444`, BT.601 | 0.22, 0.56 | 0.50, 35 |
| `x420`, BT.709 | 0.13, 0.56 | 1.62, 255 |

The first pair judges our drawing: it is right to within rounding. The second includes what encoding lost. In 4:2:0 that is the
colour of sharp edges. Red and blue lines one pixel wide survive 4:4:4 within 2.

**NVENC writes BT.601 when it is given RGB for 4:4:4**, and its header says so. A host that does this must announce BT.601, or
convert to BT.709 itself.

## Speed at 4K

`trial speed`, 600 frames at 100 Mbit/s, decoded and drawn into a 4K texture. The time runs from handing a frame over until the
card has drawn it.

| Clip | Pace | On the card at once | A second | Median ms | 95 of 100 below ms | Worst ms (first frame) |
| --- | --- | --- | --- | --- | --- | --- |
| 4:2:0 | 60 a second | 1 | 60 | 5.6 | 12.3 | 41 |
| 4:2:0 | flat out | 1 | 261 | 3.5 | 4.9 | 50 |
| 4:2:0 | flat out | 3 | 317 | 8.9 | 10.8 | 49 |
| 4:4:4 | 60 a second | 1 | 60 | 10.8 | 15.6 | 53 |
| 4:4:4 | flat out | 1 | 165 | 5.7 | 7.6 | 53 |
| 4:4:4 | flat out | 3 | 205 | 14.4 | 14.9 | 41 |

- Handing a frame over takes 0.3 to 0.4 ms of processor time.
- The paced numbers vary. Three paced 4:2:0 runs with the final code had medians of 12.7, 4.6 and 5.6 ms. The card was shared
  and changed its clock during the runs, and which of the two matters wasn't separated.
- 4:4:4 at 60 a second leaves little room on this card: 5 of 100 frames took over 15.6 of the 16.7 ms.
- **Windows' timer matters.** Without `timeBeginPeriod(1)` a picture took about 15.5 ms instead of 3.4, in two runs of each. Our own
  `Sleep` isn't the cause: it lies in the handing over, which didn't change. What waits below us is not known. `Card.open` now
  asks for the finer timer and `Card.close` gives it back.

## The window, never shown

Written: window, swap chain with tearing allowed, drawing, pointer and the whole `ViewerSink` (`WinSink`). The trial made the
real window in the signed-in session with `visible` false.

- The swap chain opened, allows tearing, and took pictures at five sizes from 1x1 to 3840x1921.
- 4K at 60 a second, two streams of 600 frames each in the same window. 4:2:0: 570 and 583 taken by Windows, 30 and 17 replaced
  by newer ones. 4:4:4: 591 and 577 taken, 9 and 23 replaced. None broken.
- `show` took a median of 0.7 to 1.7 ms. The worst after the first frame was 44 to 55 ms, in the 4:2:0 run.
- With frame 10 left out, the 40 frames up to the next complete picture were reported `Broken`, and the rest was shown.
- Over SSH there is no desktop, and the swap chain fails there with -2005270494. That is why the task is needed.

"Taken" means that Windows accepted the picture. Nobody saw it, so this proves neither smoothness nor delay on a screen.

## Tests

`scripts/check.sh` on the Mac and `scripts\check.cmd` on the PC: check, lint and all 38 tests pass. Ours cover real NVENC and
x265 headers against ffmpeg's reading of them, references, a lost frame, starting in the middle, a picture held on the screen,
fitting and colours. Damaged frames were tried with 200 seeds of 400 frames each, and never stopped the program.

## Not tested

- The RTX 5080, and any card that isn't NVIDIA's.
- A visible window: what it looks like, tearing, dragging, resizing by hand, closing, moving between displays, full screen.
- How the drawn pointer looks. It was loaded and drawn without an error, and nobody compared it.
- A driver restart or a lost card. The code for it is there.
- Video from our own Windows or Mac host, and Apple's encoder.
- Longer than 20 seconds, so also slow leaks.

## Limits

- H.264 isn't written.
- Refused as unsupported: scaling lists, separate colour planes, and the multilayer, 3D and screen content extensions.
- Pictures are shown in decoding order, so the host must not use frames that are reordered.
- `status` only changes the window's title.
- While somebody drags the window, `poll` stays inside Windows until they let go, and the picture stands still.

## Wanted in the contracts (not changed here)

- `SinkEvent.Shown.decoded_us`, and `ready_us` of a picture: here they say when the card was given the work, not when it was
  done. Waiting for the card would cost time. Either say so in `seams` and `picture`, or ask for a real finishing time.
- `SinkEvent.Shown.shown_us`: here it is when Windows took the picture, not when it lit up.
- Say that frames come in the order they are shown.
- Say who converts RGB for 4:4:4, since NVENC's own conversion is BT.601.

## If the RTX 5080 fails

Run the two scripts there first. The way out in the design stays: NVIDIA's own decoder library.
