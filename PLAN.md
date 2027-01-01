# Plan

The design is `DESIGN.md` in the folder of the study (`STUDY` in `local.env`); its section 16 has the milestones. This file says where
they stand. **done** was run and passed. **unproven** is written but not shown to work as the design asks. **missing** isn't written.

## Version 0.1.0

State on December 31, 2026. Its owner used the app with picture, mouse and keyboard, through `win/share`, and called it good. After that came picture settings, a window that
fills at every size, a top that works like a title bar, one setup file for Windows and the release files. What was tried with those very
files: [docs/proofs/release.md](docs/proofs/release.md). They are built, and published by hand: [docs/RELEASING.md](docs/RELEASING.md).

## Version 0.4.1

Built on January 1, 2027: 0.4.0 with Blood 0.0.30 instead of 0.0.28, and nothing new to see. What was tried and what wasn't is in
[docs/release-notes/0.4.1.md](docs/release-notes/0.4.1.md). **Unproven** with these programs: everything that the tables below call done by use or by trial.

## Version 0.4.0

Published on January 1, 2027: the app's window on Windows, and a switch between the screens of a PC that has several. What was tried: [docs/proofs/winapp.md](docs/proofs/winapp.md),
[docs/proofs/winview.md](docs/proofs/winview.md) and, for the Mac, [docs/proofs/app.md](docs/proofs/app.md). The texts are in [docs/release-notes/0.4.0.md](docs/release-notes/0.4.0.md).

| Item | State | What is so |
|---|---|---|
| The window on Windows: list, sharing switch, settings, updates | **done** in the virtual machine | By real clicks and keys there. A found update was only drawn |
| Seeing and using a PC from Windows | **done** in two halves | Keys, mouse, focus and full screen in the virtual machine, with a stand-in for the decoder. Real pictures on one NVIDIA card, off screen. **Unproven** between two real PCs, and for how it feels |
| A card without 4:4:4 | **done** in the virtual machine | It goes on in 4:2:0 by itself. **Unproven** with a real card of that kind |
| AMD and Intel cards | **unproven** | There is none here |
| A graphics card that is lost while the picture stands still | **unproven** | A test replaces the card by hand; a real loss was never tried |
| Several screens | **done** in simulation and with made-up screens | **Unproven** with a real PC that has two |
| Setup: for viewing only, over 0.2.0 and 0.3.0, back after a failure | **done** in the virtual machine | |

## Version 0.3.0

Built, not published: the lock screen, the sign-in screen and Windows' administrator questions. The design, and what a virtual machine showed of it:
[docs/LOCKSCREEN.md](docs/LOCKSCREEN.md). The texts are in [docs/release-notes/0.3.0.md](docs/release-notes/0.3.0.md) and say what has to be true before it is published.

Tried from end to end in a virtual machine, with stand-ins for Tailscale and NVIDIA's encoder. **Unproven**, and the first things to try on the real PC: the encoder at the lock
screen, the sign-in screen and an administrator's question; Tailscale before anybody signs in; the Mac app against this host.

| The Mac's side and what both share | State | What is so |
|---|---|---|
| One session from the lock screen to the desktop | **done** in simulation | With programs of 0.1.0, 0.2.0 and 0.3.0 on either side, over a good and a bad network. **done** with the real host in the virtual machine. **Unproven** with a real PC |
| No old picture after a break | **done** offscreen | The last picture stays dark until a newer one is drawn, for 3 seconds at most |
| Characters of a password | **done** in tables | Every character of an American keyboard, small, with Shift and with Caps Lock; the number pad; the usual ones of a German keyboard with AltGr. Capitals, symbols and number pad digits signed in at the virtual machine's sign-in and lock screens, American layout only |
| European Mac keyboards | **done** in tests | macOS exchanges the codes of two keys there, so `<` and `^` were wrong before. Never tried on such a keyboard |
| Caps Lock | **done** in tests | Told when the picture gets the keys, with the next key when it changed unseen, and again whenever another desktop is there. A password was right in the virtual machine with Caps Lock on beforehand |
| An update that fails or is interrupted goes back | **done** | In the virtual machine: see [docs/LOCKSCREEN.md](docs/LOCKSCREEN.md), section 7 |
| Back after the PC restarts | **done** in simulation | The app tries for 5 minutes. The PC no longer says goodbye when Windows shuts down or an update runs. **Unproven** with the app itself |

## Version 0.2.0

