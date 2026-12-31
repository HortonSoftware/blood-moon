# The first stream: AI PC to MacBook

Measured on December 30, 2026, Blood 0.0.28. AI PC: RTX 2060 SUPER, desktop 3840x2160 at 60 Hz. MacBook: load average 50 to 90 from
other work. Both on the home Wi-Fi network, Tailscale direct. HEVC 4:2:0 at a fixed 40 Mbit/s unless said. The Mac decoded and
drew into a texture of 3456x2168 in memory: **no window was opened, and nobody has looked at the picture.**

**Result: it works from end to end, with 0 decode errors, and 0 packets lost in the four runs of the table. Longer runs lost many, see below. The middle delay is about 30 ms.
It isn't smooth yet: on the real desktop one frame in twenty came more than 0.7 seconds after it was shown, and the worst 1.8.**

**The stalls and losses below are explained and fixed: see [net.md](net.md).** The numbers of the first version stay below. The next part has the joined version's.

## The joined version, through the app itself

Measured on December 30, 2026, 9:53 to 10:05 PM, with `mac/app/check.sh` inside `mac/view/measure.sh`. The app found the PC in
its list, opened it and streamed, with **its window never shown**. Other agents' work kept the PC's processor at 94 to 100% in every run.
Milliseconds as median / 95% / 99% / worst.

| | Before, 150 s | Before, 150 s | Joined, 150 s | Joined, 150 s | Joined, 150 s | Joined, desktop, 60 s |
|---|---|---|---|---|---|---|
| Codec, 40 Mbit/s | 4:2:0 | 4:2:0 | 4:2:0 | 4:4:4 | 4:4:4 | 4:4:4 |
| Load of the Mac | 90 to 110 | 90 to 110 | 27 to 56 | 37 to 73 | 48 to 106 | 45 to 58 |
| Packets lost / sent | 10,714 / 301,385 (3.6%) | 35,250 / 273,604 (12.9%) | 0 / 293,504 | 109 / 276,660 (0.04%) | 0 / 282,958 | 0 / 16,642 |
| Frames given up | 143 | 268 | 0 | 0 | 0 | 0 |
| Shown there to here (compared) | 38.9 / 1630 / 2938 / 4948 | 56.2 / 3131 / 4511 / 9073 | 31.9 / 46.7 / 80 / 161 | not kept | 35.1 / 47.9 / 65 / 192 | 27.4 / 43.0 / 65 / 138 |
| Between two decoded pictures | not kept | not kept | 16.1 / 28.5 / 39 / 131 | not kept | 16.2 / 28.1 / 38 / 128 | 19.1 / 66 / 103 / 188 |
| Frames made / whole | 8961 / 8165 | 8139 / 5837 | 8964 / 8963 | 8930 / 8930 | 8960 / 8960 | 2362 / 2362 |
| Clock comparison wrong by at most (median, worst) | 4.3, 462 | 5.8, 515 | 4.4, 8.7 | 4.7, 9.0 | 4.6, 7.5 | 3.8, 5.4 |
| Decode errors | 0 | 0 | 0 | 0 | 0 | 0 |
| First picture after the first hello | not kept | not kept | 771 | 1223 | 808 | 660 |

- **"Here" isn't the same place in both.** Before, it is when the picture was drawn in memory. In the app it is when the picture was
  decoded: macOS doesn't draw into a window that is never shown and gives no times for it. Drawing took 1 to 2.4 ms in the first version.
  A real window also waits for the display. Nobody has measured that.
- The load wasn't the same either. Only one joined run reached 90 to 106, for about half a minute. **Load 200 was not tried.**
- About 60 pictures a second were decoded in the three scrolling runs. The desktop changes only when something moves on it, so its gaps
  say little.
- The app takes HEVC 4:4:4 by itself, because both computers can do it. It costs about 2 ms more in the encoder and 2 ms in the decoder.
- The host counted 0 keys and 0 moves in all runs, and pressed nothing. Of the desktop, only these counts were kept.
- After each run the PC's task, program and port were gone.

