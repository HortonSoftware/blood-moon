# Security

**Blood Moon is a pre-release, and nobody has audited it.** Whoever gets in can see every screen and use the keyboard and mouse. Don't use it where that
would be a disaster. Sharing a Mac is new in 0.5.0, and what differs there is under [Sharing a Mac](#sharing-a-mac).

## What it relies on

- **Tailscale does the encryption.** Blood Moon adds none of its own. It listens only at the shared computer's Tailscale address, UDP port 24870, and
  without one it doesn't listen.
- **Tailscale says whose computer is calling.** A device gets in only if it belongs to the same Tailscale user as the shared computer. Other users' devices,
  shared devices and tagged devices are refused. Other people in the same tailnet don't see that computer in their list either. There is no password and no PIN.
- So whoever controls your Tailscale account, or one of your devices in it, controls the computers that you share.
- **From 0.4.0 on a Windows PC can be such a device too.** If you sit at one PC and use another from it, then whoever gets at the first one while it is unlocked gets at the second.

## The lock screen of a PC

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

## Sharing a Mac

From 0.5.0 on a Mac can be shared. **It is off until you turn on "Share this Mac" at the Mac itself.** It was tested with made-up screens, keys and locks, and **not yet tried by hand with a real
screen, real key presses and a real lock.** So don't rely on this section as on something proven.

**Who gets in, and what they can do**

- The same rule as for a PC. When Tailscale's answer is unclear, late or missing, nobody gets in.
- Sharing is tied to the Tailscale user that the Mac had when you turned it on. If the Mac is signed in to another one later, sharing stops. It goes on by itself when the Mac is back
  with the first one, and for the new one only after you turned it off and on again.
- Whoever is let in sees everything that you see, and can also answer when macOS asks for an administrator, if they know the password.
- A stranger gets no answer at all.

**The lock**

- While the Mac is locked, while another person's desktop is open on it, and when Blood Moon can't tell, it is meant to show nothing and press nothing. The viewer reads "Locked".
- **Apple offers no documented way to ask whether a Mac is locked.** Blood Moon goes by signs that Apple doesn't promise. A new version of macOS could change them.
- **While somebody watches, the display stays on, so the Mac doesn't lock itself.** A viewer that you leave open leaves an unlocked Mac standing in its room.

**What is weaker than on a PC**

- The piece that reads network packets runs as you, in one program with the screen and the keys. On a PC it is a separate one with few rights. Whoever broke into it on a Mac could do what you can do there.
- Any program that runs as you can turn sharing on again after you had it on once, stop it, or change the list of blocked devices. It isn't meant to be able to choose who comes in, but see the login Keychain below.
- A second program notes which keys are down, so that it can let go of them if the first one ends. Only the first one can talk to it. Neither writes to a file or the log which keys were pressed.
- A key can stay down if you take away the permission to press keys while it is pressed. The switch then says "A key may be down. Press it once."

**Gaps that we know of and that stay open**

- **Nobody can tell whose program answers at Tailscale's port.** With Tailscale's own download for the Mac, Blood Moon asks Tailscale through a port that only this Mac can reach, on 127.0.0.1. macOS 27 doesn't say whose
  program is behind it. If Tailscale crashes, any program on this Mac, another account's too, could take that port for a moment and say yes to a stranger.
- **A Mac that forwards packets for others,** for example one that shares its internet connection. macOS normally drops packets for the Tailscale address that come in from another network. It doesn't while it forwards. Then
  somebody in the network beside it could send packets that seem to come from one of your devices. From reading the code, they could disturb or end a session, but not see or type anything. That wasn't tested. Don't share such a Mac.
- **The login Keychain.** The Tailscale user that sharing is tied to is kept there. Assume that another program that runs as you can put
  an entry of its own in front of it, because macOS lets such a program choose which keychains are searched. We haven't tried it. It could then sign this Mac in to somebody else's Tailscale and let them in.
- **Another account on the same Mac can pose as this Mac.** While sharing is off, before you sign in and after a crash, any account can use port 24870. Your viewer knows a computer only by its Tailscale address, so it
  could show you that program's picture, and send it what you type. If you share a Mac with people whom you don't trust, don't use this.

## What it does not do

- It checks the device, not the person at it, and not which program on that device is calling.
- It doesn't tell the person at the PC that somebody is looking. On a Mac the line under the switch says who is connected, while the window is open.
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

Remove it in Tailscale's admin console. That keeps it out of every computer that you share, and on a Mac it is the way to do it. On a PC, `bloodmoon-setup block ADDRESS` also keeps it out, within about 2 seconds:
see [docs/RUNNING.md](docs/RUNNING.md).

## Report a problem

Please don't open a public issue. Use **Report a vulnerability** on this repository's Security page. Only the newest version gets fixes.
