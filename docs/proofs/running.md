# Proof: admission during a session, two processes, installation, memory

On the AI PC (host) and the MacBook (viewer), December 30, 2026. What the parts do: [../RUNNING.md](../RUNNING.md).
**Not tried: a real installation, and a real stop of Tailscale.** Both would change the PC.

## Run it

    scripts/check.sh ; scripts/to-windows.sh 'scripts\check.cmd'
    # On the PC, build bloodmoon.win.host.main, bloodmoon.win.setup.main and bloodmoon.win.soak.main into out\, and copy
    # win\host\trial.ps1, win\setup\trial.ps1 (as trial-setup.ps1) and win\soak\run.ps1 (as soak-run.ps1) beside them.
    trial.ps1 ; trial-setup.ps1 ; soak-run.ps1 -Seconds 480 -Visit 2     # on the PC, in out\
    win/host/try.sh 24 desktop kill ; win/host/try.sh 24 pattern block   # from the Mac, shows nothing
    apps/soak/run.sh 40                                                  # on the Mac, needs no network and no screen

## Admission while a session is open

- **Blocked while watching:** the Mac was blocked with `bloodmoon-setup block` in the middle of a run. The host sent it away 0.24 s
  after the command ended; by design it can take 2 s and one answer. The viewer had 720 of 720 frames until then and ended.
- In simulation, with the host's real loop: a blocked device is gone within 2.1 s; another owner or another device at the address
  likewise; without an answer the session ends 10 s after the last yes; a short silence changes nothing.
- A caller that knocks while the host closes gets nothing. The request used to be let in for up to a second.

## The address goes away

In simulation the loop ended with `AddressGone`, all keys were let go, and with a new socket the viewer went on **in the same
session**. On Windows only the parts were tried: an address that isn't ours is told from one that is, and the watch for changes
says nothing without one. **That it speaks up when Tailscale really goes away is unproven.**

## Two processes

| Tried on the PC | Result |
|---|---|
| Worker killed, nobody watching | The next one listened after 0.4 s |
| Worker killed while a viewer watched made-up frames | Longest gap 2.1 s, then 60 a second again, as a new session |
| The same with the real screen, started by a task in the person's session | Longest gap 2.4 s. 1,088 pictures decoded and drawn in memory, 0 errors |
| Worker frozen | Stopped and replaced after 30.1 s |
| Supervisor killed | Its worker was gone within 5 s |
| `bloodmoon-setup stop` | Both ended, after 1.9 s |
| A second supervisor | Ended with 1 |

## Installation, in a scratch folder

`trial-setup.ps1` installed, installed again on top, removed with a foreign file inside (it stayed, and `remove` said so), and let
the installed copy remove itself. Windows' task service read the task and found ordinary rights and no time limit, without storing it.
No rule and no task was made. **The commands for `netsh` and `schtasks` were printed and never run.**

## A viewer that can't decode

It asked for complete pictures for ever. Now it opens the decoder again with each complete picture, asks at most every 10 s, and
after 6 failures says hello again without that codec. When none is left it ends. In tests with a faulty sink only.

## Memory

The question was a host that went from 547 to 557 MB in two minutes. **No leak was found.**

| Loop | Length | Private memory | Handles |
|---|---|---|---|
| Host's loop and session with a real viewer's session, no encoder, Mac (resident memory) | 40 h of a made-up clock, 2,400 visits, 8.6 million frames, 0.5% lost | 3.5 MB after 10 s, 3.8 MB at the end | |
| With NVENC at 3840x2160, 60 a second, one visit | 150 s | 516.5 to 518.6 MB, rising evenly | 604 to 610 |
| The same at 240 a second, 18,649 frames encoded | 150 s | 517.8 to 521.8 MB, up and down | 605 to 609 |
| The same at 10 a second | 100 s | 517.5 to 518.2 MB | 605 to 607 |
| Capture's textures and the encoder opened anew every 2 s, 240 times | 480 s | 544 to 592 MB, up and down | 585 to 589 |

The rise at 60 a second would be about 240 bytes for each frame. With twice as many frames encoded it would then have been over
4 MB and still rising at the end, but it went up and down within 4 MB from the first minute on. So it looks like heaps that fill
up, not like something forgotten. 240 openings left nothing behind either.

## Whose task it is

`setup` took the person from `USERDOMAIN`, which over ssh is the workgroup and not the computer, so Windows would have refused the
task. It now asks Windows (`GetUserNameExW`). `bloodmoon-setup task`, run over ssh on the AI PC, names the right account.

## Limits

- The soak program draws its test pictures on the card. **Reading the real screen for hours isn't covered**, nor is an hour at 60 a
  second. The desktop runs took 24 s.
- Nothing presses keys yet (`NoHands`). When `win/input` joins, a worker that is killed can't let go of a held key. The next worker
  should call `release_all` when it starts.
- A started installation, the firewall rule in force, the start at sign-in, and an account name with unusual letters: not tried.
