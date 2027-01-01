# Sharing a Mac

**State: designed, not built.** Nothing here has run. Written on a Windows PC from the code of 0.4.0 and from Apple's and Tailscale's pages. **(Mac)** marks what only a Mac can
prove. *(memory)* marks what nobody looked up. *(study)* marks a page that was read for this design but not opened a second time.

The goal: a Mac with Apple silicon and macOS 15 or later can be shared as a Windows PC can, and the Windows app and the Mac app both see and use it. The same rule says who may
come in, and everything goes over Tailscale.

Not part of it: the lock screen, the login window, a Mac after a restart before somebody signs in, waking a Mac that sleeps or is closed, another person's session, sound, copy and
paste, several screens at once, and Intel Macs.

## 1. What a person gets

| In the first version | Not in it |
|---|---|
| A switch in the Mac app: share this Mac. Off until the person turns it on | On by itself after the installation |
| The signed-in person's desktop, while it is unlocked | The lock screen. The viewer reads "Locked" and the picture comes back after unlocking. See question 0.2 |
| Picture, pointer, keys, mouse, scrolling | Sound, clipboard, files |
| One screen at a time, each one can be chosen, as on a PC | All at once |
| It goes on when the window is closed, and is back after the next sign-in | It is back after a restart alone. With FileVault nothing of ours runs before the password |
| Viewers of 0.4.0 work unchanged | The word "Locked" and a Mac's own shortcuts in viewers of 0.4.0: section 4 |
| Full colour (4:4:4) where the Mac's encoder proves it can, else 4:2:0, and the viewer says which | A promise of full colour |

**We don't promise unattended use.** macOS asks the person again from time to time whether an app may go on recording the screen, and an answer needs somebody at the Mac. Apple has an
entitlement for programs like this one: section 8.

**A Mac that nobody sits at is usually locked.** By its usual settings a Mac turns its display off after a while and then wants the password. From then on the viewer reads "Locked" until somebody unlocks it at the Mac, unless 0.2 shows that the lock screen
can be shown and typed into. The switch says so in one line.

## 2. One program, three roles

The app's own executable. `launchd` starts it a second time as the **host**, which opens no window, and the host starts it a third time as the **helper**.

| Role | Started by | Does | Never |
|---|---|---|---|
| **Window** | the person | The list, the viewer, the switch, asks launchd to start and stop the host | captures, presses keys on this Mac |
| **Host** | launchd, as the person, in their session | Socket, session, Tailscale questions, capture, encoder, keys and mouse, the status file | opens a window, takes a command that starts a picture or presses a key |
| **Helper** | the host, before the first key | Holds the other end of a pipe and hears what goes down and up, before it is pressed. When the pipe closes, it lets go of what is still down and ends | presses anything, writes a key to a file, listens to anybody else |

