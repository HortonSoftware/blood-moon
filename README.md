# Blood Moon

A remote desktop app: see your Windows PC on your Mac, and use it from there. Written in [Blood](https://blood-lang.org/).

**[Download](https://github.com/HortonSoftware/blood-moon/releases/latest)** · [Website](https://hortonsoftware.github.io/blood-moon/)

**This is an early version, and nobody has audited its security.** It relies on [Tailscale](https://tailscale.com/) for encryption and to
know whose computer is calling. Read [SECURITY.md](SECURITY.md) before you use it.

## What you need

| | |
|---|---|
| The Mac you sit at | Apple silicon, macOS 15 or newer. Tried on macOS 27 only |
| The PC you want to use | Windows 11, an NVIDIA graphics card with its driver, an administrator to install it. Tried on one PC |
| Both | Tailscale, signed in to the same account |

## Get going

1. Install Tailscale on both, and sign in to the same account.
2. On the PC, run `Blood-Moon-Windows-Setup.exe`. It is not signed, so Windows warns you: choose **More info**, then **Run anyway**. Then
   **Install**, and Yes when Windows asks for an administrator. Where Windows' Smart App Control is on, it blocks the setup without a choice.
3. On the Mac, open `Blood-Moon-Mac.dmg`, drag Blood Moon to Applications, open it, and click your PC.

One more PC: the same two installs on it, and it appears in the list by itself. **Add a computer** in the list says so too. To take one out
of the list: the three dots beside its name, or a right click. That changes nothing on that PC or in Tailscale.

A computer is shared only if someone installs Blood Moon for Windows on it, and it is open only to devices of its own Tailscale user: other
people in the same tailnet don't see it in their list and can't get in.

The PC shares its screen from then on, whenever you are signed in to Windows. To remove it: Windows' Settings, Apps, Blood Moon.

To block a device of yours, such as a lost laptop, run this in PowerShell on the PC. No restart is needed:

    & "C:\Program Files\Blood Moon\bloodmoon-setup.exe" block ITS-TAILSCALE-ADDRESS

## What it can't do yet

Sound, copy and paste, the lock screen and Windows' administrator questions, more than one screen, sharing a Mac, and phones. It doesn't
update itself: when there is a new version, the Mac's list shows a button that opens the download page. What was tried and what wasn't: [PLAN.md](PLAN.md).

## Build it

See [docs/BUILDING.md](docs/BUILDING.md).

## Licence

[MIT](LICENSE). Others' work in it: [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Unofficial: not connected with Anomaly, the makers of
Blood, or with Tailscale, NVIDIA, Apple or Microsoft.
