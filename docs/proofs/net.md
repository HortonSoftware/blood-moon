# Where packets and pictures got lost, and what was done

Measured on December 30, 2026, Blood 0.0.28, with the computers of [stream.md](stream.md). Both are on the same Wi-Fi access point.
Other agents' work kept both busy, and their load is beside each number: "load" is the Mac's one-minute average on 18 cores, and the PC's
processor was between 30 and 100% busy. Everything was drawn into memory. No window was opened.

**The cause: the Mac threw the packets away, not the network.** One thread received packets and waited for the decoder. On a busy
Mac one call to VideoToolbox took up to a third of a second and the thread got through only about 24 frames a second, so the socket's
4 MB filled up. **Now a thread of its own decodes. Since then the Mac dropped nothing in any run where that was counted.**

## Counted at each point

The old program, scrolling test picture, 40 Mbit/s, 150 s:

| | Run 1, load 233 to 265 | Run 2, load 251 to 276 |
|---|---|---|
| Packets that Windows refused | 0 | 0 |
| Out of Tailscale on the PC / into Tailscale on the Mac | 318,936 / 318,934 | 317,032 / 317,026 |
| Dropped by macOS because a socket's buffer was full | 95,159 | 102,293 |
| Lost, by the viewer's count | 93,281 of 311,614 (29.9%) | 98,913 of 305,476 (32.4%) |
| PC: encoded to last part sent, 95%, worst | 6.8, 48 ms | not kept |
| New pictures drawn a second | 23.8 | 27.2 |
| Shown there to drawn here, median / 95% / worst | 2.0 / 4.4 / 6.3 s | 0.5 / 5.8 / 14.2 s |

So the network lost 2 and 6 packets of about 318,000, and the PC sent evenly and refused nothing. macOS counts dropped packets for all
programs together, which is why it has a few more than the viewer.

**Tailscale** was direct in every run, over the home network. At most 4 packets in a run went over a relay.

**Plain UDP** between the same computers (`mac/plain`, `win/plain`): packets of 1200 bytes, numbered, sent every millisecond, with
macOS's own time of arrival. No run lost a packet, at 20, 40 and 80 Mbit/s for 30 s and at 40 Mbit/s for 150 s, load 193 to 228.

| 40 Mbit/s through Tailscale, 150 s | Highest ordinary class | Real-time thread |
|---|---|---|
| On the way, beyond the quickest: median / 95% / 99% / worst | 8.6 / 32 / 86 / 320 ms | 7.9 / 47 / 82 / 124 ms |
| From macOS to the program: median / 95% / 99% / worst | 0.7 / 30 / 434 / 599 ms | 0.03 / 0.1 / 0.3 / 1.0 ms |

- The second row is the Mac letting the thread wait. A real-time thread doesn't wait, and it costs little when each round is short.
- Past Tailscale, straight over the home network, it was the same: 0 lost, median 6.2, 95% 20, worst 93 ms (30 s).
- At 80 Mbit/s nothing was lost, but the way took 109 ms at 95%. At 20 it took 21.
- Sent in bunches every 16 ms instead of every one, the median rose from about 8 to 13 ms. So the present even sending stays.

## What was changed

| Change | Where |
|---|---|
| Decoding and drawing on their own real-time thread. VideoToolbox works on several frames at once | `mac/show/worker.blood`, `mac/decode` |
| The network's thread is real-time too | `mac/threads`, `mac/view` |
| When the decoder can't catch up within 150 ms, what waits is dropped and the host builds on the last good picture | `pkg/queue` |
| Asks for a missing part only when something later came, or after 100 ms of silence. The old rule asked for parts that were only late | `pkg/session/picture_in.blood` |
| The bitrate goes down when a queue stands on the way or loss goes on, and slowly up again. Never above the set rate or below 3 Mbit/s | `pkg/session/rate.blood` |
| The encoder pauses while more than 150 ms of picture waits to be sent, and goes on with the newest picture | `HostSource.hold` |
| After a loss NVENC builds on an older picture that the viewer has, when that is at most 15 frames old | `win/encode` |
| The meter counts a picture that is sent again unchanged separately, and "network" ends before the decoder's queue | `apps/view` |

**Not changed:** the socket's buffer, since nothing overflows any more, and the PC's sending.

## Before and after

Scrolling test picture, HEVC 4:2:0, 40 Mbit/s, 150 s each, taken in turns on the same evening. "Before" is the old program, kept.
Milliseconds.

| | Before | Before | Before | After | After |
|---|---|---|---|---|---|
| Load of the Mac | 13 to 24 | 8 to 16 | 6 to 12 | 7 to 13 | 6 to 27 |
| Packets lost / sent | 12 / 291,428 | 375 / 285,409 | 56 / 296,782 | 0 / 277,730 | 107 / 278,206 |
| Dropped by macOS for full buffers | 0 | 0 | 0 | 0 | 0 |
| Times asked / parts sent again | 213 / 3198 | 154 / 2227 | 159 / 3124 | 1 / 6 | 9 / 186 |
| Frames given up | 29 | 1 | 0 | 0 | 0 |
| New pictures drawn a second | 59.9 | 60.0 | 60.1 | 60.0 | 60.0 |
| Longest time between two pictures | 555 | 328 | 116 | 129 | 103 |
| Encoded to whole, median / 95% / 99% / worst | 20 / 35 / 56 / 113 | 19 / 32 / 49 / 124 | 18 / 31 / 52 / 155 | 19 / 30 / 47 / 136 | 19 / 33 / 53 / 109 |
| Shown there to drawn here, median / 95% / 99% / worst | 31 / 47 / 67 / 149 | 37 / 52 / 68 / 171 | 28 / 41 / 61 / 183 | 29 / 42 / 59 / 154 | 29 / 43 / 63 / 132 |
| Decode errors | 0 | 0 | 0 | 0 | 0 |