- The plist is in the bundle: `Contents/Library/LaunchAgents/com.hortonsoftware.bloodmoon.host.plist`, with `BundleProgram`, one argument `host`, `RunAtLoad`, and `KeepAlive` with `SuccessfulExit` false: launchd starts it again after every end
  but one with 0, and not more than once in 10 seconds ([launchd.plist](https://keith.github.io/xcode-man-pages/launchd.plist.5.html)). It is switched with `SMAppService.agent(plistName:)`, `register()` and `unregister()`.
  [Apple: SMAppService](https://developer.apple.com/documentation/servicemanagement/smappservice)
- Windows has a Net and a Screen process (LOCKSCREEN.md, section 1) because Screen is SYSTEM there. Here everything is the same ordinary person, so a second process alone would
  not protect much. **SECURITY.md must say so plainly:** on a Mac the code that reads network packets runs as the person. A Net process in a sandbox is a later piece, and `pkg/inner` and
  `pkg/who/supervise.blood:129` are there for it.
- **The helper needs a process group of its own.** When a job dies, launchd kills the rest of its group (`AbandonProcessGroup` in the same page), and the helper is there for just that moment.
- **Threads of the host.** The first thread runs the main run loop: the lock's notification and the program in front are only brought up to date there
  ([Apple](https://developer.apple.com/documentation/appkit/nsrunningapplication): "properties persist until the next turn of the main run loop"). `serve_with` runs on a thread of its own.
- **Two hosts can't run:** the second one can't take the address and port. No `SO_REUSEADDR`, no `SO_REUSEPORT`. When the port is taken, the switch says so as a warning, with the other program's account if it can be found out, and never
  "Starting". See "another account" in section 11.

**Three small files** in `~/Library/Application Support/bloodmoon`, which only the person may read, each replaced in one step:

| File | Written by | Says |
|---|---|---|
| `wish` | the switch, and the host for `off` | `on`, `off`, or `renew`. Missing or unreadable counts as `off` |
| `status` | the host, at each change and every second | How it is, its version, which permission is missing |
| `running` | the host | Nothing. The host holds a lock on it as long as it lives, and the system takes the lock away with the process |

`blocked.txt` is next to them, in the form of `pkg/who/blocks.blood`.

- **The wish is the truth, and not whether launchd knows the host.** The host reads it before it opens the socket, and in every round. So a switch-off that breaks in the middle stays off: an agent that is still registered starts at the next sign-in, reads `off`
  and ends.
- **How the host ends.** Always: goodbye, let go, then the exit code.

| Why | Code | launchd |
|---|---|---|
| The wish is `off`. Or it has become `renew` since the host's start; a host that finds `renew` at its start takes it as `on` | 0 | leaves it |
| The person stopped it in the menu bar: the host writes `off` itself | 0 | leaves it |
| A permission has just been given, so a new process is needed | 75 | starts it again, after up to 10 seconds |
| SIGTERM: signing out, `unregister()`, switched off under Login Items | 0 | is ending it anyway |

- **Turning it on:** the person's click writes the owner (section 7), then `on`, then `register()`. Until the host holds `running`, the switch says "Starting…", which can take launchd's 10 seconds.
- **Turning it off:** the window writes `off` and waits until `running` is free, at most 5 seconds, as in CONTRACTS.md ("Never kill a program that presses keys"). Then `unregister()`, which kills a host that hangs
  ([SMAppService.h](https://raw.githubusercontent.com/alexey-lysiuk/macos-sdk/main/MacOSX26.5.sdk/System/Library/Frameworks/ServiceManagement.framework/Versions/A/Headers/SMAppService.h)); its keys are the helper's then. If it fails, each start of the window tries it again while the wish is `off`.
- **What the switch says:** "Off" only when the wish is `off` and `running` is free. A wish of `off` with a living host is "Stopping…". A status older than 5 seconds with a living host is "Doesn't answer", not "Off".
- **After an update** the running host is the old one, and launchd may not start a program that was exchanged: Apple's header wants it registered again, and unregistered before. So when the version in `status`, or the version that was registered last, isn't the window's own:
  `renew`, wait for `running`, `unregister(completionHandler:)`, wait for its answer (only then is it safe, says the header), `on`, `register()`, and look whether the new version writes `status`. Broken off in the middle, the next start of the window does it again.
- **From the disk image nothing is shared.** The switch then says "Move Blood Moon to Applications first". Else launchd would remember a path that goes away.

`mac/share` comes first: one program in a terminal that ends by itself, as `win/share` is for Windows (`win/share/share.blood:208`). It shares a made-up picture or the screen, and only notes the input unless it was
started with `--inject`. Everything but sections 2 and 8 can be proven with it.
A made-up picture is one of two. `SimSource` sends counting numbers and not HEVC (`pkg/sim/ends.blood:12,70`), so only `SimSink` takes it, and with it `mac/view count` (`mac/view/view.blood:174`). For a real viewer there is `ClipSource`, below.

## 3. The parts

`apps/host`, `pkg/session`, `pkg/seams` and `pkg/who`'s rule stay the host. They contain no system calls, and `serve_with` only needs the seams of `apps/host/host.blood:73-76`. New is what stands behind them.

| Package | What | Kind |
|---|---|---|
| `mac/net` | `MacHostNet`, next to the viewer's `MacNet`, which is a connected socket for one peer (`mac/net/net.blood:45`) | system |
| `pkg/who` | Three ways to ask a Mac's Tailscale | reading pure, asking system |
| `mac/door` | `DoorThread` as in `win/door/door.blood`, on a pthread and a semaphore of `mac/threads` | system |
| `mac/capture` | `ScreenCaptureKit`, screens, pointer | system |
| `pkg/annexb` | What Apple's encoder gives, turned into what goes over the wire, and which frames may be built on | pure |
| `mac/encode` | VideoToolbox and the layer `MacSource` | system |
| `pkg/keys` | `to_mac`, `MacTyping` | pure |
| `mac/hands` | `MacHands` and a noted injector | pure |
| `mac/sight` | Whether the screen may be seen and keys pressed now. Reading the signs is pure | pure, and asking is system |
| `mac/inject` | The real injector and the helper, alone, so that no test can press a key by mistake | system |
| `pkg/sim` | `ClipSource`: a recorded clip as a screen | pure |
| `mac/share` | The first program | joins |
| `mac/host` | The host as launchd starts it: state, permissions, lock, status file | joins |
| `mac/bundle`, `apps/app`, `mac/app` | plist, switch, words | joins |

`Pace` (`win/encode/room.blood:305`) and `History` (`win/encode/encode.blood:203`) are plain logic without Windows in them. `next_job` (`win/encode/room.blood:319`) works on `Desk`, the Windows room's shared record, so it first gets a small state of its own: what waits, what is
wished for, held, over, how many are out. What both hosts use then moves into `pkg/source`, in a change of its own (piece D1) that touches the Windows host and changes no behaviour.

```
namespace bloodmoon.sim

/// A recorded HEVC clip as a screen, over and over. Each frame builds on the one before, and the first is a complete picture with base 0. After `build_on` the clip begins again. Frame numbers only rise.
pub layer ClipSource(frames: Vec<Vec<u8>>, size: bloodmoon.picture.Size): bloodmoon.seams.HostSource needs { bloodmoon.seams.PacketClock }
```

It plays `mac/decode/clips/nvenc.clip` (640x360, each frame made from the one before), cut with `clip_frames` of `mac/decode/nal.blood`. So the apps of 0.4.0 can be tried before the encoder is there.

### The network

```
/// The host's socket at `at`. `bell` is a semaphore, and at most one ring of it waits. Port 0 in the address is refused, as in `WinNet`.
pub layer MacHostNet(at: std.sys.SocketAddr, bell: u64): bloodmoon.seams.PacketNet needs { HostSock } fails { NoSocket }

/// Rises when this Mac's addresses may have changed.
pub service Addresses { fn changes() -> u64; }
pub layer AddressWatch: Addresses needs { HostSock } fails { NoSocket }
```

Bound to this Mac's Tailscale IPv4 address and port 24870, never to all addresses, and to that interface with `IP_BOUND_IF` *(memory)*. A packet that can't be sent to one address is lost, and the socket goes on, as on
Windows. Error 49 is `AddressGone`: the program then opens a new socket with the same `Host`, and the session goes on.

**The bell.** Windows' event closes itself and holds one ring (`win/net/net.blood:70`). A semaphore counts: each ring lets one wait go (`mac/threads/threads.blood:41`), and the loop takes up to 64 packets after one wait (`apps/host/host.blood:172`), so the other rings would wake it for nothing.
So after each wait the semaphore is emptied without waiting, and only then socket, source and door are looked at.

### Who is calling

```
namespace bloodmoon.who

/// The open source `tailscaled`: a socket in the file system, whose other end must be root.
pub layer UnixApi: LocalApi needs { MacSock }
/// Tailscale's own download for the Mac: a port on 127.0.0.1 and a password in a file that belongs to root.
pub layer PortApi: LocalApi needs { MacSock, std.sys.Fs }
/// The App Store's Tailscale, or a person who may not read that file: Tailscale's own program.
pub layer ToolApi: LocalApi needs { std.sys.Process, Signed }
/// The first of the three that is there. For each question it reads the link and the password again: see section 7.
pub layer MacApi: LocalApi needs { MacSock, std.sys.Fs, std.sys.Process, Signed }

/// Whom this Mac belonged to in Tailscale when the person turned sharing on: the UserID, and the server that hands out UserIDs.
pub struct Owner { pub user: u64, pub control: str }
/// `TailscaleDoor`, which also refuses everybody while this Mac belongs to somebody else than `owner`.
pub layer OwnedDoor(owner: Owner): bloodmoon.seams.Door needs { LocalApi, Blocks }

/// Whether the program at `path` is signed by Tailscale's own team.
pub service Signed { fn is_tailscale(path: str) -> bool; }
```

### The screen

```
namespace bloodmoon.mac.capture

pub struct NoCapture { pub step: Step, pub code: i64 }

/// A picture of the screen. Whoever takes it gives it back, and there are few.
pub linear struct Shot { priv buffer: u64, pub shown_us: u64, pub ready_us: u64 }

pub service Screens {
    /// As the viewer hears them, with each one's number for the system next to it.
    fn list() -> Option<(bloodmoon.wire.ScreenList, Vec<Shown>)>;
    /// Rises when the list, a size or a place may have changed.
    fn changes() -> u64;
}
pub service Capture {
    fn open(display: u32, size: bloodmoon.picture.Size, chroma: bloodmoon.wire.Codec, pointer_in_picture: bool) fails { NoCapture };
    /// The newest picture. An older one that nobody took is given back.
    fn take() -> Option<Shot>;
    /// It ended by itself: the screen is gone, the permission is gone, or the person stopped it in the menu bar.
    fn is_over() -> Option<NoCapture>;
    /// The system says that the display is blank, so no picture comes.
    fn is_blank() -> bool;
    fn close();
}
pub service PointerDesk {
    fn place() -> Option<bloodmoon.wire.PointerPlace>;
    fn shape() -> Option<bloodmoon.wire.PointerImage>;
}
```

### The encoder

```
namespace bloodmoon.annexb

/// One compressed picture of Apple's, with 4-byte lengths, as the wire has it: start codes, and in front of a complete one its parameter sets.
pub fn write(mut out: Vec<u8>, sets: [Vec<u8>], data: [u8], complete: bool) fails { BadPicture }

/// Which frames came out, and what each one was made from.
pub struct Chain { .. }
pub fn Chain.new() -> Chain
/// Reads a frame that came out of the encoder. Gives its number and its `base`, or the reason not to send it.
pub fn Chain.came(mut c: Chain, data: [u8], token: Option<i64>) -> Link fails { NotSent }
/// The viewer has `good` and not what came after it.
pub fn Chain.build_on(mut c: Chain, good: u32)
/// The viewer has this frame and everything it was made from: it may be acknowledged. Nothing lost has to have come before.
pub fn Chain.has(mut c: Chain, frame: u32)
/// What to ask of the encoder next.
pub fn Chain.next(c: Chain) -> Repair

pub enum Repair { None, From(Vec<i64>), Complete }

namespace bloodmoon.mac.encode

pub service Encoder {
    fn open(size: bloodmoon.picture.Size, codec: bloodmoon.wire.Codec, rate: u16, bits_per_second: u32) -> Opened fails { NoCoder };
    fn encode(shot: u64, stamps: bloodmoon.picture.Stamps, repair: bloodmoon.annexb.Repair) fails { NoCoder };
    fn take() -> Option<Coded>;
    fn set_bitrate(bits_per_second: u32) fails { NoCoder };
    fn close();
}
/// The screen of this Mac. It asks `Sight` whether the screen may be seen, before each picture that it gives away.
pub layer MacSource(bell: u64): bloodmoon.seams.HostSource needs { bloodmoon.mac.capture.Screens, bloodmoon.mac.capture.Capture, bloodmoon.mac.capture.PointerDesk, Encoder, bloodmoon.mac.sight.Sight, bloodmoon.seams.PacketClock }

namespace bloodmoon.mac.sight

/// What the system says about the session. `.None` for what it doesn't say.
pub struct Signs { pub there: bool, pub on_console: Option<bool>, pub login_done: Option<bool>, pub user: Option<u32>, pub lock_key: bool, pub told_locked: bool }
/// True only for our own person's open session: see section 9.
pub fn may_be_seen(s: Signs, me: u32) -> bool

/// Locked, another person's session, or not known: all three are `false`.
pub service Sight { fn may_be_seen() -> bool; }
```

**What `MacSource` promises `apps/host`.** That loop answers each failed `start` or `next` with `Starting` and tries again each second (`apps/host/host.blood:185-191`), and it says `Showing` at each `Stream` (line 203). So, as `WinSource` with a guard (`win/encode/source.blood:57-59`):
- `start` returns at once. No screen, a screen that goes, capture that ends by itself and a lock are no errors: the source says what is so, and goes on trying by itself. It fails only for a codec or an encoder that isn't there.
- While `Sight` says no, it gives no `Stream` and no frame, and says `LockedHere` once. Then comes a new `Stream`, which says `Showing`, and a complete picture.
- It offers `Hevc444` only after the probe of section 5, also when `Wanted.codec` asks for it: the session hands on the viewer's own codecs and doesn't look (`pkg/session/host.blood:469-474`).
- A missing permission and the person's stop in the menu bar go to the program (`mac/host`), which ends as in section 2.

### Keys and mouse

```
namespace bloodmoon.keys

/// The virtual key code at a place, as an American Mac keyboard has it. The reverse of `mac_place`.
pub fn to_mac(usage: u8) -> Option<u16>
pub fn pad_to_mac(key: bloodmoon.wire.PadKey) -> u16

/// Turns the other keyboard's keys into a Mac's: see the table in section 6.
pub struct MacTyping { .. }
pub fn MacTyping.new() -> MacTyping
pub fn MacTyping.use_style(mut t: MacTyping, style: bloodmoon.wire.KeyStyle) -> Vec<MacKey>
/// `terminal`: a terminal is in front.
pub fn MacTyping.key(mut t: MacTyping, usage: u8, down: bool, terminal: bool) -> Vec<MacKey>
pub fn MacTyping.release(mut t: MacTyping) -> Vec<MacKey>
/// One event. `flags` is everything that is down with it, with left and right.
pub struct MacKey { pub code: u16, pub down: bool, pub again: bool, pub flags: u64 }

namespace bloodmoon.mac.hands

pub enum Act {
    Key(bloodmoon.keys.MacKey),
    Text(str),
    /// Points of the whole desktop. `held` makes it a drag.
    Move { x: f64, y: f64, held: Option<bloodmoon.wire.Button>, flags: u64 },
    Button { button: bloodmoon.wire.Button, down: bool, x: f64, y: f64, clicks: u8, flags: u64 },
    Scroll { across: i32, down: i32, flags: u64 },
}
pub service MacInjector {
    /// Apple's call gives no answer, so this has none either.
    fn send(act: Act);
    /// Whether the session still has it down. `.None` when nobody can say.
    fn is_down(what: Hold) -> Option<bool>;
    /// Whether a finger at the Mac itself holds it down.
    fn is_held_here(what: Hold) -> bool;
    /// Where screen `on` lies in points, and how many pixels a point has.
    fn screen(on: u16) -> Option<(f64, f64, f64)>;
    fn double_click_us() -> u64;
    fn terminal_in_front() -> bool;
    fn may_type() -> bool;
}
pub enum Hold { Key(u16), Button(bloodmoon.wire.Button) }
pub layer MacHands: bloodmoon.seams.HostInput, HandsCare needs { MacInjector, bloodmoon.mac.sight.Sight, bloodmoon.seams.PacketClock }
pub layer NotedMacInjector: MacInjector, Noted
```

`HandsCare` is as in `win/input/input.blood:23`, and the program calls `settle` in every round, from `Keeper.should_stop` (`win/share/share.blood:84`).

**The gate is in `MacHands`.** On Windows it is in Screen's own loop (`win/host/screen.blood:121,171-176`), and the shared loop has none (`apps/host/host.blood:143-145`). Before each event, and in `settle`, it asks `Sight` and `may_type`:
- No: everything held is let go of at once, and presses, moves, scrolling and text are dropped.
- **A release is never held back**, whatever `Sight` says.

**What "taken" means.** [`CGEventPost`](https://developer.apple.com/documentation/coregraphics/cgevent/post(tap:)) returns nothing, unlike Windows' `SendInput`. So a release is owed until the session says that the key is up, or a finger at the Mac itself holds it. It is looked at in the next round and not
at once, tried again at most every 250 ms, and once more right after unlocking or after the permission is back, before the first new press. Where the state can't be known, it is sent once at each of these moments.

## 4. Shared code, and why old viewers keep working

**A viewer of 0.4.0 needs nothing new.** It speaks wire version 4, finds port 24870, offers HEVC 4:2:0 (`apps/desk/session.blood:48-54`), and hears a stream, frames, a pointer and screens as from a PC. So the host is built and
proven against 0.4.0 first, and the new version is a separate piece.

**Version 5** adds three things. An item that a program doesn't know makes it refuse the whole packet, for ever (CONTRACTS.md, "Versions"), so none of them is ever sent below version 5. The hello's bytes are frozen
(`pkg/wire/hello.blood:3-4`) and stay as they are.

```
/// Host only, from version 5 on, before the first `Stream`.
Control.Computer(System)                 // item 9
pub enum System { Windows, Mac }

/// There is no picture, because the computer is locked and its lock screen can't be shown.
HostStatus.LockedHere                    // 6

/// Viewer only, from version 5 on: how the keys that follow are meant. `Pc` until something else is said.
InputEvent.Keys(KeyStyle)                // tag 7
pub enum KeyStyle { Pc, Mac }
```

- **`LockedHere`.** `.Locked` can't be used again: viewers of version 3 and 4 show it as "Someone else is using it". `said_to` (`pkg/wire/control.blood:79`) gets: version 1 and 2 hear `.Locked`, which meant
  locked then, 3 and 4 hear `.Starting`, 5 hears it as it is. Every exhaustive match needs the arm: `pkg/wire/control.blood:79,135,160,193`, `pkg/inner`, `pkg/session/host.blood:731-742`, `apps/host/host.blood:203`,
  `apps/app/look.blood:63-73`, `apps/app/app.blood:579`, `mac/show/sink.blood:362-364`, `win/show/sink.blood:364-372`, `win/encode/room.blood:357`, `win/encode/source.blood:237`.
- **Arms for `Computer`:** `pkg/wire/control.blood:123-143,145-177,180-204`, `pkg/session/host.blood:677-687`, `pkg/session/viewer.blood:507-521`. **For `Keys`:** `pkg/wire/input.blood:65-70,73-101,104-125`, `pkg/keys/held.blood:27-32,50-55`, `win/input/input.blood:70-88,133-138`.
- **`Keys` belongs to the input stream**, not to control. There it is in order with the keys, so no key can be taken in the wrong style. A viewer sends it only after `Computer(.Mac)`, and only the Mac app sends `.Mac`. The
  session remembers it as it remembers Caps Lock, and says `.Pc` to the hands at a new session if the last one said something else. Windows hosts never get it, and `WinHands` ignores it.
- **The style must not get lost.** When the connection breaks, the viewer blanks what wasn't confirmed (`pkg/session/viewer.blood:381`), and a resumed session isn't told `Computer` again (`pkg/session/host.blood:445-450`). So `Viewer` keeps the wished style and what `Computer` said, and puts `Keys` into the
  input stream at `Computer(.Mac)` and after each resumed `Connected`, before any key. The app's `MacKeyboard` changes its own style at the same moment, after letting go of everything, and not before.
- **`Keys` also counts while the viewer only looks.** Both sides drop input then (`pkg/session/viewer.blood:276`, `pkg/session/host.blood:654`), and the two streams don't wait for each other, so a `Keys` sent when looking ends could still be dropped. It presses nothing, so both let it through.
- `Viewer.input` checks against the agreed version, for every event (done in A1).
- Until the Windows host says `Computer(.Windows)`, a missing `Computer` means Windows at version 5 too. **Nothing is released between A1 and A2:** both call themselves version 5.

| Viewer | Host | What happens |
|---|---|---|
| 0.1.0 to 0.4.0 | Mac | Picture, pointer, keys in the PC style. While locked: "Locked", or for 0.3.0 and 0.4.0 the word for starting. From a Mac: Command+C and Command+V don't copy and paste in a terminal, see section 6 |
| new, on Windows | Mac | The same, and "Locked" |
| new, on a Mac | Mac | The same, and Command is Command |
| new | Windows, any version | As before. No `Computer` from an old one means Windows |

**No change in the rest of the protocol, and two rules for the source** that the session already has:
- A frame with `encoded_us < shown_us` counts as broken: the session drops it, cuts, and asks for a repair (`pkg/session/picture_out.blood:95-104`). Apple gives the time at which a picture *will be* shown, so that could go on for
  ever. `MacSource` never gives a `shown_us` later than `encoded_us`.
- After `build_on(good)` every frame with `base > good` is dropped without a word. So `base` must be true, and the next section reads it from the frame itself.

**The app:** `Act.Share` is there and the Mac drops it (`mac/app/main.blood:172`). The switch sits 8 points from the left (`apps/app/look.blood:292-300`), under the Mac's three window buttons, and `State.bar` tells the title bar only
about the buttons on the right (`apps/app/place.blood:152-165`), so a press would move the window. Both get the left side too. Words: "Share this Mac", "On that Mac…", and no word about NVIDIA.

## 5. The picture

### Taking it

| Setting | Value | Why |
|---|---|---|
| Size | `StreamConfig.size`, both sides made even | Capture scales, so the encoder gets what it announces |
| Pixels | `420v` for 4:2:0, `BGRA` for 4:4:4 | [pixelFormat](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/pixelformat) *(study)*: no 4:4:4 among them |
| Colour | `colorMatrix` BT.709, `colorSpaceName` sRGB, no HDR | The colours that we announce already |
| `minimumFrameInterval` | 0, and our own `Pace` | A third party lost 7 of 60 pictures with 1/60: [report](https://github.com/dollarkillerx/NexaDesk/blob/main/docs/spikes/M0-report.md) *(study)*. Compare 0, 1/120 and 1/60 **(Mac)** |
| `queueDepth` | 6 | We hold at most 1 kept, 2 waiting and 3 in the encoder. Holding all of them stops capture: [WWDC22](https://developer.apple.com/videos/play/wwdc2022/10155/) *(study)* |
| Pointer in the picture | no | It goes on its own, as from Windows. Way B below |
| Sound | no | |

Only pictures with status complete or started count. `shown_us` is our clock now, minus how long ago [`displayTime`](https://developer.apple.com/documentation/screencapturekit/scstreamframeinfo/displaytime) was, and never later than now. Two clocks, so
it is worked out for each picture.

**A display that sleeps** gives none: capture then says [blank](https://developer.apple.com/documentation/screencapturekit/scframestatus). Windows had the same trap (LOCKSCREEN.md, "Display off"). So `start` turns the display on when the Mac is unlocked, with `IOPMAssertionDeclareUserActivity`
("causes the display to power on", [IOPMLib.h](https://raw.githubusercontent.com/alexey-lysiuk/macos-sdk/main/MacOSX26.5.sdk/System/Library/Frameworks/IOKit.framework/Versions/A/Headers/pwr_mgt/IOPMLib.h)), then keeps it on with `kIOPMAssertPreventUserIdleDisplaySleep` until `stop`. While it stays blank the viewer hears `Starting`. Question 0.6.

**Screens.** The number is made from the display's UUID, so that it is the same after plugging it in again. Labels are counted. Sizes are in real pixels, left and top in points: they only put the buttons in order. The list is said
before the first `Stream`.

**Pointer.** Way A: place from `CGEventGetLocation`, image from `NSCursor.currentSystem`, sent when it changes, at most 10 new ones a second. Apple marks it as deprecated in macOS 27.0 and points to `showsCursor`:
[Apple](https://developer.apple.com/documentation/appkit/nscursor/currentsystem). Way B: the pointer is in the picture, and shape 0 is sent. The host uses B by itself when A gives no image. Never a private call.

### Making it small

Codecs: `Hevc420`. `Hevc444` joins after the probe below. **No H.264:** the Windows viewer can't decode it (`win/decode/decoder.blood:36-41`) and every Mac we support decodes HEVC.

| VideoToolbox | Value |
|---|---|
| At opening | `EnableLowLatencyRateControl`, `RequireHardwareAcceleratedVideoEncoder` |
| Must be taken, else no encoder | `RealTime`, `ProfileLevel` HEVC Main auto, `AllowFrameReordering` false, `ExpectedFrameRate`, `AverageBitRate`, primaries and matrix BT.709, transfer sRGB |
| Tried, and noted when refused | `EnableLTR`, `MaxKeyFrameInterval` 7200 or more |
| Refused in low latency *(measured)* | `PrioritizeEncodingSpeedOverQuality`, `AllowOpenGOP`, `MaximumRealTimeFrameRate` |
| Never | `DataRateLimits` ([Chromium: not together with low latency](https://raw.githubusercontent.com/chromium/chromium/main/media/gpu/mac/vt_video_encode_accelerator_mac.mm) *(study)*), constant or variable bitrate modes, `MaxFrameDelayCount`, `BaseLayerFrameRateFraction`, look-ahead |

All are in Apple's header: [VTCompressionProperties.h](https://raw.githubusercontent.com/alexey-lysiuk/macos-sdk/main/MacOSX26.5.sdk/System/Library/Frameworks/VideoToolbox.framework/Versions/A/Headers/VTCompressionProperties.h). The most bitrate a viewer can wish for stays 40 Mbit/s.

**What comes out.** Lengths become start codes. VPS, SPS and PPS go in front of each complete picture. A frame gets its number when it comes out, because the encoder may drop one. Then the host runs `Hevc.plan` of `pkg/stream/plan.blood:248` over
it, as a viewer does:
- `base` is the newest frame that it really uses, and 0 for a complete picture. What we asked of the encoder doesn't count.
- If the SPS says another size, colour, depth or chroma than we announced, nothing is sent and the next choice is tried. The Windows viewer would refuse it (`win/decode/decoder.blood:105-122`), and a Mac viewer would show a wrong curve without a word. So the curve is compared too.

### After a loss

Measured on an M5 Max with macOS 27.2.1 (`docs/proofs/macencode.md`), and the reason for the first two rules:

1. `build_on(good)`. To be trusted are `good` and everything that it was made from, if it is at most 15 frames older than `good`: viewers on a Mac remember 16 (`mac/decode/decode.blood:22`).
2. `ForceLTRRefresh` only when one of these is a long-term frame whose token we have **and** which the encoder still keeps, by `refs` in `Hevc.plan` of the newest frame that came out. Only such tokens are named, at most 16, because the encoder reads no more. A small frame.
   A refresh that the encoder can't do gives a complete picture that looks right, and then frames that no viewer can decode.
3. Else `ForceKeyFrame`. A large one, and always right. Also when the frame that comes out uses anything else, when a complete picture comes in answer to a refresh, and after **any** failure of `Hevc.plan` on our own encoder's output, `Damaged` as well as `NoReference`.
4. On a still screen the kept picture is encoded again at once.

**Small repairs need to hear of arrivals all the time.** The encoder keeps 6 pictures at 4K and at 1080p up to 20 Mbit/s, and 12 to 16 at 720p, 5K and 1080p from 30 Mbit/s on. Until something is acknowledged, a long-term frame comes only about each 10th to 40th. So at the common sizes an acknowledgement has to be back within about 5 frames, or the repair is a complete picture. The reports of `pkg/wire/report.blood` may be the source for it; `Chain` takes such news (`has`), and whether the session hands it on is decided with measured losses at step P.

**The encoder leaves out pictures by itself** when the bitrate is tight, up to six after a complete one. When the last one was left out, `MacSource` encodes the kept picture again, or a still screen stays old.

**A still picture gets sharper** as on Windows: 2.5 frame times after the last change, then every frame time, at most 12 times (`win/encode/threads.blood:336,443`), always with the `shown_us` of the picture itself.

### Full colour

No page of Apple's promises 4:4:4 from the hardware encoder in the low-latency mode. [A question on Apple's forum](https://developer.apple.com/forums/thread/837412) and [Chromium's change](https://github.com/chromium/chromium/commit/3eaf2f4e5259ef902a25920f85794d2ab4805c4e) say it works on some *(study)*.
So the host tries it once at the start, without a viewer: convert one made-up picture from BGRA to `444v`, encode it with the profile `HEVC_Main444_AutoLevel` and hardware required, and look whether the SPS says 4:4:4. Only then it offers `Hevc444`. (Whether it was hardware can't be asked in low latency: -12900.)
On an M5 Max it works, as fast as 4:2:0 and with long-term frames. Other chips are open.

**Above 4K low latency is too slow for 60 pictures a second.** On an M5 Max a picture takes 5.5 ms at 1080p, 15.1 ms at 4K, 25.9 ms at 5K (38 a second) and 38.1 ms at 6K (26 a second); several at once don't help. The normal mode takes 11.7 ms at 5K and 15.8 at 6K, but has no long-term frames. First build: a screen above 4K is captured at a size that low latency manages at the wished rate, and the normal mode is compared at step P.

High quality wishes for `Hevc444`. Without it `MacSource` takes 4:2:0 and `PictureUse` says so. No viewer needs a change.

## 6. Keys

The viewer sends places, as today. The host turns them into a Mac's. **In the PC style** (every viewer but the new Mac app):

| On the other keyboard | On the Mac |
|---|---|
| Ctrl with A C F S V X Z, with or without Shift. N O P T W: section 12 | Command with that key |
| Ctrl and a click | Command and a click |
| Alt+Tab, and Alt held | Command+Tab, and Command held |
| Ctrl with anything else | Control |
| Alt, right Alt | Option, right Option |
| Windows key | Command. So Windows+Space is Spotlight, Windows+Q quits |
| Shift, letters, digits, F1 to F20, arrows, Home, End, Page keys | The same place |
| Backspace, Delete | Delete, Forward Delete |
| Insert | Help |
| Number pad with digits | The pad's digits |
| Number pad without | End, Down and so on. Num Lock is never pressed |
| Menu key, Print Screen, Pause, media keys | Menu key as it is. F13 and F15 for Print Screen and Pause, as Apple's table has them. The rest nothing |
| Caps Lock | On or off as the viewer says: a flag on each event, the key itself is never pressed |
| `Text` | Written as it is, one visible character at a time |

- **In a terminal** Ctrl stays Control, or Ctrl+C couldn't stop a program. Windows key+C copies there. The host looks at the program in front: Terminal, iTerm2, and a short list in the code. It learns of a change through the main run loop (section 2), so for a moment after a change it may
  still be the old one. **A terminal inside an editor counts as the editor**, and gets Command. RUNNING.md says so.
- Ctrl goes down as Control first. When a listed key follows, it is lifted and Command goes down. At the next key that isn't listed it goes back.
- **In the Mac style** nothing is exchanged: Command is Command, Control is Control. The viewer then sends Command at once, and Cmd+L too. Cmd+Q still leaves and Control+Cmd+F is still full screen on the viewer's side
  (`pkg/keys/keys.blood:83-87`).
- The Mac app of 0.4.0 turns Command with A C F S V X Z into Ctrl (`pkg/keys/keys.blood:57-60`) and sends Command as the Windows key otherwise. Both end as Command here, **but not in a terminal:** there its Command+C is Ctrl+C and stops the program, and Command+V doesn't paste. The host can't tell it from a real Ctrl+C, and isn't told that a viewer of 0.4.0 is a Mac.
  Only the new Mac app mends it.
- `to_mac` is found by searching `mac_place`, so the two can't disagree, and by a short list for what no Mac key leads to: 0x68 to 0x6A are F13 to F15, which a Mac sends as Print Screen, Scroll Lock and Pause (`pkg/keys/mac.blood:94-96`), and 0x59 to 0x63, the pad without
  Num Lock (`pkg/keys/pc.blood:69-74`), are End, Down, Page Down, Left, nothing, Right, Home, Up, Page Up, Help, Forward Delete. Each other key that a PC can send and a Mac doesn't have is on a written list. On a European keyboard the two places that Macs exchange go through `plain_code`.

**Mouse.** A pixel's middle, divided by the screen's scale, plus the screen's corner. Moving with a button down is a drag event. The host counts clicks itself (the Mac's own double-click time, within 4 points), because a Mac program reads the count from the
event. Scrolling: 120 a notch is 40 points, in pixel units, the remainder is kept, and sideways is turned round.

**How they are sent.** `CGEventPost` at the session's tap, from an event source with a private state: Apple names it for [remote control programs](https://developer.apple.com/documentation/coregraphics/cgeventsourcestateid). Every event carries all its flags with left and right. Repeats are marked.

## 7. Who may come in

**The rule is the one in `pkg/who` and doesn't change:** a device of the same Tailscale person, no tag, not shared in, not blocked, not this Mac. No answer is a no. Asked again every 2 seconds, and after 10 seconds without a clear answer the session ends
(`pkg/session/host.blood:32-34`).

Tailscale comes in [three kinds](https://tailscale.com/docs/concepts/macos-variants) for a Mac. Asked in this order, for the four questions of `pkg/who` and nothing else:

| Kind | Where | What must be so |
|---|---|---|
| Open source `tailscaled` | `/var/run/tailscaled.socket` | The other end is root |
| Tailscale's own download | Port: where the link `/Library/Tailscale/ipnport` points. Password: `sameuserproof-ro-PORT`, or else `sameuserproof-PORT`, next to it ([source](https://raw.githubusercontent.com/tailscale/tailscale/main/safesocket/safesocket_darwin.go)) | Link, file and folder belong to root. The first file only reads, is for everybody, and only newer versions have it. The second can also change things, and is for root and administrators. We take the one that can do less |
| App Store, or neither file can be read | `/Applications/Tailscale.app/Contents/MacOS/Tailscale` with `TAILSCALE_BE_CLI=1`: `status --json --peers=false`, `whois --json ADDRESS` | Signed by Tailscale's own team, ends with 0 |

- The tool's answer has no HTTP around it. Its layer puts `HTTP/1.0 200 OK` in front, so `judge` and `body` stay one piece of code for both systems. Nothing but an end with 0 gets that line.
- 256 KB for an answer, as on Windows. **Time: a viewer's list waits 900 ms** (`apps/desk/find.blood:9`), and the host answers it only after `Door` has said yes (`pkg/session/host.blood:351-361`), which is two questions one after the other, `status` and `whois` (`pkg/who/who.blood:51-58`). A Mac that is later
  than that looks as if it weren't shared, and a click opens the help for adding a computer (`apps/app/app.blood:263`). So both questions together, and the look at the signature, must stay well under 900 ms. With the tool each question is a program that starts. If that is too slow (piece I
  measures it), `ToolApi` looks at the signature once for each file (same file, size and time of change) and remembers this Mac's own `status` for at most 5 seconds. `whois` is always fresh.
- **Never** `/usr/local/bin` or `/opt/homebrew/bin`, where `mac/app/find.blood` looks for the list: a program of the person's can write there. For the list that is fine, for this it isn't.
- **The owner is fixed when the person turns the switch on.** The rule compares a caller with whoever this Mac belongs to *now* (`pkg/who/who.blood:119-141`). A program of the person's could sign this Mac in to another account (`tailscale switch`, `tailscale login --auth-key`:
  [Tailscale](https://tailscale.com/docs/reference/tailscale-cli)), and that account's devices would get the screen and the keys, which the program itself may not have. So the click stores the `Owner`, and when this Mac belongs to another one, the session ends, the port is shut, and the switch asks again.
  The server belongs to it (`ControlURL` in `prefs`), because another server can hand out any UserID. Whether the tool can say it: piece I. If not, SECURITY.md names the gap.
- **Where the owner is kept:** in the data protection Keychain, for programs with our signature only ([TN3137](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains)), not in a file that each program of the person's can write. Missing or unreadable means: nothing is shared. Only the click in the window writes it.
  Whether an agent reads it, and what our signature must carry for it: 0.3.
- **The port can be imitated.** It is a port on 127.0.0.1, and after Tailscale has ended any account on this Mac can take it and answer yes to everything. Tailscale's own source says that the files may be out of date. So: link, password and their owner are read again for each question.
  If the port changed between `status` and `whois`, the answer is no. After `AddressGone` nothing that was remembered counts any more. What is left: Tailscale's program crashes, its address stays, and the port is taken before the link is new. Piece I looks whether the
  system says whose the listening socket is (`net.inet.tcp.pcblist_n`, *(memory)*); then it must be root's. If not, SECURITY.md names it.
- **Weaker than on Windows:** `blocked.txt` belongs to the person, so each program that runs as the person can change it. SECURITY.md has to say so.
- `Blood Moon block ADDRESS` in a terminal blocks a device, as on Windows.

## 8. Permissions

**Nothing is asked before the person turns the switch on**, and the host asks, not the window: macOS remembers the program that asked. Nothing is shared, and the port stays shut, until both are there.

| Moment | macOS asks for | Our call | Name in System Settings |
|---|---|---|---|
| Switch on | To run in the background: a note, or the switch under Login Items when the person had turned it off (`requiresApproval`) | `register()`, `status` | General, Login Items |
| Right after | To record the screen | [`CGRequestScreenCaptureAccess`](https://developer.apple.com/documentation/coregraphics/cgrequestscreencaptureaccess()) | Screen & System Audio Recording |
| When that is there | To press keys and move the mouse | [`CGRequestPostEventAccess`](https://developer.apple.com/documentation/coregraphics/cgrequestposteventaccess()), never `AXIsProcessTrusted` | See below |
| After the yes | Nothing. The host ends with 75 and launchd starts it again, because a yes may count only for a new process | `CGPreflight…` of both | |
| From time to time | Whether it may go on recording. macOS 15: [about every month](https://www.macrumors.com/2024/08/15/macos-sequoia-screen-recording-app-permissions/) *(study)* | | Later versions **(Mac)** |
| First packet, if the firewall is on | Whether to accept connections *(memory)* | | Network, Firewall |

The second one has had three names:

| macOS | Name | What the person chooses |
|---|---|---|
| 15, 26 | Accessibility | On |
| 27.0 to 27.2 | Device Control and Data Access | On |
| 27.3 and later | [System & App Protection Override](https://support.apple.com/en-gb/149699) | "Bypass System Protections", not "Choose Apps": with a list of apps the mouse works in some windows only |

- **27.3 makes this a hard question.** Apple's text says such an app can control everything and see every key. We say in one line why we need it. Permissions given before 27.3 stay. macOS shows a sign while an app controls others this way.
  [Release notes](https://developer.apple.com/documentation/macos-release-notes/macos-27_3-release-notes). The entitlements that Apple announces there are for backup and assistive programs, not for us.
- **The question may not come at all.** TeamViewer tells people on 27.3 to press + and add the program by hand, and not to take "Choose Apps" ([page](https://www.teamviewer.com/en/global/support/knowledge-base/teamviewer-remote/remote-control/remote-control-a-mac/)). A developer reports that with access to some apps only, `CGPreflightPostEventAccess` says no and
  `CGRequestPostEventAccess` shows nothing ([forum](https://developer.apple.com/forums/thread/866283), no answer yet). So the switch never waits for a question: it opens the pane, names the app to add and the choice to make, and goes on looking. A program can't tell "missing" from "only some apps", so one
  sentence covers both. Apple's page says that a limited app must first be taken out of the list, and that the Mac's password is needed.
- **A third pane, Remote Desktop,** may be needed from macOS 14 on so that screen recording isn't asked again. A program can't find out whether it is on: [another maker's page](https://docs.jumpdesktop.com/connect/macos-permissions/). **(Mac)**
- **No question about the local network.** Apple's text leaves VPNs out of "local network", and receiving needs no permission anyway: [TN3179](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy). Agents are not exempt as daemons are, so the socket must never send to another address.
- **No Input Monitoring.** We listen to nobody's keys.
- Permissions hang on the signature ([TN3127](https://developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements)). `scripts/build-app.sh` signs ad hoc, so each such build would be a new program to macOS. Trials need a Developer ID.
- **The entitlement** [`com.apple.developer.persistent-content-capture`](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.persistent-content-capture) is for remote desktop programs. The owner asks Apple for it with a form. It goes into a build only when the provisioning profile
  that allows it is there: without it macOS won't start the app *(memory)*.

**If a permission goes away**, the host says goodbye, and the switch says which one is missing, with a button to that pane. For the picture the sign is capture's own error `userDeclined` (-3801), and not `CGPreflightScreenCaptureAccess`, which may keep its first answer as long as the process lives *(study)*. `userStopped` (-3817) is the
person's stop in the menu bar. **When the permission to press keys is taken away while a key is down, we may no longer let go of it.** The release stays owed, and the switch says that a key may still be down and that pressing it once at the Mac helps. Question 0.5.

## 9. What ends a session safely

| What happens | What the host does |
|---|---|
| The viewer is silent, another device takes over, the device is blocked | `release_all`, as on Windows (`pkg/session/host.blood:265-269`) |
| Another screen, or the screens change | `release_all`, a new stream, a complete picture |
| The Mac is locked, or another person's session comes | No picture, no press, no move, no text. `release_all` at once, and what wasn't let go of comes first after unlocking. Not known counts as locked |
| Capture ends by itself, a screen goes, the Mac wakes up | `MacSource` tries again each second by itself, without an error |
| The display sleeps when a viewer comes | It is turned on, if the Mac is unlocked. Section 5 |
| The person stops it in the menu bar | The same as switching off: the host writes `off`, so it stays off after the next sign-in |
| Switch off, update | Goodbye, `release_all`, then the end with the code of section 2 |
| SIGTERM: sign-out, or switched off under Login Items | The same. The handler only sets a flag and rings the bell. launchd sends SIGKILL after a while, and then the helper lets go |
| The host hangs when it is switched off, or is killed | The helper lets go |
| This Mac belongs to another Tailscale account | The session ends, the port is shut, the switch asks |
| Tailscale stops | The address is gone. 10 seconds of grace, `release_all` |
| A release isn't seen to work | It stays owed and is tried again: section 3 |
| The host crashes | The helper lets go, and launchd starts the host again after up to 10 seconds |

**Locked.** Apple has no documented way to ask. Its [CGSession.h](https://raw.githubusercontent.com/alexey-lysiuk/macos-sdk/main/MacOSX26.5.sdk/System/Library/Frameworks/CoreGraphics.framework/Versions/A/Headers/CGSession.h) has keys for the user, the console and the finished sign-in, and none for a lock. So the screen may be seen only when **all** of this is so:
- `CGSessionCopyCurrentDictionary` gives a dictionary, `kCGSessionOnConsoleKey` and `kCGSessionLoginDoneKey` are there and true, and `kCGSessionUserIDKey` is our person.
- `CGSSessionScreenIsLocked` isn't in it. People report that it is there only while locked ([Jamf](https://community.jamf.com/t5/jamf-pro/run-policy-only-when-the-user-session-is-not-locked/m-p/257742/highlight/true)).
- The notification `com.apple.screenIsLocked` didn't come, or `com.apple.screenIsUnlocked` came after it. Both only reach a main run loop *(study)*.

The dictionary is read for each picture and for each batch of keys, not once a second. `kCGNotifyGUIConsoleSessionChanged` tells of a change of users. **What this can't do:** the lock key is missing both when the Mac is unlocked and when Apple gives it another name. Then only the notification is left. So
each new macOS version is tried by hand (step R), and SECURITY.md says that this rests on something that Apple doesn't promise.

**After a crash** keys could stay down, and we write no key to a file, as SECURITY.md already says of the window on Windows. That is what the helper is for. It needs the same permission as the host, and whether it has it is part of 0.3. If not, the next host looks once: a key or button that is down for the
session and up for the hardware gets its release ([`CGEventSourceKeyState`](https://developer.apple.com/documentation/coregraphics/cgeventsource/keystate(_:key:)) for both states). After a forced switch-off there is no next host, so then the window must say that a key may be down.

While somebody watches, the host keeps the screen from sleeping, and so from locking itself, without a limit, as on Windows. While sharing is on and the Mac has power, it keeps the Mac from sleeping by itself. A closed lid still sleeps.

## 10. Order of building

For every piece: whoever builds it runs **only the tests named in its row**, as `blood test PACKAGE -k TEXT`, for example `blood test bloodmoon.wire -k "only version 5"`. No whole suite, no whole test file, no build of the app or the setup. The lead runs those once, at the end, on both computers.

### 0. Six answers first

They can change the design, and each is one small program or one letter.

| | Question | How | Mac? |
|---|---|---|---|
| 0.1 | Can our viewers read what Apple's encoder makes? | A short clip, 4:2:0, with one long-term repair, put into `mac/decode/clips`. Then `pkg/stream` "a clip of Apple's encoder is understood, and each frame names what it is made from", and the Windows decoder's trial with a real card | Mac to make it, then any |
| 0.2 | What does capture give while the Mac is locked, and do keys arrive? macOS 15, 26 and 27 | A program that counts pictures and types into a test account. If both work on all three, the host says `.LockScreen`, which every viewer since 0.3.0 knows, and SECURITY.md gets a Mac's part about passwords. Also: a key that is held while the Mac locks, and while users are switched. Does its release work then, and after unlocking? And what do the signs of section 9 say on each version? | yes |
| 0.3 | For whom do permissions count when launchd starts the bundle's own program, and how many entries appear? Does the helper have them too, and does it outlive a host that launchd kills? Can the agent read the Keychain item of the window? | A signed bundle with nothing but the two questions, a pipe and one item. On 27.3 with a fresh permission, not one from before | yes, Developer ID |
| 0.4 | The entitlement | The owner sends Apple's form | no |
| 0.5 | The permission to press keys is taken away while Shift is down: what stays down, what does `CGPreflightPostEventAccess` say in the running process, and does a release help when it is given back? Does the session's state see our keys at all? | The program of 0.2, in a test account | yes |
| 0.6 | The display sleeps, with and without a password wanted: does `IOPMAssertionDeclareUserActivity` turn it on, and what does capture say? macOS 15, 26 and 27 | The same program | yes |

### 1. Without a Mac

**First these two, one after the other** (done; the shared state is `bloodmoon.source.Turn`, and three of D1's tests live in `bloodmoon.source` now), because both touch `win/encode/room.blood`, and the rest needs the first one's types:

| Piece | Package | Tests |
|---|---|---|
| A1. Version 5's types, their parser and writer, and every arm of section 4, in the Windows host too | `pkg/wire`, and the files of section 4 | wire: "only version 5 knows what computer it is, the keys' style, and a lock that can't be shown"; `win/encode`: "a status is told once" |
| D1. What both hosts use moves, without a change of behaviour | `pkg/source`, `win/encode` | The ones that are there: "the newest picture replaces one that still waits, and its texture is free again", "a complete picture is made once for each wish, also when the screen rests", "while it is held nothing is encoded, and then the newest picture is", "stopping comes before everything", "an older frame serves as base only while the encoder has it", "fewer pictures than the screen shows come evenly, and a lost one is mended at once" |

**Then these, all at the same time:**

| Piece | Package | Tests |
|---|---|---|
| A2. Version 5 in the session | `pkg/session` | "a viewer of 0.4.0 and a Mac understand each other", "the style of the keys comes before the key that it is for", "a new session begins with the PC's keys", "the style is said again after a break", "the style is heard while only looking, and nothing is pressed" |
| B. Key table | `pkg/keys` | "each place that a Mac has leads back to its key", "each key that a PC can send has a Mac's key or is on the list of those without", "Ctrl with a listed key is Command, and every other one stays Control", "in a terminal Ctrl stays Control", "Alt+Tab holds Command until Alt is up", "in the Mac's style nothing is exchanged", "whatever is pressed on a PC, nothing stays down on the Mac at the end" |
| C. Hands and sight | `mac/hands`, `mac/sight` | hands: "two clicks are a double click only when they are quick and close", "a move with a button down is a drag", "three notches scroll 120 points, and nothing is lost in between", "a release stays owed until the key is seen to be up", "a key that a finger at the Mac holds isn't owed", "nothing is pressed without the permission", "nothing is pressed while it is locked", "locking lets go, and what wasn't let go of comes first after unlocking"; sight: "only our own open session may be seen", "what the system doesn't say counts as locked" |
| D2. Frames | `pkg/annexb` | "lengths become start codes, and a length that is too long is refused", "a frame's base is what it really uses", "after a loss only what the viewer has is built on", "a frame older than fifteen isn't built on", "another size than the announced one isn't sent", "a picture is never shown after it was encoded" |
| E. Tailscale's answers | `pkg/who` | "the port and the password count only when root owns them", "the password that can only read is taken first", "another port between the two questions is a no", "the tool's answer counts only when it ended well", "a Mac's Tailscale that doesn't answer lets nobody in", "another Tailscale person on this Mac ends the sharing", "the same number from another server is another person", "only the four questions reach Tailscale" |
| F. App | `apps/app`, `mac/input`, `mac/bundle`, `mac/host` (files and ends) | app: "on a Mac the switch is beside the window's buttons, and a press on it doesn't move the window", "the switch names the permission that is missing", "the switch says off only when the host is gone"; bundle: "the host's own description names the program in the bundle"; host: "without a wish nothing is shared", "a wish of off outlives a switch-off that broke in the middle", "each end has its code", "an old status of a living host isn't off", "half a status file counts as none" |
| X. A clip as a screen | `pkg/sim` | "the clip's frames name what they are made from, and a loss begins it again" |

C uses only `MacTyping`'s signature, so it doesn't wait for B.

### 2. On a Mac, at the same time

| Piece | Package | Tests, all **(Mac)**, no window and no sound |
|---|---|---|
| G. Socket | `mac/net` | "no other program can listen at the same address", "a packet that can't be addressed is lost, and the socket goes on", "a wait ends with a packet or on time", "a socket whose address is gone says so", "a hundred packets leave at most one ring behind" |
| H. Door thread | `mac/door` | "a slow answer doesn't hold up the picture", "one answer for each question" |
| I. Asking Tailscale | `pkg/who` | "a program that isn't Tailscale's isn't asked". By hand, for each of the three kinds, also for a person who isn't an administrator: how long `status`, `whois` and the signature take together (well under 900 ms), whether each can say the server, whose the listening socket is, and what happens at `tailscale switch` |
| J. Capture | `mac/capture` | "a display keeps its number". By hand, with the permission: pictures a second, times, 5K and 6K |
| K. Encoder 4:2:0 | `mac/encode`, after D | "made-up pictures come out as HEVC that our own decoder takes", "after a lost frame the next one builds on what is left", "a new bitrate needs no complete picture", "a still picture gets sharper and then rests", "locked before the first picture, the viewer hears Locked and not Starting", "without the proof full colour isn't offered, also when it is wished for". The last two with made-up parts |
| L. Injector and helper | `mac/inject` | "when the pipe closes, the helper lets go of what is down", with the noted injector. The real one never runs by itself: it would press keys. By hand in a test account |
| M. Pointer | `mac/capture` | "an image is at most 256 on a side, and its alpha is straight". By hand: way A on 15, 26, 27 |

### 3. Joined, one after the other

| Step | Proven by | Needs |
|---|---|---|
| N1. `mac/share` with `SimSource` | `mac/share`: "a viewer on this Mac sees the pattern", with `SimSink` and a made-up `Door`, because the real one refuses this computer (`pkg/who/who.blood:52-54`). Then `mac/view count` from another Mac, if there is one | G, H, I |
| N2. `mac/share` with `ClipSource` | The Mac app 0.4.0 and the Windows app 0.4.0 over Tailscale: **the list shows the Mac as open**, and the clip moves | N1, X |
| O. Stop `mac/share` for 4 seconds | The same session goes on | N2 |
| P. The real screen, input noted | Windows viewer 0.4.0: picture, pointer, screens, loss, and a display that was asleep | N2, J, K, M, 0.6 |
| Q. `--inject` | By hand in a test account: the table of section 6 from a PC and from a Mac. Command+C of the Mac app 0.4.0 in a terminal. Ctrl+C right after changing between a terminal and another program | P, B, C, L, 0.5 |
| R. Agent, switch, permissions, lock, crash | Signed build: each row of sections 8 and 9 by hand, on 15, 26 and 27.3. Also: an update while sharing; the window closed in the middle of switching off; stopped in the menu bar, then a new sign-in; Shift held, the host frozen, switched off; the port taken by another account | Q, F, 0.2, 0.3 |
| S. Version 5 in the apps | New and old viewers with new and old hosts: the table of section 4 | R, A2 |
| T. 4:4:4 | `mac/encode`: "full colour is offered only when the encoder proved it". Loss with and without long-term frames, measured | P |
| U. Texts | CONTRACTS.md (version 5), SECURITY.md (section 11), README.md, RUNNING.md | S |

Then the lead: everything once, on both computers, and the release.

## 11. What SECURITY.md has to say

- The code that reads packets runs as the person, in one process with the screen and the keys. That process tells its helper over a pipe which keys are down, and nobody else can read along.
- A program of the person's can turn sharing on again after the person had it on once, unblock a device, or stop the host. It can't choose who comes in: sharing is tied to the Tailscale account that the Mac had at the person's click, as far as section 7 reaches.
- Whoever is let in can also answer a question for an administrator, and sees everything that the person sees, while the Mac is unlocked.
- **While somebody watches, the Mac doesn't lock itself.** A viewer that is left open leaves an unlocked Mac standing in its room.
- **On a Mac with several accounts, another account can pose as this Mac.** Port 24870 is free for everybody while nothing is shared, before the person signs in, and after a crash, and a viewer knows a computer only by its Tailscale address. Who holds the port gets what is typed. Also, of two
  accounts that both share, the first one wins. A key of its own for each host, which viewers remember, would end this, for both systems. It isn't in the first version.
- **Another account can't** read our files or the Keychain item, or ask the host for anything. It can imitate Tailscale's port in the gap that section 7 names.
- A key can stay down when the permission is taken away while it is pressed.
- No log and no file says which keys are pressed.
- While the Mac is locked nothing is shown and nothing is typed. That it is locked we know from signs that Apple doesn't promise.
- What a stranger gets: silence. The port is open only on the Tailscale address.

## 12. Not proven

**By anyone on a Mac with our code: everything.** In detail, the largest risks first:

1. Apple's HEVC in our reader and in Windows' decoders: **answered, yes, for an M5 Max with macOS 27.2.1 and two NVIDIA cards**, colours included (`docs/proofs/macencode.md`). Open for other chips and for macOS 15 and 26.
2. Permissions of an agent that is the bundle's own program (0.3). What macOS 26 and 27 do at the repeated question: whether the picture stops, and how often it comes. Whether the Remote Desktop pane helps.
3. Long-term frames: whether each chip takes `EnableLTR`, when a token comes, and whether a refresh uses only what was acknowledged. If not, every repair is a complete picture.
4. 4:4:4 in hardware, in low latency, for each chip.
5. Speed at 5K and 6K, the interval 0, and whether 6 buffers are enough.
6. The lock screen: what capture gives there and whether keys arrive. Our sources disagree, and the login window has [questions of its own](https://developer.apple.com/forums/thread/768146) *(study)*.
7. Whether events from a private source count as down in the session's state (0.5). The owed releases and the look after a crash need it.
8. Caps Lock as a flag only, above all in password fields. Else `IOHIDSetModifierLockState` *(memory)*.
9. What keyboard type the Mac assumes for our events on European keyboards, and our marked repeats.
10. `NSCursor.currentSystem` from an agent, and on 27.
11. The three kinds of Tailscale: whether the tool answers both questions within 900 ms, whether it can say the server, and whether `whois --json` has the fields that `judge` reads.
12. `IP_BOUND_IF` on Tailscale's interface, and the firewall's question.
13. That `pkg/who` and the other shared packages link into a Mac program, and how much of `mac/` the check on Windows reads.
14. The Keychain item between window and agent, and the helper's permission (0.3).

**For the owner to decide:**
- Whether N, O, P, T and W join the list of Ctrl keys. First build: today's list of the Mac app, A C F S V X Z, with N, O, P and T. Not W, because in a terminal inside an editor Ctrl+W would close the tab instead of deleting a word. Ctrl with arrows and Ctrl with
  Backspace are left out: on a Mac, Control with an arrow changes the space, where a PC's user expects a word.
- If 0.2 says that the lock screen can't be used: whether a shared Mac with power should keep its display on, so that it doesn't lock itself, also while nobody watches. Proposed: no. It would leave an unlocked Mac standing there all day.

Full colour as the default for a Mac waits for T.

## Pages

Apple: [SCStreamConfiguration](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration) ·
[CGEvent post](https://developer.apple.com/documentation/coregraphics/cgevent/post(tap:)) ·
[CGDisplayBounds](https://developer.apple.com/documentation/coregraphics/cgdisplaybounds(_:)) ·
[double-click time](https://developer.apple.com/documentation/appkit/nsevent/doubleclickinterval) ·
[scroll units](https://developer.apple.com/documentation/coregraphics/cgscrolleventunit) ·
[Firewall](https://support.apple.com/guide/mac-help/change-firewall-preferences-on-mac-mh11783/mac) ·
[Screen recording and Remote Desktop](https://support.apple.com/guide/mac-help/control-access-screen-audio-remote-desktop-mchle046574e/mac) *(all study)*

Tailscale: [the command line](https://tailscale.com/docs/reference/tailscale-cli) · [local API](https://raw.githubusercontent.com/tailscale/tailscale/main/ipn/localapi/localapi.go) ·
[whois](https://raw.githubusercontent.com/tailscale/tailscale/main/cmd/tailscale/cli/whois.go) · [the read-only password](https://github.com/tailscale/tailscale/commit/e611b3c6b) *(all study)*

Others' hosts: [Chrome Remote Desktop's injector](https://chromium.googlesource.com/chromium/src/+/main/remoting/host/input_injector_mac.cc) ·
[WebRTC's pointer](https://webrtc.googlesource.com/src/+/main/modules/desktop_capture/mouse_cursor_monitor_mac.mm) *(both study)*
