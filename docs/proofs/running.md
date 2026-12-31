# Proof: admission during a session, two processes, installation, memory

On the AI PC (host) and the MacBook (viewer), December 30, 2026. What the parts do: [../RUNNING.md](../RUNNING.md).
**This is the proof of 0.2.0.** Since 0.3.0 the host is a service with other processes, and `win/host/trial.ps1` and `try.sh` are gone: [../LOCKSCREEN.md](../LOCKSCREEN.md), section 7.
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

## The installable host, December 31

`win/host/try.sh 24 pattern kill`, `win/host/try.sh 24 desktop kill` and `win/host/task-trial.ps1`:

| Tried on the PC, no key pressed | Result |
|---|---|
| Worker killed while a viewer holds a key, real screen and made-up frames | The supervisor let go of 1 key 0.5 ms after it saw the end. The viewer was back after 2.1 and 2.6 s |
| The task's own triggers, nothing else starts it | The host ran after 56 s, with its icon |
| Supervisor killed | Back after 59 s, and its icon too |
| "Share this computer" off, and on again, sent to the icon's window | No worker and no open port, then the same supervisor started one |
| "Quit" | Both ended, and the task left the host alone for 70 s |

A task with `RestartOnFailure` whose program ended with 2 was **not** started again after 75 s, so the task looks every minute instead.

## Installation, in a scratch folder

`win/setup/trial.ps1`: installed from one renamed file, over an older version, and while another program held the host's file open for
3 seconds; removed by the installed copy. The Start menu line, the icon, the version and the notices are right. Windows' task service
read the task without storing it, and `reg` kept the quotes of the uninstall command. The commands for the firewall, the real task
and Installed apps are only printed there. `win/setup/picture.ps1` takes pictures of the questions on a desktop that no display shows.

The programs need no Visual C++ runtime: `dumpbin` lists only what Windows 10 and 11 have. They load libraries from Windows' own folder only.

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
- The installed host never pressed a real key. It uses the hands that `share` used for real.
- Windows' question for an administrator, a real sign-in, a computer without NVIDIA or Tailscale, and an account name with unusual
  letters: not tried. The real installation is in [release.md](release.md).
