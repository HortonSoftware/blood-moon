# Plan

The design is `DESIGN.md` in the folder of the study (`STUDY` in `local.env`); its section 16 has the milestones. This file says where
they stand. Since the tables below were written, the owner used the app with picture, mouse and keyboard and called it good; the numbers and
single checks below were not repeated then. For 0.1.0 the app has picture settings, fills its window at every size, and its top works like a title bar: [docs/proofs/app.md](docs/proofs/app.md). The release is in work.
**done** was run and passed. **unproven** is written but not shown to work as the design asks. **missing** isn't written.

## Milestone 1a: the picture and the keys

State on December 30, 2026. Numbers: [docs/proofs/stream.md](docs/proofs/stream.md), and
[docs/proofs/net.md](docs/proofs/net.md) for loss and stalls.

| Item | State | What is so |
|---|---|---|
| Open the app, see the AI PC, click it | **unproven** | The app found and opened the PC in a window that is never shown. Nobody has clicked. See [docs/proofs/app.md](docs/proofs/app.md) |
| No PIN: who may come in | **done** | Tailscale says who calls. The Mac was let in, a program on the PC was not |
| HEVC 4:2:0, and 4:4:4 | **done** offscreen | 4K at 60 a second, 0 decode errors. The app takes 4:4:4 when both computers can. The bitrate goes down when the connection carries less |
| In a window | **unproven** | Ran with a window that is never shown. Nobody has seen it |
| Full screen | **unproven** | In the app, with a strip at the top edge. Compile-checked and drawn as a picture only |
| Smooth | **unproven** on a very busy Mac | Through the app, 150 s at load 27 to 106: 0, 0 and 109 packets lost of about 280,000, about 60 pictures a second, 32 to 35 ms, worst 0.19 s. Before: up to 12.9% lost, worst 9.1 s. Never tried at load 200 |
| Keys, number pad, buttons, scrolling: Mac to host | **unproven** | Made-up keys arrived as the right Windows codes. `mac/app/open.sh control` sends the real keyboard and mouse, but was never run |
| Keys, number pad, buttons, scrolling: into Windows | **unproven** | `win/input` is built and tested up to the call of `SendInput`, which has never been made. Off unless `share` gets `--inject`. [docs/proofs/input.md](docs/proofs/input.md) |
| Pointer drawn by the viewer | **unproven** | Built and tested with made-up images. Nobody has seen it over the real desktop |
| Lost packets sent again | **done** | Real losses, and losses made on purpose, up to 60 ms of each second without a missed second |
| Automatic reconnect | **done** for a silent viewer | A 4 second stop came back into the same session |
| One viewer at a time | **done** | A new viewer took over from a killed one |
| Supervisor and worker as two processes | **done**, its real keys unproven | `win/host`. A killed or frozen worker comes back, and the supervisor lets go of the key that it held. A killed supervisor is back within a minute. It uses the same hands as `win/share`; as tests press nothing, it never pressed a real key |
| Icon next to the clock | **done**, never clicked | Who is connected, on and off, quit. Its choices were sent as messages |
| Installed under Program Files, own firewall rule | **unproven** | `win/setup`, one file. Files, shortcut, update and removal were tried in a scratch folder, the task under another name. The rule, the entry in Installed apps and Windows' question for an administrator were never made |
| Block a device, also while it watches | **done** | Sent away 0.24 seconds after the command. A command, no button yet |
| Waits for its Tailscale address and listens again | **unproven** on Windows | Works in simulation. Tailscale was never stopped |
| Message when the PC is locked | **missing** | Comes with the lock screen |

The design's checks:

| | Check | State |
|---|---|---|
| 1 | Number pad types 0 to 9 in Notepad with Num Lock off | **unproven**. `win/typeproof/run.ps1 -Type` is ready for an agreed time |
| 2 | Back after sleep and after a Tailscale restart, no key stuck | **unproven**. Only the 4 second stop was tried; its held key was let go |
| 3 | Another user's Mac and a program on the PC are refused | Program: **done**. That Mac: **unproven**, only the rule's tests |
| 4 | A second device takes over | **unproven**. A second copy of the app on the same Mac did, and the first one said so |
| 5 | One hour with the meter, Sunshine installed | **unproven**. The longest run was 150 seconds. The meter is done |
| 6 | Its owner uses it for real work | **missing** |

### Next

1. See it: `mac/app/open.sh look`, at a time the person at that Mac agrees to. It opens the app, and only looks.
2. Install `out\bloodmoon-setup.exe` for real once, sign out and in, and remove it.
3. The 150 second run once more when the Mac is at load 200, and one with a cable.
4. The number pad in Notepad, then `mac/app/open.sh control`, both at an agreed time.
5. Checks 1 to 5.

## Later

Milestone 1b and on: as in the design. Nothing is started, except that HEVC 4:4:4 also runs end to end, and the
Windows viewer's decoder and window are built (see `docs/proofs/windecode.md`).

Two C files under `docs/design-time` and `win/decode/design-time` printed numbers from system headers once. They aren't part of the product.
