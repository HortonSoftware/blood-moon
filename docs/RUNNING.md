# The host on a Windows computer: install, block, run for long

**State: installed for real on one PC, over ssh.** Windows' question for an administrator and a real sign-in were not tried. Measurements:
[proofs/release.md](proofs/release.md) and [proofs/running.md](proofs/running.md).

## Install, update and remove

    scripts/to-windows.sh 'scripts\build-setup.cmd'        # out\bloodmoon-setup.exe

That one file has everything in it. Double-click, "Install", and Yes when Windows asks for an administrator. Doing it again, or
with a newer version, updates in place and keeps what is blocked. To remove it: Installed apps, Blood Moon.

It needs Windows 10 or 11, an NVIDIA card with a video encoder, and Tailscale, and says so when one is missing. The file isn't signed,
so Windows warns about it when it was downloaded.

For scripts, from an administrator's command line of the person whose screen is shared:

    bloodmoon-setup install --quiet
    bloodmoon-setup install --quiet --scratch FOLDER    # a trial: files go to FOLDER, and changes to Windows are only printed
    bloodmoon-setup remove --quiet

It has no console window, so a script must wait for it: `start /wait` in cmd, or a pipe in PowerShell.

`win/setup/plan.blood` is the whole list of steps, and changes nothing by itself. Installing

1. writes the new files beside the old ones in `Program Files\Blood Moon`, where only administrators can change them,
2. stops a running host and puts the new files in their places,
3. makes one firewall rule: this program, UDP 24870, in, and both ends within Tailscale's 100.64.0.0/10,
4. makes one task that starts the host when that person signs in, with ordinary rights and no time limit. It also looks every minute
   whether the host is there: "restart on failure" doesn't bring a crashed program back (tried, see the proofs),
5. adds the entry in Installed apps and the line in the Start menu, and starts the host.

An administrator with another account may do this too: the host's stop signal is open to administrators.

If a step fails, it stops, lets the old version go on, and says why. `setup.log` in that folder has the steps. `remove` goes on after
a failure, and deletes only what `install` made. It keeps the list of blocked devices, so that installing again doesn't let a lost
phone in. A running program can't be deleted, so setup moves itself to `Windows\Temp`, and Windows deletes it at its next start.

## Block a device

    bloodmoon-setup block ADDRESS-OR-ID         # its Tailscale address, or the ID that the log shows
    bloodmoon-setup blocked
    bloodmoon-setup unblock ID

No administrator is needed, and no restart. The list is `%LOCALAPPDATA%\bloodmoon\blocked.txt`, one stable ID in each line. It is
read for every question, so a device that is watching is sent away within about 2 seconds. **A list that can't be read lets
nobody in**, and `block` refuses to overwrite it. A missing file is an empty list.

A program with the person's rights can change this list. That changes when the supervisor gets a protected folder (milestone 1b).

## What runs

`bloodmoon-host.exe` twice: the supervisor, and under it the worker (`bloodmoon-host.exe work`). For tests, `bloodmoon-host look` shares
the real screen and presses no key.

- The supervisor asks Tailscale and reads the list. The worker captures, encodes and sends, and never talks to Tailscale.
- The worker asks every 2 seconds where to listen. That is also its sign of life: after 30 seconds without one it is stopped.
- A worker that ends is started again after 250 ms, then after twice as long each time, up to 10 seconds. It never gives up.
- When the supervisor ends, however it ends, Windows ends the worker.
- Without a Tailscale address the worker waits and looks again every second. When an address of the computer comes or goes, it
  opens a new socket within about a second, and the viewer goes on in the same session.
- The worker writes down which keys it holds in memory that the supervisor sees too. When a worker is gone, the supervisor lets go of
  them at once. Only when the supervisor itself is killed while a key is down, that key stays down until somebody presses it.
- The supervisor shows the icon next to the clock. Off is the file `off` in the person's folder, and stays off after a restart. Quit is
  the file `quit` with the number of this sign-in: the task leaves the host alone until the next one, or until it is opened from the
  Start menu. "Check for updates" in its menu asks GitHub once, on a thread of its own, and can open the download page.
- A viewer's keys don't reach windows that run as an administrator, because the host has ordinary rights.
- `bloodmoon-setup stop` ends both in order: the viewer is told, and keys are let go. The task brings it back within a minute.
- A second supervisor ends at once with code 1.

The log is `%LOCALAPPDATA%\bloodmoon\host.log`, in UTC, with one older file beside it. It is put aside when it is longer than
256 KB and a worker ends. It names devices by their ID, and never says anything about the screen.
Refusals are written at most once a minute, so a stranger can't fill it.

## How long a session stays allowed

The session asks `Door` about its viewer every 2 seconds (`RECHECK_US` in `pkg/session/host.blood`).

| Answer | What happens |
|---|---|
| The same device, allowed | Goes on |
| Blocked, another owner, another device at that address | The viewer is told `Blocked`, keys are let go, the session is over |
| Tailscale doesn't know, or doesn't answer | Goes on for 10 seconds after the last yes (`GRACE_US`), then ends without a word |
