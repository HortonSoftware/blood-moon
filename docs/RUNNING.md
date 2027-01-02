# Running Blood Moon

First a Windows computer: install, block, run for long. Then [sharing a Mac](#share-a-mac).

**State of the Windows part: tried in a virtual machine, not yet on a real PC with an NVIDIA card.** What was tried and what wasn't: [LOCKSCREEN.md](LOCKSCREEN.md),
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

# Share a Mac

**New in 0.5.0, and not yet tried by hand.** The parts passed their tests with made-up screens, keys and locks. The capture of a real screen, real key presses and the lock of a real Mac come from
Apple's documentation and from reading, so some steps below may look different. Keep another way to the Mac. What is at stake: [SECURITY.md](../SECURITY.md#sharing-a-mac).

It needs Apple silicon, macOS 15 or later, and Tailscale, signed in to the same account as your other computers.

## Turn it on

Sit at the Mac. Each step needs your yes there.

1. Put Blood Moon into Applications and open it from there. From the disk image or the downloads it can't share.
2. Turn on **Share this Mac**, at the top of the window.
3. macOS says that Blood Moon can run in the background. If the switch asks for it, turn Blood Moon on in System Settings, General, **Login Items**.
4. **The first permission: to record the screen.** In System Settings it is called **Screen & System Audio Recording**. Turn Blood Moon on there. If macOS offers **Quit & Reopen**, take it.
5. **The second permission: to press keys and move the mouse.** Its page has had three names:

   | macOS | Page | What to choose |
   |---|---|---|
   | 15 and 26 | Accessibility | Turn Blood Moon on |
   | 27.0 to 27.2 | Device Control and Data Access | Turn Blood Moon on |
   | 27.3 and later | System & App Protection Override | Add Blood Moon and choose **Bypass System Protections**, not **Choose Apps** |

6. Wait until the line under the switch says **Ready while unlocked**. After a new permission that can take 10 seconds or more, because the part that shares starts again.

The switch names the permission that is missing, and its button opens the page, or on 27.3 and later Privacy & Security, where the page is. If macOS asks nothing, open the page yourself, press + and choose Blood Moon in Applications. **Nothing is shared until both permissions are there.**

If the Mac's firewall is on, macOS may ask whether Blood Moon may accept connections. Allow it.

Then click the Mac in the list on your other computer. If it isn't there, look at the switch on the Mac.

**Stay at the Mac for the first connection.** macOS may ask once more when the first viewer connects, and until somebody answers there the viewer reads "Starting". This was not tried yet.

## What the switch says

| It says | What to do |
|---|---|
| Ready while unlocked | Nothing |
| ... is connected | Nothing. That device looks at this Mac now |
| Starting | Wait, up to 15 seconds |
| Doesn't start, Doesn't answer, or Can't share: turn off and on | Turn it off and on. If it stays, look at the logs |
| Waiting for Tailscale | Start Tailscale on the Mac and sign in |
| Open Tailscale, then turn it on | Tailscale didn't say whose Mac this is. Start it, sign in, and turn the switch on again |
| Unlock the login Keychain first | In Keychain Access, unlock the keychain "login". Then turn the switch on again |
| Keychain Access: delete Blood Moon | Another program's entry lies in the place of ours. Delete the entry "Blood Moon" in Keychain Access, then turn the switch on again |
| Keychain error, or macOS error, with a number | Do what the line says. If it stays, the number helps whoever helps you |
| Can't be saved, or Stopped. Is the disk full? | Make room on the disk, then turn the switch on or off again |
| App is damaged: download it again | Replace the app in Applications |
| First move it to Applications | Move the app, and open it from there |
| New Tailscale user: turn off and on | The Mac is signed in to another Tailscale user than when you turned sharing on. Turn it off and on only if that is right |
| ... uses port 24870 | Another program, or another person on this Mac who shares, has the port. End that one |
| Keys don't work: turn off and on | The screen can be seen, but nothing can be pressed: the second program that looks after the keys doesn't start. Turn it off and on. If it stays, look at `host.log` |
| No video encoder found | This Mac can't make the picture. Restart it once |
| A key may be down. Press it once. | See [below](#a-key-seems-stuck) |
| Stopping | Wait a few seconds |

## While it is on

- It goes on when the window is closed. After a restart of the Mac it is back when you have signed in, and not before.
- **While the Mac is locked,** the viewer reads **Locked**, and no key goes there. Somebody has to unlock the Mac at the Mac itself, then the picture comes back. A viewer of 0.3.0 to 0.4.1 reads **Starting** instead.
- A Mac that nobody sits at usually turns its display off after a while and then wants the password. When that happens is in System Settings, Lock Screen. A longer time makes the Mac easier to reach, and easier to use for whoever walks by.
- While somebody watches, the display stays on, and so the Mac doesn't lock itself. Disconnect when you are done.
- While it is on and the Mac has power, the Mac doesn't go to sleep by itself. The display may, and so the Mac still locks itself.
- A Mac that sleeps, or is closed, can't be reached, and Blood Moon can't wake it.
- It shows one screen at a time, and only the desktop of the person who turned it on.
- macOS asks again from time to time whether Blood Moon may go on recording the screen. Somebody has to answer at the Mac.
- To stop the recording in the menu bar is the same as turning the switch off.
- **After an update** open Blood Moon once on the Mac, so that the new version takes over the sharing.

## Turn it off

Turn off **Share this Mac**. Whoever watches is told, and all keys are let go of. It stays off after the next sign-in, until you turn it on again. If the switch still says **Stopping** after half a minute, turn Blood Moon off in
System Settings, General, Login Items.

**Before you remove Blood Moon,** or go back to an older version, turn sharing off. Then you can also take away both permissions in System Settings.

**To keep a lost device out,** remove it in Tailscale's admin console. The Mac asks Tailscale again every 2 seconds.

## A key seems stuck

Blood Moon lets go of all keys when the connection ends, when the Mac is locked, and when the part that shares ends or hangs. A key can still stay down, most likely when the permission to press keys was taken away in that
moment. Everything you type is then odd: capitals only, or shortcuts instead of letters.

1. At the Mac, press and let go of Shift, Control, Option and Command, once each, left and right. Then the key or mouse button that was used last.
2. If that doesn't help, turn **Share this Mac** off, and do it again.
3. If that doesn't help either, restart the Mac.

If your password isn't taken at the lock screen, do step 1 first and then empty the field.

## The log and the other files

They are in your Library, in `~/Library/Application Support/bloodmoon`, and only you may read them. In the Finder: Go, Go to Folder.

| File | What it is |
|---|---|
| `host.log` | What the part that shares did, and why it stopped. It says no names, no addresses and no keys, and nothing about the screen, so you can send it to somebody who helps you |
| `window.log` | What the switch said, each time that it changed. The same goes for it |
| `host.log.old`, `window.log.old` | What was in the two before, when they grew long |
| `status`, `wish`, `running`, `registered`, `ask`, `renewed`, `trouble` | How the window and the part that shares hear of each other. `status` can hold the name of the device that is connected, so don't send that one |
| `blocked.txt` | Only if you made it: devices that are refused, one stable ID of Tailscale's on each line. There is no command for it on a Mac. A list that can't be read lets nobody in |
