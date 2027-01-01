# Security

**Blood Moon is a pre-release, and nobody has audited it.** Whoever gets in can see every screen and use the keyboard and mouse. Don't use it where that
would be a disaster.

## What it relies on

- **Tailscale does the encryption.** Blood Moon adds none of its own. It listens only at the PC's Tailscale address, UDP port 24870, and
  without one it doesn't listen.
- **Tailscale says whose computer is calling.** A device gets in only if it belongs to the same Tailscale user as the PC. Other users' devices,
  shared devices and tagged devices are refused. Other people in the same tailnet don't see the PC in their list either. There is no password and no PIN.
- So whoever controls your Tailscale account, or one of your devices in it, controls the PC.
- **From 0.4.0 on a Windows PC can be such a device too.** If you sit at one PC and use another from it, then whoever gets at the first one while it is unlocked gets at the second.

## The lock screen

From 0.3.0 on the PC can be reached while it is locked, before anybody has signed in, and while Windows asks for an administrator. That
changes what is at stake:

- **Whoever has one of your devices, or your Tailscale account, can try passwords at the PC's lock screen from anywhere.** Windows' own
  limit on wrong passwords applies, and nothing else. Before 0.3.0 a locked PC showed them nothing.
- **They can also lock you out for a while:** after too many wrong passwords, often ten, Windows refuses the right one too, often for ten minutes.
  Block the device or remove it in Tailscale.
- **A Windows account without a password is open to them at once,** after a restart as well. Set one.
- They can also answer Yes when Windows asks for an administrator, if your account may.
- The same rule holds there as everywhere: only devices of the PC's own Tailscale user, and none that is blocked. When Tailscale can't say
  who is calling, nobody gets in.
- What you type there is a password. Blood Moon doesn't store it, write it to a log or fill it in for you.
- While another person's desktop is open on the PC, you see nothing of it and can type nothing into it. The lock screen is everybody's.

## The window on Windows

- It runs with your ordinary rights, and only while it is open. It opens no port and installs nothing.
- **It gives other programs no new way in.** It asks the service for the same few things as the icon next to the clock: how it is, sharing on, sharing off. The service answers only the person it was
  installed for, and no such request changes the list of blocked devices, starts a picture or presses a key.
- Any program that runs as you could ask for these too, so it could turn sharing on again after you turned it off. It can't let in anybody but your own devices. To keep sharing away for good, remove Blood Moon, or
  install it for viewing only on a PC without a card for it.
- While you use the other PC, and only while that picture is live and its window in front, it takes every key, so that the Windows key and Alt+Tab reach the other PC. Keys
  that you type into other windows are handed on untouched. It writes no key and no picture to a file.
- **Installed for viewing,** a PC has no service, no open port and no firewall rule, and can't be reached.
- The pictures come from your own other PC, and Windows and your graphics card's driver decode them with your rights.

## What it does not do

- It checks the device, not the person at it, and not which program on that device is calling.
- It doesn't tell the person at the PC that somebody is looking.
- The PC's part is a Windows service. To see and use the lock screen, one piece of it has the highest rights that Windows knows. The piece that reads
  network packets is another one, with fewer rights than you have: it can't read your files. **But if somebody broke into it, they could
  still see the screen and type,** at the lock screen too.
- Only an administrator can change the list of blocked devices. A program that runs as an administrator can do everything anyway.
- The Windows setup isn't signed by a known publisher. `SHA256SUMS.txt` beside it finds a damaged download, not a forged release. The
  Mac app is signed and notarized.
- It doesn't update itself. Its window, on the Mac and on the PC, asks GitHub at its start, at most once a day, for the number of the
  latest release, and says when it is newer. The PC's service never asks, and its icon only when you click **Check for updates**.
  GitHub sees your internet address and the name `bloodmoon`, and nothing else is sent. You download and install it yourself.

## If a device is lost

Remove it in Tailscale's admin console. On the PC, `bloodmoon-setup block ADDRESS` also keeps it out, within about 2 seconds:
see [docs/RUNNING.md](docs/RUNNING.md).

## Report a problem

Please don't open a public issue. Use **Report a vulnerability** on this repository's Security page. Only the newest version gets fixes.