**One more run by a reviewer,** 10:16 PM, after the change to `-Stop` below: 150 s of `scroll@60` in 4:4:4 through the app, Mac at load
34 to 95, the PC's processor at 26 to 98%. Packets lost 377 of 287,843 (0.13%), 592 parts sent again, 0 frames given up, 0 decode
errors, 8961 of 8962 frames whole. Shown there to decoded here 33.5 / 44.7 / 63 / 253, between two pictures 16.3 / 27.4 / 35 / 211. So
the loss isn't always zero, but it was made good each time.

# The first version

## Numbers

Milliseconds as median / 95% / 99% / worst.

| | Scrolling test picture, 20 s | The same, 50 s | Real desktop, 60 s | HEVC 4:4:4 test card, 80 Mbit/s, 10 s |
|---|---|---|---|---|
| Frames whole / drawn | 1102 / 1101 | 2967 / 2960 | 2700 / 2698 | 556 / 553 |
| Drawn a second | 60.8 | 60.1 | 45.6 (repeats included, see below) | 61.2 |
| Shown to encoded (PC's clock) | 6.3 / 11.0 / 12.5 / 30.6 | 5.9 / 9.4 / 11.4 / 24.1 | 8.2 / 13.8 / 17.0 / 27.7 | 11.5 / 17.6 / 18.6 / 34.8 |
| Encoded to last part sent (PC's clock) | 1.4 / 2.9 / 11.6 / 46.4 | 1.4 / 2.0 / 5.9 / 57.7 | 0.3 / 0.4 / 0.4 / 14.2 | 0.1 / 0.2 / 0.3 / 0.5 |
| Encoded to whole on the Mac (compared) | 19.3 / 29.8 / 91.0 / 217 | 17.0 / 113 / 227 / 283 | 15.6 / 678 / 1514 / 1767 | 7.6 / 187 / 266 / 280 |
| Whole to decoded (Mac's clock) | 2.9 / 4.5 / 6.6 / 138 | 3.6 / 27.0 / 49.8 / 173 | 3.6 / 15.5 / 33.9 / 373 | 5.8 / 29.7 / 46.0 / 251 |
| Decoded to drawn (Mac's clock) | 1.0 / 2.6 / 3.4 / 15.6 | 2.4 / 13.0 / 24.2 / 44.8 | 1.4 / 6.0 / 18.0 / 272 | 2.3 / 13.9 / 25.1 / 35.3 |
| **Shown there to drawn here (compared)** | **30.0 / 41.9 / 106 / 270** | **32.1 / 141 / 254 / 312** | **31.2 / 712 / 1547 / 1796** | **34.5 / 227 / 297 / 339** |
| Clock comparison wrong by at most (median, worst) | 3.8, 7.2 | 3.1, 5.8 | 5.1, 7.1 | 2.7, 4.4 |
| Bytes in a frame, median / largest | 36,982 / 307,868 | 37,194 / 307,867 | 6,514 / 82,803 | 215 / 13,969 |
| Packets sent / lost | 37,100 / 0 | 101,669 / 0 | 18,375 / 0 | not kept |
| Parts sent again | 97 | 3565 | 126 | not kept |

"Drawn" is when the Mac's card had finished. A real window adds the wait for the display.

**What the rows don't say.** After a change the PC encodes the same picture up to 12 more times to sharpen it, and these repeats
count as frames in every row. So 45.6 a second isn't how often the desktop changed, and the delays mix new pictures with repeats,
whose "shown" is when the repeat began. The host's report counts the repeats, but that count wasn't kept for these runs.
"Whole on the Mac" is stamped when the viewer's loop gets to the frame. If the loop is still decoding earlier ones, that wait is in
"encoded to whole", so the row isn't the network alone.

**How the clocks were compared.** They weren't set to each other. The viewer pings four times a second and takes the
quickest of the last 16 round trips: the PC's time is assumed to be in its middle. The comparison can't be wrong by more than half
of that round trip, which is the row above. Rows marked "compared" depend on it; the others use one clock.

## The stalls

No packet was lost, so the pictures waited somewhere. What is known:

- A plain ping to the PC, during the 50 second run, had median 10, 95% 76 and worst 296 ms, and 13 of 560 over 100 ms. To the
  router at the same time the worst was 75. Without a stream the worst to the PC was 61.
- In a later 35 second run at load 90 the viewer's own loop once stood still for 334 ms, 329 of it in one call to VideoToolbox. Its
  thread already had the highest class for work that a person waits for. After such a stop the waiting frames must all be decoded.
- So both the way to the PC and the busy Mac take part. The 1.8 seconds in the desktop run weren't explained: that run was
  before the loop's own time was measured. A quiet Mac and a cable were not tried.

**Resends were needless.** All packets came, only late, yet up to 3.5% of parts were sent again. The session asks for a missing part
sooner than this network's delays allow.

## Longer runs lose packets

The table's runs were short and lost nothing. Two later runs of the scrolling test picture, 150 s each at 40 Mbit/s with the Mac at
load 90 to 110, did not go as well:

| | First | Second |
|---|---|---|
| Packets sent / lost | 301,385 / 10,714 (3.6%) | 273,604 / 35,250 (12.9%) |
| Frames made / whole / given up | 8961 / 8165 / 143 | 8139 / 5837 / 268 |
| Shown there to drawn here (compared) | 38.9 / 1630 / 2938 / 4948 | 56.2 / 3131 / 4511 / 9073 |
| Clock comparison wrong by at most (median, worst) | 4.3, 462 | 5.8, 515 |
| Decode errors | 0 | 0 |

A ping from the Mac to the router during the second run lost 0 of 280 and took 55 ms at worst. That points away from the Mac's own
Wi-Fi, but the cause isn't known. The rate stays at its fixed 40 Mbit/s whatever the way can carry.

Memory in the second run, five looks over about two minutes: the viewer 230 to 232 MB. The host's private memory went from 547 to
557 MB, most of it at the start, with 590 to 604 handles. That is no proof that the host never leaks.

## Also tried

- **A program on the PC itself** sent a true hello to the host's address three times: no answer, noted as `ThisComputer`. Nothing
  listens on 127.0.0.1.
- **Taking over:** a viewer was killed with SIGKILL, a new one came at once, was let in, and had its first picture after 1.1 seconds.
  Both ran on this Mac, so it isn't a second *device*.
- **Reconnect:** our viewer was stopped for 4 seconds. It noticed, came back into the same session, and went on with a complete
  picture. The held test key was let go on the PC.
- **Input up to the last step:** number pad 7, Shift, A, a click, right arrow and a held B arrived and became the right Windows
  codes (`vk103`, `scan42`, `scan30`, button, `scan77` extended, `scan48`). They were counted and thrown away. **Nothing was
  injected: `SendInput` isn't even in the program.**
- **The window's whole path** with a window that is never shown: 567 frames, no errors. macOS gives no display times for it.
- **Made-up bytes without a card,** 15 s: 899 of 899 frames, 11.3 / 23.5 / 48.4 / 78.8 ms from sent to whole.

## The PC

Windows let the packets in without a new rule: a rule for the PC's Tailscale address was there already. No firewall rule was
added. Windows logged no "blocked program" event for ours. The host listened on the Tailscale address only, on UDP 24870. After each run its task,
rule and process were checked to be gone. Sunshine wasn't touched, and nobody checked whether it was streaming.
Of the desktop, only the counts above were ever written.

## Commands

```sh
scripts/build-share.sh                              # copy and build the host's program on the PC
mac/view/try.sh count pattern 15                    # network and session only
mac/view/try.sh offscreen scroll@60 20              # test picture
mac/view/try.sh offscreen desktop 60                # the real desktop, nothing kept
mac/view/try.sh window desktop 300                  # SHOWS A WINDOW. Not run yet
mac/view/measure.sh NAME app scroll@60 150          # through the app itself, never shown. hevc420 at the end allows only that
mac/view/measure.sh NAME app desktop 60
```

## The viewer's settings on the real encoder, December 31

`WISHES=high+medium+low+20/30/1440/hevc420+20/60/0/h264 mac/view/try.sh offscreen scroll@60 40`, one session, 4K screen: each wish was
announced 0.7 to 0.9 s after it was made, with a complete picture, the asked codec, rate, lines and bitrate. 1,937 pictures, 0 decode errors.
30 a second came as 30 in every whole second. A test card at 1080 lines and text at 1440 were looked at: straight edges, right colours.

Low (8 Mbit/s, 1080 lines, HEVC 4:2:0), 60 s of scrolling text on the same Wi-Fi: 59.9 pictures a second, 0 lost packets, 49 MB,
21 ms from there to here in the middle and 35 ms for 95 of 100.
