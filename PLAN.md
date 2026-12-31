# Plan

The design is `DESIGN.md` in the folder of the study (`STUDY` in `local.env`); its section 16 has the milestones. This file says where
they stand. **done** was run and passed. **unproven** is written but not shown to work as the design asks. **missing** isn't written.

## Milestone 1a: the picture and the keys

State on December 30, 2026. Numbers: [docs/proofs/stream.md](docs/proofs/stream.md), and
[docs/proofs/net.md](docs/proofs/net.md) for loss and stalls.

| Item | State | What is so |
|---|---|---|
| Open the app, see the AI PC, click it | **unproven** | The app found and opened the PC in a window that is never shown. Nobody has clicked. See [docs/proofs/app.md](docs/proofs/app.md) |
| No PIN: who may come in | **done** | Tailscale says who calls. The Mac was let in, a program on the PC was not |
| HEVC 4:2:0 | **done** offscreen | 4K at 60 a second, 0 decode errors. The bitrate goes down when the connection carries less |
| In a window | **unproven** | Ran with a window that is never shown. Nobody has seen it |
| Full screen | **unproven** | In the app, with a strip at the top edge. Compile-checked and drawn as a picture only |
| Smooth | **unproven** on a very busy Mac | At load under 30: 60 new pictures a second for 150 s. The stalls came from decoding on the network's thread, fixed. At load 200 an earlier version decoded only 13 to 26 a second |
| Keys, number pad, buttons, scrolling: Mac to host | **unproven** | Made-up keys arrived as the right Windows codes. `try.sh control` sends the real keyboard and mouse, but is only compile-checked |
| Keys, number pad, buttons, scrolling: into Windows | **unproven** | `win/input` is built and tested up to the call of `SendInput`, which has never been made. Off unless `share` gets `--inject`. [docs/proofs/input.md](docs/proofs/input.md) |
| Pointer drawn by the viewer | **unproven** | Built and tested with made-up images. Nobody has seen it over the real desktop |
| Lost packets sent again | **done** | Real losses, and losses made on purpose, up to 60 ms of each second without a missed second |
| Automatic reconnect | **done** for a silent viewer | A 4 second stop came back into the same session |
| One viewer at a time | **done** | A new viewer took over from a killed one |
| Supervisor and worker as two processes | **done** | `win/host`. A killed or frozen worker comes back; the real screen was streamed for 24 seconds this way |
| Installed under Program Files, own firewall rule | **unproven** | `win/setup`, tried in a scratch folder only. The rule and the task were never made |
| Block a device, also while it watches | **done** | Sent away 0.24 seconds after the command. A command, no button yet |
| Waits for its Tailscale address and listens again | **unproven** on Windows | Works in simulation. Tailscale was never stopped |
| Message when the PC is locked | **missing** | Comes with the lock screen |

The design's checks:

| | Check | State |
|---|---|---|
| 1 | Number pad types 0 to 9 in Notepad with Num Lock off | **unproven**. `win/typeproof/run.ps1 -Type` is ready for an agreed time |
| 2 | Back after sleep and after a Tailscale restart, no key stuck | **unproven**. Only the 4 second stop was tried; its held key was let go |
| 3 | The work Mac and a program on the PC are refused | Program: **done**. Work Mac: **unproven**, only the rule's tests |
| 4 | A second device takes over | **unproven**. A second copy of the app on the same Mac did, and the first one said so |
| 5 | One hour with the meter, Sunshine installed | **unproven**. The longest run was 150 seconds. The meter is done |
| 6 | Its owner uses it for real work | **missing** |

### Next

1. Watch the live picture once: `mac/view/try.sh window desktop 300`, at a time the person at that Mac agrees to.
2. Open the app once and click: `mac/app/open.sh look`. It only looks, at a time the person at that Mac agrees to.
3. The 150 second run once more when the Mac is at load 200, and one with a cable.
4. The number pad in Notepad, then `mac/app/open.sh control`, both at an agreed time.
5. Checks 1 to 5.

## Later

Milestone 1b and on: as in the design. Nothing is started, except that HEVC 4:4:4 also ran end to end (10 seconds), and the
Windows viewer's decoder and window are built (see `docs/proofs/windecode.md`).

Two C files under `docs/design-time` and `win/decode/design-time` printed numbers from system headers once. They aren't part of the product.
