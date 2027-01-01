# The app's window on Windows

Tried on December 31, 2026 on the AI PC (Windows 11, one screen of 3840 by 2160 at 200 %, NVIDIA), with Blood 0.0.28 and the real drawing of `apps/app`.
Nothing was visible there: the pictures of all states come from a window that never opens, and the trial's window lay 20,000 pixels left of the screen, without a button in
the taskbar and without the focus.

**Result: Blood's `ui` carries this window. Nothing has to be replaced, and it looks the same as on the Mac.**

## How to run it

```sh
scripts/to-windows.sh 'call scripts\env.cmd && blood build bloodmoon.win.pack.main -o out\pack.exe && blood build bloodmoon.win.apptrial.main -o out\apptrial.exe && blood build bloodmoon.shots.main -o out\shots.exe'
```

Then on the PC, in the branch's folder:

```bat
mkdir out\fonts out\shots
out\pack.exe fonts website\site\files\fonts out\fonts
out\shots.exe out\shots out\fonts
powershell -NoProfile -ExecutionPolicy Bypass -File win\apptrial\desk.ps1 out\fonts out\apptrial-window
```

The last line needs somebody signed in, because over ssh Windows has no desktop. It writes `report.txt` and eight pictures.

## What came out

| Question | Answer | How it was seen |
|---|---|---|
| Text, images, layout | Same as on the Mac | All 52 states in 3 sizes, 156 of 156 drawn on Windows. Three were compared side by side by eye. Letters differ slightly at their edges |
| The changed packages' tests | `win.show`, `win.door`, `win.tray`, `who`, `desk`, `hands` and `app` pass on Windows. The whole suite wasn't run there | `blood test` |
| Clicks in the drawing | Work | The pictures that click fail when the click does nothing. None failed |
| The website's fonts | `ui` can't read WOFF2 on Windows. Windows' own DirectWrite unpacks both into plain fonts, 291 and 300 KB | `pack fonts`, `IDWriteFactory5::UnpackFontFile` |
| Right click | Opens "Remove from list" of the right computer | A right click posted to the trial's own window |
| Scrolling | Works, and the edges fade as on the Mac | The same with the wheel |
| High DPI | Sharp at 200 % | 960 by 640 points are 1920 by 1280 pixels |
| A second screen with another scale | Drawn again at the new size, in the right places | Windows' message for 150 % (`WM_DPICHANGED`), sent by the trial. **There is only one screen, so a real move wasn't tried** |
| The other computer's picture | A child window with our Direct3D 11 swap chain lies below what `ui` draws. The strip, settings and the dimmed picture are over it | Pictures `live`, `live-settings`, `live-dim`. Microsoft describes this order for [`CreateTargetForHwnd`](https://learn.microsoft.com/en-us/windows/win32/api/dcomp/nf-dcomp-idcompositiondevice-createtargetforhwnd) with `topmost` |
| Who gets the mouse over the picture | `ui`'s window, because the child is disabled | `WindowFromPoint` |
| Pictures per second | 120 plain ones in 1.1 seconds, 119 taken and 1 busy. With settings open 1.2 seconds | Processor time 0.11 and 0.41 seconds. **The PC was busy with others' work, so these are no measurements of speed** |
| A thread wakes the window | At 504, 1018, 1529, 2044 and 2558 ms, when woken about every 500 ms | `blood_win_wake_ui` |
| Focus | The window in front stayed the same | `GetForegroundWindow` before and after |

## What `ui` lacks there

- **WOFF2.** The build unpacks the fonts, and they are installed beside the program.
- **`watch_fd`.** `WindowBell` rings `ui`'s own event, and the loop looks into the mail after each turn.
- **A box with a question.** Windows' own `MessageBoxW` does it, as in `win/tray`.
- **The Mac's three lights in our strip.** The window has Windows' ordinary title bar, and the strip is below it. `State.lights` is false.
- **After a changed scale `Window.scale` still gave 2.0** while everything was drawn at 1.5. In the trial only the message was made up, so this may be right on a real second
  screen. Until that is seen, take the scale as pixels inside divided by points.

## The list, tried in the test machine

`BloodMoon-Test`, December 31, 2026, with real clicks and keys, the stand-ins of [LOCKSCREEN.md](../LOCKSCREEN.md) section 8 and the built setup, at 100 and 150 %.

| Question | What came out |
|---|---|
| Opening | From the Start menu, from setup's last page, and by a click on the icon: in front each time. A second start ended with 0 after 72 ms, and the first window came to the front, from the bar and over a maximized browser |
| The switch | Off closes the port and tells a viewer "Stopping". On brings both back. After "Quit" it shows off, and on brings the icon back too. With the service stopped it is grey, and again right once the service runs. No switch for another account, or when installed for viewing only |
| Tailscale | Stopped, signed out, its service missing, and not installed: a line and a button each. "Get Tailscale" opened the page |
| The list | This computer isn't on it. Remove, bring back, copy and settings work, and the choices were there after a new start |
| Check for updates | Says that GitHub can't be reached: the machine has no network. **A found update was only seen in pictures** |
| Setup | New, over 0.2.0 and 0.3.0, over itself with the window open, and with a window that hangs (16 s). A new version that doesn't work, over all three, brings the old one back whole. Stopped at 13 places, over 0.3.0 and over itself: one whole version each time |
| Removing | With the window open: nothing is left, also not in the person's folder |
| Windows' firewall | Asked nothing when the window looked for computers |
| The drawings | All 177 beside the Mac's: only the edges of letters differ. The Mac's own 156 didn't change by a byte |

## The joined program, January 1, 2027

List and picture in one window, in the same test machine, at 100 %:

- Setup of 0.2.0 and of 0.3.0, each then updated to 0.4.0. Over 0.3.0 by real clicks: "Update", Windows' question, "Open Blood Moon", and the window stands in front.
- Opened from the Start menu by typing its name; again with another program in front: the same window comes to the front, and no second one starts. Closed: sharing goes on. A click on the clock icon opens it.
- Sharing off closes the port and ends the worker; on brings both back. Remove from list, and "Bring back" under Add a computer.
- Removed while the window was open: no files, service, tasks, firewall rule, registry entries or processes are left. Up to one copy of the setup for each removal stays in `C:\Windows\Temp`, registered with Windows for
  deletion at the next restart.
- The clock icon's menu: open, who is connected, share, check for updates, quit.

## After the review, January 1, 2027

The repaired build, in the same test machine at 100 %, by real clicks and keys where nothing else is said:

- Setup over 0.2.0 silently, and over 0.3.0 by clicks with Windows' question. Its last page says "Your other devices can open this computer now".
- Setup while sharing is off: "Sharing is still off. You can turn it on in Blood Moon.", and it stays off.
- The Start menu while the window is minimised: the same window comes back to the front.
- The clock icon's menu ends with "Stop sharing until next sign-in", or "Quit until next sign-in" while sharing is off.
- **No NVIDIA encoder there,** with its library taken away: "Install for viewing", then "You can open your other computers from here now". No service, task or firewall rule was made. Removing says "You can no
  longer open your other computers from here", and nothing is left.
- Setup of 0.2.0 run over 0.4.0, which isn't meant to be done, leaves a mix. Setup of 0.4.0 over that heals it.

An old driver's setup page was only seen in tests.

## Not tried

- The button of a found update, clicked by a person; the browser opening from it.
- Real Tailscale with a second Windows computer; here a stand-in answers.
