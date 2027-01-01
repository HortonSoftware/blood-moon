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

### The joined program, January 1, 2027

The whole app (`win/app`), installed by its setup in the test machine, against a made-up host. 1920 by 1080 at 100 %, stand-in decoder.

| What | Result |
|---|---|
| A click on a computer in the list | The picture opens |
| 90 keys, each down and up | All 180 arrive as the table says; Num Lock on and off, Caps Lock, Print Screen, Pause |
| Ctrl+C, Ctrl+Shift+Esc, Alt+Tab, Alt+F4, Win+D, Win+R, Alt+Space | All go over; nothing happens here |
| Mouse | Three buttons, exact. Dragged out of the window, the button stays held and is let go at the edge. Side buttons go over. The wheel, up, down and sideways, was tried with injected events only: Hyper-V's own wheel call didn't behave |
| W and Shift held, then a click on another window | Everything is let go there; typing goes only to that window; coming back works. A click on our own strip sends none |
| Minimising with a key held; maximising; pulling the corner | Let go, live again afterwards; clicks are right at each size |
| Full screen by button and by key, the strip at the top edge | Right |
| Somebody else at the host; the host killed and started again | Dimmed, and clear again; "Reconnecting", then live by itself |
| Ctrl+Alt+Shift+Q with W held | The host lets go of everything, and the list is back |
| A host with three screens, one turned | Three buttons, in the order in which the screens stand. Clicks land on the right screen and place; one beside the turned picture isn't sent |
| Typing and clicking through a switch | Nothing stays held. A click made on the old picture goes to the old screen |
| A narrow window | One "Screen" button with a list. Esc closes it, choosing works |
| Switching in full screen; the shown screen pulled out; one screen left | Works; the main screen comes; no buttons |
| A host of 0.3.0 (AI PC, real card, no visible window) | Says nothing of screens, and no button is offered |
| Ctrl+Alt+Del with W held | Windows' page opens here, and the host lets go of everything. After Esc keys go over again |
| Windows+L with W held; a lock from elsewhere | This computer is locked, L isn't sent, and the host lets go. After signing in the picture is there and keys go over |
| The program killed with W and Shift held | The host lets go of everything about 2 s after the last key, and the Windows key opens Start here |
| German layout: AltGr+Q, the dead key ^, Ctrl+C, the key that types Y | Each goes over once down and once up, by its place. AltGr is right Alt alone, without the Ctrl that Windows adds |
| An update while the picture runs with W held | The window closes, the host lets go, and the new version shares again |
| The real program, where Windows has no video decoder | "Can't decode the picture here" with "Try again" and "Back"; Esc leads to the list |

**A fault found there and fixed:** leaving in full screen left the list filling the whole screen, without a title bar. Now the window goes back to its size, both by key and by "Disconnect". F11 at the list still fills the screen.

**Measured on the AI PC,** RTX 2060 SUPER, 3840 by 2160, 60 a second, encoder and decoder on the same card, over loopback, drawn off screen:

| | 4:4:4 | 4:2:0 | 4:4:4 with the screens' code, short |
|---|---|---|---|
| Length | 66 s | 66 s | 23 s, others working beside it |
| New pictures a second | 60.03 | 60.03 | 60.09 |
| Whole, drawn | 3988, 3982 | 3985, 3981 | 1389, 1380 |
| Undecodable, given up | 0, 0 | 0, 0 | 0, 0 |
| Shown there to drawn here, median / 95 % / 99 % | 10.60 / 11.54 / 12.93 ms | 11.07 / 11.96 / 12.47 ms | 11.53 / 15.41 / 22.62 ms |
| Worst, at the start | 175 ms | 188 ms | 274 ms |

One packet in each run was counted as lost: the host's repeated greeting, which comes once the session has begun and is dropped. No picture was missing because of it.

### After the review, January 1, 2027

The repaired build, in the same test machine and against the same made-up host:

| What | Result |
|---|---|
| A host that sends 4:4:4, and a decoder that lacks it | Goes on in 4:2:0 by itself, clicks and keys exact |
| A mouse button held while the host dies and comes back | The mouse is given back, and the next click is right |
| Ctrl held since another window was in front, repeating during a drag in ours | The drag stays whole |
| Connecting while the window is minimised | Still connected after 17 s, live when it comes back |
| Once more: 90 keys down and up, Num Lock, Caps Lock, seven combinations, three screens, typing through a switch, full screen, Ctrl+Alt+Del, Windows+L, a lock from elsewhere, the program killed, an update over the running picture | As in the table before |
| The shipped program, where Windows has nothing for video at all | "Can't decode the picture here". **Before, it stayed at "Connecting" without end;** found in this round and repaired |

And once more with the repaired code on the AI PC's card, as in the table above, the long checks of others running beside it at low priority:

| | 4:4:4 | 4:2:0 |
|---|---|---|
| Length | 66 s | 66 s |
| New pictures a second | 60.00 | 60.03 |
| Whole, drawn | 3961, 3951 | 3970, 3962 |
| Undecodable, given up | 0, 0 | 0, 0 |
| Shown there to drawn here, median / 95 % / 99 % | 11.46 / 12.48 / 13.83 ms | 11.59 / 12.66 / 13.40 ms |
| Worst, at the start | 189 ms | 231 ms |

A lost card was tried in a test only: on the AI PC's real card, hidden, the window is told that its card is gone, opens it anew and asks for a complete picture.

## What it rests on

- **No tearing:** the swap chain is a flip model without `DXGI_PRESENT_ALLOW_TEARING`, so Windows shows whole pictures only.
- **No stale picture:** after 3 seconds without a word from the host the picture is dimmed and says so. A minimised window draws anew when it comes back.
- **Keys** come from a low-level hook on a thread of its own, which exists only while the picture is live and the window in front. It looks 20 times a second, and every message about a lost focus ends
  it too. It hands on every key of any other window untouched. When this program dies, Windows removes the hook, and the host lets go of all keys when the viewer falls silent.
- **Ctrl+Alt+Del** is given to no program. **Windows+L** is ours to do: the Windows key was already taken from this computer, so `win/view` calls `LockWorkStation`.

## Not tried

- A real computer with two screens: Hyper-V gives its machine one. A screen that is really turned.
- A card that is lost while a picture runs, a second screen here with another scale, real frames over a real network, and hours of use. Whether a picture tears was not measured.
- **AMD and Intel cards: there is none here.** The decoder asks for the standard DXVA modes for HEVC and nothing of NVIDIA's. Where 4:4:4 isn't offered, the session goes on in 4:2:0 by itself, and only
  where that is missing too does the window say "Can't decode the picture here". H.264 isn't offered on Windows, because there is no decoder for it. That way was tested with made-up cards and in the
  test machine, never with a real card that lacks 4:4:4.
