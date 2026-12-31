# Security

**Blood Moon is a pre-release, and nobody has audited it.** Whoever gets in sees the screen and uses the keyboard and mouse. Don't use it where that
would be a disaster.

## What it relies on

- **Tailscale does the encryption.** Blood Moon adds none of its own. It listens only at the PC's Tailscale address, UDP port 24870, and
  without one it doesn't listen.
- **Tailscale says whose computer is calling.** A device gets in only if it belongs to the same Tailscale user as the PC. Other users' devices,
  shared devices and tagged devices are refused. Other people in the same tailnet don't see the PC in their list either. There is no password and no PIN.
- So whoever controls your Tailscale account, or one of your devices in it, controls the PC.

## What it does not do

- It checks the device, not the person at it, and not which program on that device is calling.
- It doesn't tell the person at the PC that somebody is looking.
- Programs with your rights on the PC can change the list of blocked devices.
- The host runs with your ordinary rights. The part that reads network packets has the same rights.
- The Windows setup isn't signed by a known publisher. `SHA256SUMS.txt` beside it finds a damaged download, not a forged release. The
  Mac app is signed and notarized.
- It doesn't update itself. The Mac app asks GitHub at its start, at most once a day, for the number of the latest release, and says when it
  is newer; the PC asks only when you click **Check for updates** in the menu of its icon. GitHub sees your internet address and the
  name `bloodmoon`, and nothing else is sent. You download and install it yourself.

## If a device is lost

Remove it in Tailscale's admin console. On the PC, `bloodmoon-setup block ADDRESS` also keeps it out, within about 2 seconds:
see [docs/RUNNING.md](docs/RUNNING.md).

## Report a problem

Please don't open a public issue. Use **Report a vulnerability** on this repository's Security page. Only the newest version gets fixes.