Two more runs of an almost finished version gave the same: 0 and 191 packets lost, 60.0 a second, longest gaps 85 and 156 ms. The packets that are
still lost are lost on the way: Tailscale on the PC sent that many more than Tailscale on the Mac got.

**On a Mac that isn't overloaded the old program was already nearly as good.** There the gain is fewer needless repeats, no frames
given up and no long gaps. The large difference belongs to the overloaded Mac.

The real desktop, 60 s, load about 22: 46.9 new pictures a second and 4 repeats, 23 / 41 / 60 / 144 ms from shown to drawn, 0 of 18,834
packets lost. It changes only as often as something moves on it. The first version had 31 / 712 / 1547 / 1796 ms there, at load 50 to 90.

HEVC 4:4:4 at 80 Mbit/s (test card) and H.264 (scrolling, with 60 ms of loss each second), 12 s each: 60.3 a second, 0 decode errors.

**What is not shown:** the two high-load runs before the change have no equal after it, because the load had fallen from about 250 to under
30 by the time the change was finished, and it wasn't made artificially. What there is: an unfinished version ran for 20 and 25 s at load 210 to 230.
It lost 0 of 86,680 and 0 of 120,627 packets. But **that busy a Mac still couldn't decode 60 pictures a second**: 26 and 13 new
ones a second came out. The rule for dropping was made milder after that and has not been tried at such a load.

## Bad networks, live

Packets were thrown away on the Mac on purpose (`LOSE`), all of them for some milliseconds of each second. 40 Mbit/s, load 15 to 45.

| Lost each second | New pictures a second | Between two pictures, 99% | Decode errors |
|---|---|---|---|
| 60 ms (20 s) | 60.3 | 107 ms | 0 |
| 130 ms (30 s) | 55.7 | 182 ms | 0 |
| 170 ms (30 s) | 56.1 | 225 ms | 0 |
| 230 ms (30 s) | 50.5 | 314 ms | 0 |

Nearly all of it is repaired by sending parts again. **Building on an older picture happened only 1 and 2 times** in the last two rows, and a
complete picture was needed 3 and 11 times, because so long a gap is more than 15 frames. It decoded without errors each time. For
scrolling content it saves little: the picture has moved so far that the frame is as large as a complete one.

**Too high a rate.** The noisiest test picture at 200 Mbit/s is more than this Wi-Fi carries. Left at 200 it lost half of all packets and
showed 3 pictures a second. With the rate following, it was at 60 a second after 3 seconds, at 61 to 76 Mbit/s: 57.3 a second over the
minute, 3.8% lost, most of it at the start. The median from shown to drawn was 53 ms and 95% 263 ms, so the queue it keeps is long.

**A lower rate** isn't needed for smoothness here: 20 Mbit/s gave 60.2 pictures a second and 28 ms, like 40.

## What failed on the way

- The first rate control never reacted at 200 Mbit/s, though its tests passed. A report covers 512 packets and came too rarely, and the
  host had forgotten packets before the answer came. Both are fixed, and a test covers them.
- The first rule for pausing (at 60 ms) made scrolling worse: 17 pictures a second at 20 Mbit/s. After a pause the next frame is large, which
  caused the next pause. Hence 150 ms. Below roughly 10 Mbit/s 4K scrolling may still end in that circle. Not tried.
- Lowering the rate on any loss sent it to 3 Mbit/s for short disturbances that a lower rate doesn't help. Now it takes a queue as well, or
  more than a second of loss.
- `try.sh` started the viewer although our host couldn't start, because another checkout was using the port. Twice it was let in by that
  checkout's host and may have pushed out its viewer. It got its picture and drew it in memory only. The script now stops instead.

## Untested

- The finished version on a Mac at load 200 or more. A cable. A relayed connection. A far one. More than 150 seconds.
- A window on the screen: the new thread draws into a window's layer in the same way, but that was only compiled.
- Whether the "between" spread that is left comes from the Wi-Fi. At its worst a ping to the PC took 96 to 305 ms in
  each run, and to the router 35 to 286.
- H.264 always recovers with a complete picture.

## Commands

```sh
scripts/build-share.sh
mac/view/measure.sh keep NAME                              # keep the programs built last on both computers
KEPT=NAME mac/view/measure.sh RUN offscreen scroll@60 150  # with counts around it, into out/runs/RUN.txt
LOSE=60 mac/view/try.sh offscreen scroll@60 20             # lose everything for 60 ms of each second
mac/view/try.sh offscreen shuffle@60 60 hevc420 200        # more than the Wi-Fi carries
mac/plain/try.sh tailscale 40 150 1200 1000 real           # plain UDP: rate, seconds, length, burst in us, class or real
```
