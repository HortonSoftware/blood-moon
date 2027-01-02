# Blood Moon

A remote desktop app: see your Windows PC or your Mac on another computer of yours, and use it from there. Written in [Blood](https://blood-lang.org/).

**[Download](https://github.com/HortonSoftware/blood-moon/releases/latest)** · [Website](https://hortonsoftware.github.io/blood-moon/)

**This is an early version, and nobody has audited its security.** It relies on [Tailscale](https://tailscale.com/) for encryption and to
know whose computer is calling. Read [SECURITY.md](SECURITY.md) before you use it.

## What you need

| | |
|---|---|
| The PC you want to use | Windows 11, an NVIDIA graphics card with its driver, an administrator to install it. Tried on one PC |
| The Mac you want to use | Apple silicon, macOS 15 or newer. **New in 0.5.0, and not yet tried by hand:** see below |
| The Mac you sit at | Apple silicon, macOS 15 or newer. Tried on macOS 27 only |
| Or the PC you sit at | Windows 11, and a graphics card that decodes HEVC. New in 0.4.0. Tried on one PC with an NVIDIA card; AMD and Intel were never tried |
| Both | Tailscale, signed in to the same account |

## Get going

1. Install Tailscale on both, and sign in to the same account.
2. On the PC, run `Blood-Moon-Windows-Setup.exe`. It is not signed, so Windows warns you: choose **More info**, then **Run anyway**. Then
   **Install**, and Yes when Windows asks for an administrator. Where Windows' Smart App Control is on, it blocks the setup without a choice.
3. On the Mac, open `Blood-Moon-Mac.dmg`, drag Blood Moon to Applications, open it, and click your PC.

**To sit at a Windows PC instead,** run the same setup on it, open Blood Moon from the Start menu, and click the other PC. Opening it again brings the same window to
the front. If that PC has no NVIDIA card, or an old driver, setup offers **Install for viewing**: then it can look at others and can't be looked at.

One more PC: the same two installs on it, and it appears in the list by itself. **Add a computer** in the list says so too. To take one out
of the list: the three dots beside its name, or a right click. That changes nothing on that PC or in Tailscale.

**To share a Mac,** open Blood Moon on it from Applications and turn on **Share this Mac**, at the top of the window. It is off until you do. macOS then wants your yes for two things: recording the screen, and pressing
keys and moving the mouse. Blood Moon says where. Then the Mac is in the list of your other computers. Step by step: [docs/RUNNING.md](docs/RUNNING.md#share-a-mac).

- You see and use the desktop of whoever turned it on, **only while the Mac is unlocked**. While it is locked you read "Locked", and somebody has to unlock it there. A Mac that nobody sits at usually locks itself after a while, and after
  a restart somebody has to sign in first.
- Sharing goes on when the window is closed, and after the next sign-in.
- macOS may ask again from time to time whether Blood Moon may record the screen. Somebody at the Mac has to answer.

**How far sharing a Mac was tried:** its parts passed their tests with made-up screens, keys and locks, and Apple's encoder made pictures that the viewers on both systems could read, on one Mac. **The capture of a real screen, real key
presses and the lock were not yet tried by hand.** Keep another way to that Mac.

**Share this PC,** at the top of the window on Windows, decides whether your other devices can open that PC. It is on after the first installation, closing the window
changes nothing about it, and off stays off after a restart. The icon next to the clock has the same switch.

A PC is shared only if someone installs Blood Moon for Windows on it, and a Mac only if someone turns that on there. Both are open only to devices of their own Tailscale user: other
people in the same tailnet don't see them in their list and can't get in.

While it is shared, a PC can be reached also at the lock screen, before anybody has signed in, and when Windows asks for an administrator.
You see that screen and type your password there as if you sat at the PC. For the time after a restart, Tailscale on the PC needs **Run
unattended** in the menu of its icon. To remove Blood Moon: Windows' Settings, Apps, Blood Moon.

The lock screen, the sign-in screen and Windows' questions are there since 0.3.0. They were tried from end to end in a virtual machine only, with stand-ins for
Tailscale and for NVIDIA's encoder, not yet on a real PC.

**How far the window on Windows was tried:** the whole app, its keys and its mouse in a virtual machine, with stand-ins for Tailscale, for the other PC and for the video decoder; and real
pictures, encoded and decoded by one NVIDIA card in one PC. Not yet between two real Windows PCs.

**A PC with several screens:** one is shown at a time, the main one at first. The strip above the picture has a button for each, and where they don't all fit, one
button with a list. A PC with one screen, or with an older Blood Moon, has none of this. This is new and was tried with made-up screens only, not yet on a PC that has two.

**Give your Windows account a password** before you install it: see [SECURITY.md](SECURITY.md).

To keep a device of yours out everywhere, such as a lost laptop, remove it in Tailscale's admin console. To block it on one PC, run this in PowerShell on the PC. Windows asks for an administrator, and no restart is needed:

    & "C:\Program Files\Blood Moon\bloodmoon-setup.exe" block ITS-TAILSCALE-ADDRESS

## Keys

A key counts by its place, as if the Mac's keyboard were plugged into the PC, so **the PC's keyboard layout says what it types**. Where the
layout has an AltGr key, that is the right Option key: on a German PC, `@` is right Option and Q, not Option and L. The number pad always types digits.
Caps Lock on the PC follows the Mac's. If a password is refused, look at the layout in the corner of Windows' lock screen.

**On Windows** a key counts by its place too, and AltGr and dead keys are the other PC's. Every key goes there while its picture is in front, the Windows key and Alt+Tab
as well. Num Lock decides on your own keyboard what the number pad does. These stay with the PC you sit at:

| Keys | What they do |
|---|---|
| Ctrl+Alt+Shift+Q | Disconnect |
| Ctrl+Alt+Shift+F | Full screen, and back |
| Ctrl+Alt+Shift+S | Open the settings. Keys and mouse are your own PC's then, until Esc |
| Ctrl+Alt+Del, Windows+L | Windows keeps these for your own PC, and gives them to no other. To lock the other one, use its Start menu |
| Volume and media keys, Num Lock | Your own PC's |

**When the other computer is a Mac,** and you sit at a PC, the usual keys become a Mac's:

| On the PC's keyboard | On the Mac |
|---|---|
| Ctrl with A C F N O P S T V X Z, and Ctrl and a click | Command with it. In a terminal the keys stay Control, so that Ctrl+C stops a program: copy there with Windows+C |
| Ctrl with any other key | Control |
| Alt+Tab | Command+Tab |
| Alt | Option |
| Windows key | Command. So Windows+Space is Spotlight |

From a Mac to a Mac, Command is Command and Control is Control, if both have 0.5.0.

## What it can't do yet

Sound, copy and paste, several screens at once, a Mac's lock screen, waking a Mac that sleeps, and phones. Nor can you sign in to a PC that asks for Ctrl+Alt+Del first, as some
companies set it, or answer BitLocker's question before Windows starts.

It doesn't update itself: when there is a new version, the list shows a button that opens the download page. What was tried and what
wasn't: [PLAN.md](PLAN.md).

## Build it

See [docs/BUILDING.md](docs/BUILDING.md).

## Licence

[MIT](LICENSE). Others' work in it: [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md). Unofficial: not connected with Anomaly, the makers of
Blood, or with Tailscale, NVIDIA, Apple or Microsoft.
