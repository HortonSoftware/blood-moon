# Proof: the app on the Mac

Date: December 30, 2026. MacBook with an M5 Max, macOS 27.2, Blood 0.0.28. All of it is Blood.

**Result.** `Blood Moon.app` lists the person's computers from Tailscale, finds the one that shares its screen, opens it and
follows a break, a takeover and an ended host. All of that ran against the real PC, from the signed bundle or the same program,
in a window that was **never shown**. **Nobody has clicked in it, typed in it or seen it on a screen.**

## Commands

    scripts/build-app.sh                       # out/Blood Moon.app and out/icon.png. Opens nothing
    . scripts/env.sh
    blood build bloodmoon.shots.main -o out/shots
    out/shots .cache/shots website/site/files/fonts        # every state as a picture, with invented names, no window
    scripts/build-share.sh                     # the host's program for this checkout, once
    mac/app/check.sh                           # finds the PC, opens it, prints each state. Shows nothing, sends no key
    TAKEOVER=1 mac/app/check.sh card@60 30     # a second copy opens the same screen after 12 seconds
    PAUSE=1 HOST_SECONDS=22 mac/app/check.sh card@60 32    # a 5 second stop, then the host ends

**Later, when the person at this Mac agrees. Neither was run yet:**

    mac/app/open.sh look       # starts the host on the PC and opens the app. No key and no pointer goes to the PC
    mac/app/open.sh control    # the same, and this keyboard and pointer work on the PC. Ask at both computers first

Both show a window and take the focus. Their parts ran one by one: the build, starting the host, and ending it early. The host ends 5 seconds
after its screen was left, so opening the screen a second time needs the command again.
Without a word after it, the app itself sends keys and pointer. Whether they do anything is up to the host.

## What ran against the PC

The host drew test pictures (`card@60`), not the desktop. Load is the Mac's one-minute average.

| Run | Load | What the app said |
|---|---|---|
| Takeover | 7.7 | Computer found by 0.08 s, picture at 0.55 s, `Taken` at 12.4 s when the second copy came in. That one had its picture 0.55 s after its start |
| Break, then the host ends | 3.3 | Picture at 0.74 s, stopped for 5 s, `lost` at 10.8 s, back 0.4 s later in the same session, `Stopped` when the host ended |

The host counted 0 keys and 0 moves in both runs. The other screen lay behind everything the window draws, 3840 by 2160 on 1920
by 1216 pixels. These are single runs, and show that the parts work together. How fast and smooth the app
is since then: [stream.md](stream.md).

Three faults came out of these runs, and are fixed:

- `bloodmoon.view.watch` left its loop before it passed on the last event, so no viewer heard that another device took over. A
  test in `apps/view` fails without the fix.
- The list waited 7 seconds before it showed what can be opened, because the Mac stretched the finder's naps.
- A bundle outside the checkout missed its own fonts. A copy in another folder, started from `/`, now says it uses them.

In those first runs viewers of another checkout came in too, and once this app came into another checkout's session. Their
measurements of that minute (8:43 PM) may be disturbed. `check.sh` now stops when the host isn't its own.

## Tests

