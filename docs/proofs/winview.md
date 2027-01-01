# Seeing and using another PC from Windows

Tried on December 31, 2026 with Blood 0.0.28, in two places:

- **The AI PC** (Windows 11, RTX 2060 SUPER, one screen at 200 %): real encoder and real decoder, the app's own drawing and `win/view` unchanged, over loopback. Its window lay 20,000
  pixels left of the screen, without a button in the taskbar and without the focus. The window in front before was still in front after every run.
- **The test machine** BloodMoon-Test (Hyper-V, Windows 11 evaluation, 1920 by 1080 at 100 %): visible window, and keys and mouse pressed from outside by Hyper-V, as a keyboard would. It has no
  video decoder, so a stand-in draws the number of each frame (`win/viewtrial/vm`). Everything after the decoder is the real thing. The host there writes down what it is told to press.

## How to run it

```sh
scripts/to-windows.sh 'call scripts\env.cmd && blood build bloodmoon.win.viewtrial.main -o out\viewtrial.exe'
win/viewtrial/vm.sh          # the build for the test machine, in src\BRANCH-vm\out
```

```bat
powershell -NoProfile -ExecutionPolicy Bypass -File win\viewtrial\desk.ps1 out\fonts out\viewtrial 127.0.0.2 "app open;wait 4000;app shot first;host locked;wait 2500;app shot locked;app quit"
```

In the test machine: `viewtrial host 100.64.0.2 FOLDER 7000`, `viewtrial show FONTS FOLDER 100.64.0.2`, and `win\viewtrial\vm-hands.ps1` from outside. Orders go into `do.txt` and `host-do.txt`.

## What came out

| What | Where | Result |
|---|---|---|
| Connect, 4:4:4 at 3840 by 2160, 60 a second | AI PC | Picture 0.7 to 0.9 s after "open". Colours of the test card are right by eye |
| 4:2:0 chosen while connected | AI PC | The picture changes 0.2 to 0.7 s later. It doesn't go black |
| Hosts 0.1.0, 0.2.0 and 0.3.0 | AI PC | `win/share` built from `v0.1.0`, `v0.2.0` and `dba699d`, with only its address and its question to Tailscale replaced. 4:4:4 and 4:2:0 each; the pictures of all three are the same, byte for byte |
| Another size of the window, settings over the picture | AI PC | Right |
| Another person at the host ("locked" from the host) | AI PC | Dimmed, "Someone else is using it", and clear again when it ends |
| The host ends without a word, and starts again 6 s later | AI PC | "Reconnecting" over the dimmed picture, then live again by itself |
| Nobody answers | AI PC | "No answer" after 10 s, with "Try again" |
| Disconnect; closing the window while connected and while connecting | AI PC, test machine | At once; the program ended 0 to 153 ms after the window |
| Load | AI PC | 0.25 s of processor time in 5 s of a live picture. Others worked there, so this is no measurement |
| Letters, left and right Shift, Ctrl, Alt, both sides told apart | test machine | Each goes over once down and once up |
| Windows key, Alt+Tab | test machine | Go over; no Start menu and no switching here |
| Number pad | test machine | Num Lock on: digits. Off: Home, Insert. The real Home key is told apart |
| Right Shift with an arrow | test machine | Both go over |
| Caps Lock | test machine | On and off are told as a state |
| Mouse | test machine | Three buttons at the right place, to a pixel |
| W and Shift held, then another window comes to the front | test machine | The host is told to let go of everything. After that nothing more goes there, and the Windows key opens Start here |
| Ctrl+Alt+Del | test machine | Windows' own page opens here, and the host lets go of everything. After Cancel keys go over again |
| Ctrl+Alt+Shift+F, and the strip at the top edge | test machine | The picture fills the screen; the strip comes over it and goes again |
| Ctrl+Alt+Shift+S | test machine | Settings open, keys are let go there |

## What it rests on

- **No tearing:** the swap chain is a flip model without `DXGI_PRESENT_ALLOW_TEARING`, so Windows shows whole pictures only.
- **No stale picture:** after 3 seconds without a word from the host the picture is dimmed and says so. A minimised window should draw anew when it comes back; that wasn't tried.
- **Keys** come from a low-level hook on a thread of its own, which exists only while the picture is live and the window in front. It looks 20 times a second, and every message about a lost focus ends
  it too. It hands on every key of any other window untouched. When this program dies, Windows removes the hook, and the host lets go of all keys when the viewer falls silent.
- **Ctrl+Alt+Del** is given to no program. **Windows+L** is ours to do: the Windows key was already taken from this computer, so `win/view` calls `LockWorkStation`.

## Not tried yet

The AI PC was taken by other work from 3:18 PM on, before the list in the test machine was through. `win/viewtrial/vm-steps.txt` has the next steps; `vm-steps.ps1` runs them and hasn't run itself yet.

- Minimising, making the window full size, and pulling its edge while a picture runs.
- Windows+L, and a lock from elsewhere. Ctrl+Alt+Shift+Q. Only the key tables' tests say that these work.
- This program killed while keys are down.
- AltGr and dead keys with a layout that has them. Right Alt itself goes over.
- The wheel, dragging out of the window, the side buttons.
- The program itself (`win/app`) with both branches: a build of it with the stand-in decoder was made and never started. The window of `r7/list`, without this picture, showed the trial's host in its list.
- A card that is lost while a picture runs, a second screen with another scale, real frames over a real network, and hours of use.
- **AMD and Intel cards: there is none here.** The decoder asks for the standard DXVA modes for HEVC and nothing of NVIDIA's. Where 4:4:4 isn't offered, the next try is 4:2:0, then H.264, for which
  there is no decoder, and then a message. That way was tested without a card only.
- A computer without any HEVC decoder.
- **Another screen of the other computer.** Written on a Mac and only checked by the compiler for Windows: not linked, not started. New there: `Board.on`, the screen of
  the picture, changes together with `Board.picture` when Windows has taken the first new picture, and `Grip` reads both before each thing that the pointer does. `Grip`'s own tests run on the Mac. `host-do.txt` has `screens N` and `do.txt` has `screen N` and `screens` for it; the steps are at the end of `vm-steps.txt`.