Published on December 31, 2026. Add a computer, remove one from the list, and check for updates, on both computers. What was tried:
[docs/proofs/app.md](docs/proofs/app.md). The texts are in [docs/release-notes/0.2.0.md](docs/release-notes/0.2.0.md).

## Milestone 1a: the picture and the keys

State on December 31, 2026. Numbers: [docs/proofs/stream.md](docs/proofs/stream.md), and
[docs/proofs/net.md](docs/proofs/net.md) for loss and stalls.

| Item | State | What is so |
|---|---|---|
| Open the app, see the AI PC, click it | **done** | Its owner did. The packaged app also found and opened the installed host by itself, unseen |
| No PIN: who may come in | **done** | Tailscale says who calls. The Mac was let in, a program on the PC was not |
| HEVC 4:2:0, and 4:4:4 | **done** offscreen | 4K at 60 a second, 0 decode errors. The app takes 4:4:4 when both computers can. The bitrate goes down when the connection carries less |
| Low, Medium, High, and each number | **done** | Changed eight times in one session with the installed host: codec, size, rate and bitrate followed within 0.5 s, 0 decode errors |
| In a window | **done** | Its owner used it. Resizing and the double click on the top are new since then, and tested without a visible window only |
| Full screen | **unproven** | In the app, with a strip at the top edge. Compile-checked and drawn as a picture only |
| Smooth | **unproven** on a very busy Mac | The packaged app, 150 s of the scrolling test picture in 4:4:4 at load 5 to 14: 0 of 286,709 packets lost, 59.99 pictures a second, 29 ms in the middle, worst 0.16 s. Earlier at load 27 to 106: 0, 0 and 109 lost of about 280,000. Never tried at load 200 |
| Keys, buttons, pointer: Mac to host | **done** by use | Its owner used keyboard and mouse. The number pad, Command as the Windows key and held keys were not looked at one by one |
| Keys, buttons, pointer: into Windows | **done** by use, number pad **unproven** | Through `win/share`. The installed host has the same code and never pressed a key so far. [docs/proofs/input.md](docs/proofs/input.md) |
| Pointer drawn by the viewer | **done** by use | No defect was reported. Not measured |
| Lost packets sent again | **done** | Real losses, and losses made on purpose, up to 60 ms of each second without a missed second |
| Automatic reconnect | **done** | A 4 second stop, and an installed worker that was ended while a viewer watched: the same session went on after 4.6 s |
| One viewer at a time | **done** | A new viewer took over from a killed one |
| Supervisor and worker as two processes | **done**, its real keys unproven | `win/host`. A killed or frozen worker comes back, and the supervisor lets go of the key that it held. A killed supervisor is back within a minute. It uses the same hands as `win/share`; as tests press nothing, it never pressed a real key |
| Icon next to the clock | **done**, never clicked | Who is connected, on and off, quit. Its choices were sent as messages |
| Installed under Program Files, own firewall rule | **done** | For real on the AI PC: installed, removed, installed again, and once more over the running one. The rule is for our program, UDP 24870, Tailscale addresses on both sides. **Unproven:** Windows' question for an administrator, a real sign-in |
| Block a device, also while it watches | **done** | Sent away 0.24 seconds after the command. A command, no button yet |
| Waits for its Tailscale address and listens again | **unproven** on Windows | Works in simulation. Tailscale was never stopped |
| Message when the PC is locked | not needed | The lock screen itself is shown. See version 0.3.0 |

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

1. Its owner uses the installed host from the packaged app: keys, the double click on the top, the settings, the icon next to the clock.
2. Sign out of Windows and in again: the host has to be there.
3. The number pad in Notepad, at an agreed time.
4. The 150 second run once more when the Mac is at load 200, and one with a cable.
5. Checks 1 to 5.

## Later

Milestone 1b and on: as in the design. Nothing is started, except that sharing a Mac is under way ([docs/MACHOST.md](docs/MACHOST.md): the first round is built, no Mac has been shared), and that HEVC 4:4:4 also runs end to end, and the
Windows viewer's decoder and window are built (see `docs/proofs/windecode.md`).

Two C files under `docs/design-time` and `win/decode/design-time` printed numbers from system headers once, and `docs/design-time/apple_clip.m` compresses a made-up picture on a Mac.
`mac_trial.m`, `mac_trial.sh` and [MAC-TRIAL.md](docs/design-time/MAC-TRIAL.md) beside it are for one sitting of a Mac's owner, which answers the open questions of [docs/MACHOST.md](docs/MACHOST.md); it hasn't been held. None of them is part of the product.