- `apps/app`: Tailscale's list, the order of the states, what each end says, the strip, the icon, and the question whether a
  computer shares. That question neither opens a session nor disturbs one (against the real host's session, simulated).
- `mac/input`: keys for the other computer never reach the window's own code, all others do. The events are made in the test
  and stay in its process.
- `mac/bundle`: the icon file and the app's description.
- `out/shots` also moves and clicks a pointer in a window without a screen: the click opens the second computer.

## Not tried

- A window that somebody sees: moving it by its top, the strip's buttons there, the red button, full screen and the strip that
  comes down in it, more than one display, a display with a notch.
- A real keyboard and pointer, and Command-Tab away with a key held.
- `mac/app/open.sh` as a whole.
- Locked, blocked and wrong-version hosts. They have tests and pictures only.
- Tailscale off or missing on this Mac. Turning it off wasn't allowed; the test reads made-up answers.
- Another Mac. The release has a signature that other Macs take, but it was only opened here.

## Settings, sizes and the title bar, December 31, 2026

- `apps/shots` draws 31 states at 900x600, 1440x900 and 2235x1400 and clicks in four of them. `place` has a test over 40 pairs of window size and list length.
- `mac/app/check.sh card@60 24 high+low`: the app, never shown, opened the AI PC with High and picked Low after 12 seconds. The PC answered both wishes. The second
  answer took 0.44 s and said 8 Mbit/s, but still 2160 lines and HEVC 4:4:4, because `WinSource` didn't follow those two
  then. It does now: [release.md](release.md).
- A double click on the top makes a hidden window fill the screen and brings it back (`mac/input/catch_tests.blood`). That test finds out what a press would do before
  anything moves; a real drag of a window was never made.
- The choice is the key `picture` in the app's preferences, `com.hortonsoftware.bloodmoon`. A check neither reads nor writes it.
- A lost computer counts as gone after 30 seconds. Only tested with made-up news.

## Adding, removing and updates, December 31, 2026

- `apps/shots` draws 47 states in the three sizes, and clicks: the right button and the three dots open the menu of the right computer, "Remove from list"
  removes it, "Bring back" brings it back, "Not sharing" and "Add a computer" open the panel.
- `check` of the packaged 0.2.0 against GitHub, where 0.1.0 was the latest: no newer version. The same app built as 0.0.9 named 0.1.0 after 0.28 s, and with
  GitHub out of reach nothing, while the list came as before.
- On the AI PC a program without a console asked GitHub the way the icon's menu does: 1.4 s, "up to date"; and "can't be reached" without a way out.
- Removed computers are the key `removed` in the app's preferences, IDs only. `update` holds when GitHub was asked, and the newest version it named.
- There too, in a session without a screen, the real icon's window got the message of the menu entry, twice in a row. Each time the box came within 0.7 s and
  closed again: "Version 0.2.0 is up to date.", and built as 0.0.9 "Version 0.1.0 is out. OK opens its page." with OK and Cancel. OK wasn't pressed there.
- **Not tried:** the menu entries clicked by a person, on either computer; the browser opening; the button in a window that somebody sees.

## Several screens, January 1, 2027

**No real computer with two screens was tried, on either side.** What was:

- `mac/app/screens_tests.blood`: a made-up computer with four screens (3840x2160, a turned one of 1440x2560 at its left, 2560x1088 above it, 1600x1200 at its right) against the
  Mac app's own parts: session, decoder, pane, mouse, mailbox and state. The real host's session answers; the network is memory, the pictures are small clips, and the window is never shown.
  It picks each screen and clicks: the click arrives on that screen within 1 % of the place, also in the first round with the new picture, when the shape is another one.
  While the other computer has changed over and the old picture still stands here, a key goes down and a click is made in each round: every click arrives on the old screen, and once
  the fingers are up nothing is down there. Without the hands' second `ReleaseAll` that fails with two keys left down. A click beside the turned
  picture, which was on the main one, isn't sent. A key held from before is let go. With a screen that takes half a second, the old picture stays and takes clicks. A screen that is pulled out leads to
  the main one, and a question on the main screen goes back to the chosen one.
- `apps/app`: what is offered for 1 to 16 screens in windows from 640 to 4000 points, the list, a slow switch and one that never comes, a break, and labels that are missing or double.
- `apps/shots` draws 18 more states, with 1, 2, 3, 6 and 16 screens, in the three sizes, and in the smallest window too (640x480). It clicks on a screen's button, on the list and beside it.
  Three more: the left screen as Windows' number 3, and the two answers about a newer version, which have a short form at 640 points.
- On Windows it was tried later with a visible window and a made-up host, see [winview.md](winview.md).
- **Not tried:** a person clicking; the Mac app's real window changing its size while the list is open;
  how long a switch takes with a real encoder.
