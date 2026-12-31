# The host on a Windows computer: install, block, run for long

**State: written and tried in scratch folders. It was never installed for real**, so the firewall rule and the task have not
been made yet. Measurements and what is unproven: [proofs/running.md](proofs/running.md).

## Install and remove

People get one file, `Blood-Moon-Windows-Setup.exe` (`win/single`). It asks, becomes administrator through Windows' own question,
unpacks beside our folder in Program Files, where nobody else can write, runs `bloodmoon-setup install` as below, and adds Blood Moon to
Windows' list of apps with a copy of itself, `bloodmoon-installer.exe`, to remove it again. By hand, without that file:

    scripts/to-windows.sh 'call scripts\env.cmd && blood build bloodmoon.win.host.main -o out\bloodmoon-host.exe && blood build bloodmoon.win.setup.main -o out\bloodmoon-setup.exe'

Put both programs and `THIRD-PARTY-NOTICES.md` in one folder. Then, as an administrator, signed in as the person whose screen is
shared:

    bloodmoon-setup install --scratch FOLDER    # a trial: copies into FOLDER and only prints what it would do to Windows
    bloodmoon-setup install                     # for real
    bloodmoon-setup remove

`win/setup/plan.blood` is the whole list of steps, and changes nothing by itself. Installing

1. stops a running host and copies the three files to `Program Files\Blood Moon`, where only administrators can change them,
2. makes one firewall rule: this program, UDP 24870, in, and both ends within Tailscale's 100.64.0.0/10,
3. makes one task that starts the host when that person signs in, with ordinary rights and no time limit, and starts it.

If a step fails, it stops and says so. `remove` goes on after a failure, and deletes only what `install` made. It keeps the
list of blocked devices, so that installing again doesn't let a lost phone in. When it removes itself, Windows only lets it
move: one `bloodmoon-removed-*.exe` stays in the folder for temporary files.

## Block a device

    bloodmoon-setup block ADDRESS-OR-ID         # its Tailscale address, or the ID that the log shows
    bloodmoon-setup blocked
    bloodmoon-setup unblock ID

No administrator is needed, and no restart. The list is `%LOCALAPPDATA%\bloodmoon\blocked.txt`, one stable ID in each line. It is
read for every question, so a device that is watching is sent away within about 2 seconds. **A list that can't be read lets
nobody in**, and `block` refuses to overwrite it. A missing file is an empty list.

A program with the person's rights can change this list. That changes when the supervisor gets a protected folder (milestone 1b).

## What runs

`bloodmoon-host.exe` twice: the supervisor, and under it the worker (`bloodmoon-host.exe work`).

- The supervisor asks Tailscale and reads the list. The worker captures, encodes and sends, and never talks to Tailscale.
- The worker asks every 2 seconds where to listen. That is also its sign of life: after 30 seconds without one it is stopped.
- A worker that ends is started again after 250 ms, then after twice as long each time, up to 10 seconds. It never gives up.
- When the supervisor ends, however it ends, Windows ends the worker.
- Without a Tailscale address the worker waits and looks again every second. When an address of the computer comes or goes, it
  opens a new socket within about a second, and the viewer goes on in the same session.
- `bloodmoon-setup stop` ends both in order: the viewer is told, and keys are let go. It comes back at the next sign-in.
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
