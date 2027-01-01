# Blood Moon on a Windows computer: install, block, run for long

**State: tried in a virtual machine, not yet on a real PC with an NVIDIA card.** What was tried and what wasn't: [LOCKSCREEN.md](LOCKSCREEN.md),
section 7. Measurements of 0.2.0 on one PC: [proofs/release.md](proofs/release.md) and [proofs/running.md](proofs/running.md).

## Install, update and remove

    scripts/to-windows.sh 'scripts\build-setup.cmd'        # out\bloodmoon-setup.exe

That one file has everything in it. Double-click, "Install", and Yes when Windows asks for an administrator. Doing it again, or
with a newer version, updates in place and keeps what is blocked and whether sharing is off. To remove it: Installed apps, Blood Moon.

It needs Windows 11, an NVIDIA card with a video encoder, and Tailscale, and says so when one is missing. The file isn't signed,
so Windows warns about it when it was downloaded. **Without such a card, or with a driver that is too old for it, it offers "Install for viewing":** the window with the other computers and nothing else, so
no service, no open port, no icon and no switch. With a card or a driver that came later, the same setup installs the rest.

**To connect before anybody has signed in, Tailscale must "Run unattended"** (its menu next to the clock, Preferences). Without it Tailscale has no
address until then. Setup reads the setting and says so at the end when it is off. It doesn't change it.

**The update from 0.2.0 needs somebody at the PC, or ssh, for one click:** 0.2.0 shows nothing of Windows' question for an administrator and can't
answer it. The Mac then says "Stopped there": click the PC again. Later updates can be done through the connection. The picture stops while the new
version starts, and the Mac comes back by itself.

For scripts, from an administrator's command line of the person whose screen is shared:

    bloodmoon-setup install --quiet
    bloodmoon-setup install --quiet --scratch FOLDER    # a trial: files go to FOLDER, and changes to Windows are only printed
    bloodmoon-setup install --quiet --view-only         # nothing is shared. Refused where the service is
    bloodmoon-setup remove --quiet

It has no console window, so a script must wait for it: `start /wait` in cmd, or a pipe in PowerShell. `--for COMPUTER\NAME` and `--data FOLDER`
go together: setup itself uses them when an administrator with another account says yes.

`win/setup/plan.blood` is the whole list of steps, and changes nothing by itself. Installing

1. makes the task "Blood Moon undo" with a copy of setup for it, and writes down in `update.txt` what is there now: see below. Then it writes the new files as `.new` beside the old ones in `Program Files\Blood Moon`, where only administrators can change them,
2. takes over, once, what 0.2.0 kept in the person's folder: the blocked devices, and "off". A list that can't be read stops it here,
3. tells open windows to close and waits up to 8 seconds, stops the running host, keeps its files as `.old`, and puts the new ones in their places. A window that hangs doesn't stop this: its files
   go to `Windows\Temp`,
4. makes one firewall rule: this program, UDP 24870, in, and both ends within Tailscale's 100.64.0.0/10,
5. notes whose computer it is, makes the service `bloodmoon` and starts it,
6. makes the task "Blood Moon icon", which starts the icon when that person signs in, with ordinary rights, and looks every minute whether it is there,
7. waits up to 45 seconds until the new host answers, listens, reaches the screen, and has captured and encoded one picture of it with the rights that it will
   have, which nobody sees. That is tried also while sharing is off. Where Tailscale had an address before, the new host must have it too. **If not,
   everything goes back:** the old files, the old service or task, and the old version runs again. After a first installation nothing is left but
   `setup.log` and the block list,
8. writes down that the new version works, deletes the `.old` files and the task of 0.2.0, adds the entry in Installed apps and the line in the Start
   menu, which opens the window, and takes away the note and the undo task.

**An update that is interrupted,** by a power cut, a crash or a connection that breaks, is undone within about a minute, or when Windows starts next, before
anybody signs in: the undo task runs as SYSTEM at each start and every minute, does nothing while a setup is at work, and goes when it is done. After
step 7 it finishes the update instead. A setup that finds such a note does the same first. If going back fails three times, the task gives up, the note
and the `.old` files stay, and the next setup begins with them.

**Back to 0.3.0 or 0.2.0 by hand:** `bloodmoon-setup remove --quiet`, then the older setup with `install --quiet`. From 0.4.0 to 0.3.0 the list of blocked devices comes along. "Off" doesn't: the older version shares again. 0.2.0's setup doesn't know the service, so it must not go
over a newer one. If anybody was blocked, copy `kept\blocked.txt`, which stays, to `%LOCALAPPDATA%\bloodmoon` in between; that folder has to
be made again first.

What step 7 can't know: it sees one picture of the screen that is there at that moment, mostly the desktop. Whether the encoder also works at the lock screen
of that PC shows only there. While another person is at work, it tries the encoder without a picture.

`setup.log` in that folder has each step as it begins, and why it failed. `remove` goes on after a failure, and deletes only what `install` made. It keeps the
list of blocked devices if anybody is on it, so that installing again doesn't let a lost phone in. A running program can't be deleted, so setup moves
itself to `Windows\Temp`, and Windows deletes it at its next start.

## Block a device

    bloodmoon-setup block ADDRESS-OR-ID         # its Tailscale address, or the ID that the log shows
    bloodmoon-setup blocked
    bloodmoon-setup unblock ID

Blocking and unblocking need an administrator, and Windows asks for one. No restart. The list is `blocked.txt` in `Program Files\Blood Moon\kept`, one
stable ID in each line. It is read for every question, so a device that is watching is sent away within about 2 seconds. **A list that can't be read
lets nobody in**, and `block` refuses to overwrite it. A missing file is an empty list.

## What runs

`bloodmoon.exe` is the window, only while it is open, with the person's ordinary rights. Closing it changes nothing about sharing. `bloodmoon-host.exe` runs four times. Why, and what each may do: [LOCKSCREEN.md](LOCKSCREEN.md).

| | As | Does |
|---|---|---|
| the service, no argument | SYSTEM | Starts the others, asks Tailscale, reads the list, writes the log. No network packet, no screen |
| `net` | LocalService, no privilege, level Low | The network. It has no file, and reaches the screen only through one pipe |
| `screen` | SYSTEM, in the session on the screen | Pictures, keys and mouse, also at the sign-in screen, the lock screen and an administrator's question |
| `icon` | the person | The icon next to the clock |

- A part that ends is started again: the screen's at once, then after 250 ms, doubled up to 10 seconds. It never gives up. Windows starts the service
  again after a second. When the service ends, however it ends, so do the network and the screen parts.
- `net` asks every 2 seconds where to listen. That is also its sign of life: after 30 seconds without one it is stopped.
- Without a Tailscale address it waits and looks again every second. When an address of the computer comes or goes, it opens a new socket within
  about a second, and the viewer goes on in the same session.
- During an update `bloodmoon-host.exe try` runs for a moment, as SYSTEM on the screen: it makes the one picture of step 7 and ends.
- Keys that are held are let go when the viewer goes, when the screen changes to or from the lock screen, and when any of the parts ends or is killed.
- **Only the person it was installed for is shared.** While somebody else is at work on that computer, the viewer gets no picture and no key goes
  there. Lock and sign-in screens are seen, whoever is signed in, so the person can change to their own account.
- A viewer's keys now reach windows that run as an administrator too.
- The display is turned on when a viewer comes, and stays on while they watch.
- The icon: off is the file `kept\off`, and stays off after a restart. "Stop sharing until next sign-in" ("Quit until next sign-in" while it is off) ends the sharing and the icon until the next sign-in or restart, or until
  "Share this PC" is turned on in the window. A click on the icon opens the window. "Check for updates" asks GitHub once, with the person's rights, and can open the download page.
- `bloodmoon-setup stop`, as an administrator, ends all in order: the viewer is told, and keys are let go. `sc start bloodmoon` starts it again.

**Ctrl+Alt+Del can't be sent.** A computer of an organisation that asks for it before signing in can't be signed in to from a viewer. Windows also
ignores Win+L from a program.

The log is `kept\host.log`, in UTC, with one older file beside it. It is put aside when it is longer than 256 KB. It names devices by their ID, and
never says anything about the screen or about keys. Refusals are written at most once a minute, so a stranger can't fill it.

## How long a session stays allowed

The session asks `Door` about its viewer every 2 seconds (`RECHECK_US` in `pkg/session/host.blood`).

| Answer | What happens |
|---|---|
| The same device, allowed | Goes on |
| Blocked, another owner, another device at that address | The viewer is told `Blocked`, keys are let go, the session is over |
| Tailscale doesn't know, or doesn't answer | Goes on for 10 seconds after the last yes (`GRACE_US`), then ends without a word |
