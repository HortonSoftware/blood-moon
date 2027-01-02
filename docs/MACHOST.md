# Sharing a Mac

**State: every part is built and joined** (section 10), and the switch is in the app (`bloodmoon.app.MACS_SHARE` is true). It was tested with made-up parts and, as real processes, with a made-up picture on one Mac and over Tailscale to a Windows PC. **No real screen has been shared yet:**
nothing of ours has captured a real screen, pressed a real key or been started by launchd as the host. What section 12 leaves open falls on the safe side: nothing is shown and nothing pressed.
**(Mac)** marks what only a Mac can prove. *(memory)* marks what nobody looked up. *(study)* marks a page that was read for this design but not opened a second time.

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

- The plist is in the bundle: `Contents/Library/LaunchAgents/com.hortonsoftware.bloodmoon.host.plist`, with `BundleProgram`, one argument `host`, `RunAtLoad`, `ProcessType` `Interactive` (or launchd limits an agent's processor and disk, *(memory)*), and `KeepAlive` with `SuccessfulExit` false: launchd starts it again after every end
  but one with 0, and not more than once in 10 seconds ([launchd.plist](https://keith.github.io/xcode-man-pages/launchd.plist.5.html)). It is switched with `SMAppService.agent(plistName:)`, `register()` and `unregister()`.
  [Apple: SMAppService](https://developer.apple.com/documentation/servicemanagement/smappservice)
- Windows has a Net and a Screen process (LOCKSCREEN.md, section 1) because Screen is SYSTEM there. Here everything is the same ordinary person, so a second process alone would
  not protect much. **SECURITY.md must say so plainly:** on a Mac the code that reads network packets runs as the person. A Net process in a sandbox is a later piece, and `pkg/inner` and
  `pkg/who/supervise.blood:129` are there for it.
- **The helper needs a process group of its own.** When a job dies, launchd kills the rest of its group (`AbandonProcessGroup` in the same page), and the helper is there for just that moment.
  On 27.2.1 a child in the host's own group outlived that by at least 3 seconds, with a job from `launchctl submit`. The trial of 0.3 compares both with the real plist.
- **Threads of the host.** The first thread runs the main run loop: the lock's notification and the program in front are only brought up to date there
  ([Apple](https://developer.apple.com/documentation/appkit/nsrunningapplication): "properties persist until the next turn of the main run loop"). `serve_with` runs on a thread of its own.
- **Two hosts can't run:** the second one finds `running` held and ends with 75, so launchd tries again when the first one was only just ending. It couldn't take the address and port either. No `SO_REUSEADDR`, no `SO_REUSEPORT`. When the port is taken, the switch says so as a warning, with the other program's account if it can be found out, and never
  "Starting". See "another account" in section 11.

**Small files** in `~/Library/Application Support/bloodmoon`, which only the person may read, each replaced in one step:

| File | Written by | Says |
|---|---|---|
| `wish` | the switch, and the host for `off` | `on`, `off`, or `renew`. Missing or unreadable counts as `off` |
| `status` | the host, at each change and every second | When, by the clock that all processes share since the Mac was started; its version; how it is, which permission is missing; whether a key may still be down. Half a file counts as none, and a time from the future as old |
| `running` | the host | Nothing. The host holds a lock on it as long as it lives, and the system takes the lock away with the process. Looking takes no lock. What can't be found out counts as alive |
| `registered` | the window | The version that launchd was given last, and where the app lay. Another one of either is registered again |
| `ask` | the window at each click for on, then the host | Which permissions macOS may still be asked for: `screen` (both), `keys`, `nothing` |
| `renewed` | the host | When it last ended so that a new process has the permissions |
| `window.log` | the window | How the switch was, each time that changed, with Apple's numbers for what failed. No names, addresses or keys |
| `trouble` | the host | How many starts in a row had no orderly end, and for which writing of `wish` |
| `host.log` | the host | What happened, for the person to send. No name, no address, no device, no key. At 256 KB it becomes `host.log.old` |

`blocked.txt` is next to them, in the form of `pkg/who/blocks.blood`.

- **The wish is the truth, and not whether launchd knows the host.** The host reads it before it opens the socket, and in every round. So a switch-off that breaks in the middle stays off: an agent that is still registered starts at the next sign-in, reads `off`
  and ends.
- **How the host begins:** read the wish, take `running`, write a `status` at once, and only then open the socket. One that can't write its `status` shares nothing and ends with 0.
- **After three crashes in a row** the host keeps its port shut and says `Failed`, until the person switches off and on. launchd would start it every 10 seconds for ever. A start is counted right after the first `status`, before anything of the system is touched. An orderly end, 10 minutes of life or a new `wish` begins the count anew.
- **A permission is taken away, or this Mac changes to another Tailscale account, while it is shared:** goodbye, let go, the port is shut, and the host lives on and says which. The account is asked every 15 seconds, and its owner's coming back opens the port again. A permission that is back counts for a new
  process: 75, at the soonest 60 seconds later where macOS never said no to a new one.
- **A `status` that can't be written while the host lives** grows old, and the window says "Doesn't answer". Sharing goes on, because the wish and launchd still reach the host.
- **Nothing can be pressed for 10 seconds** although the screen may be seen and the permission is there: no helper gets ready. The log says so, and the switch says "Keys don't work" while nobody is connected: who looks on comes first. The picture goes on. A helper that is there but lacks the permission (0.3) isn't noticed.
- **Idle sleep** is held off while the port is open and the Mac has power from outside.
- **How the host ends.** Always: goodbye, let go, a last `status`, then the exit code. Without that last one the window still believes the key that was down a second before.

| Why | Code | launchd |
|---|---|---|
| The wish is `off`. Or it has become `renew` since the host's start; a host that finds `renew` at its start takes it as `on` | 0 | leaves it |
| The person stopped it in the menu bar: the host writes `off` itself | 0 | leaves it |
| SIGTERM while the wish is `off` | 0 | leaves it |
| SIGTERM while it isn't: signing out, switched off under Login Items, or macOS's "Quit & Reopen" after a permission | 75 | is ending it for good in the first two, and starts it again after the third |
| A permission has just been given, so a new process is needed | 75 | starts it again, after up to 10 seconds |
| Another host holds `running` | 75 | the same |
| `running` can't be opened, or the first `status` can't be written | 0 | leaves it |

- **When `off` can't be written** after the stop in the menu bar, for example on a full disk, the host removes `wish` instead, which needs no room, and ends with 0. A missing wish counts as `off`, so nothing is shared at the next sign-in. A missing `wish` beside a `status` happens in no other way, so the next
  window says that sharing was stopped and that this couldn't be saved, and writes `off`. If it can't be removed either, the next host can't write its `status` and ends. What is left: a folder that refuses both and takes writes again before the next sign-in.
- **Turning it on:** the person's click writes the owner (section 7), then `on`, then `register()` and `registered`. Until the host holds `running`, the switch says "Starting", which can take launchd's 10 seconds, and after 15 "Doesn't start: turn off and on".
- **Turning it off:** the window writes `off` and waits until `running` is free, at most 5 seconds, as in CONTRACTS.md ("Never kill a program that presses keys"). Then `unregister()`, which kills a host that hangs
  ([SMAppService.h](https://raw.githubusercontent.com/alexey-lysiuk/macos-sdk/main/MacOSX26.5.sdk/System/Library/Frameworks/ServiceManagement.framework/Versions/A/Headers/SMAppService.h)); its keys are the helper's then. If it fails, it is tried again every 5 seconds while the host lives, and at each start of the window while the wish is `off`.
- **When the window can't write `off` and can't remove `wish` either,** the host never hears of it. So after the 5 seconds launchd is told to let go of it all the same, which ends it, and the switch says "Stopping" until the wish is off too.
- **What the switch says:** "Off" only when the wish is `off` and `running` is free. A wish of `off` with a living host is "Stopping". A status older than 5 seconds with a living host is "Doesn't answer: turn off and on", not "Off". "A key may be down. Press it once." also stays after the host's end, because then there is no next host to look.
- **After an update** the running host is the old one, and launchd may not start a program that was exchanged: Apple's header wants it registered again, and unregistered before. So when the version in `status`, or the version that was registered last, isn't the window's own:
  `renew`, wait for `running`, `unregister(completionHandler:)`, wait for its answer (only then is it safe, says the header), `on`, `register()`, and only the new version's own `status` counts. Broken off in the middle, the next start of the window does it again.
- **What launchd answers** (`mac/host/agent.blood`): already registered, then it lets go first and is asked once more. Refused because of the person, by number or by `status`: Login Items. The signature or the
  description is wrong: download the app again. Anything else is shown with its number and tried again after a minute. `unregister` counts when it says so, or when launchd doesn't have the host: the header's number for that is 6, and 27.2.1 said 22 for a description that
  isn't there.
- **Hosts that die while they start** are "Doesn't start" and not "Starting" after the second one and 15 seconds.
- **Only an app in `/Applications` or the person's own `Applications` can be shared from.** Else the switch says "First move it to Applications": launchd would remember a path that goes away, as from a disk image or the downloads.

`mac/share` holds what the host and the helper do. The app's program calls `be_host` and `be_helper`, both with `provide { Role }`. `mac/shareproof` is the same for a terminal: it ends by itself, asks nobody for a permission, and shares a made-up picture, a clip or the screen. It only notes the input unless it was
started with `inject`. Its `trial` is a whole host with its permissions, its owner and its Tailscale in files of a folder, for `mac/shareproof/try.sh`.
A made-up picture is one of two. `SimSource` sends counting numbers and not HEVC (`pkg/sim/ends.blood:12,70`), so only `SimSink` takes it, and with it `mac/view count` (`mac/view/view.blood:174`). For a real viewer there is `ClipSource`, below.

## 3. The parts

`apps/host`, `pkg/session`, `pkg/seams` and `pkg/who`'s rule stay the host. They contain no system calls, and `serve_with` only needs the seams of `apps/host/host.blood:73-76`. New is what stands behind them. The source says each signature exactly; here is what has to be known about it.

| Package | What | Kind | State |
|---|---|---|---|
| `mac/net` | `MacHostNet`, next to the viewer's `MacNet`, which is a connected socket for one peer (`mac/net/net.blood:45`) | system | G |
| `pkg/who` | `MacApi`: the three ways to ask a Mac's Tailscale. `OwnedDoor`: the rule, tied to the owner | reading pure, asking system | built |
| `mac/door` | `DoorThread` as in `win/door/door.blood`, on a pthread and a semaphore of `mac/threads` | system | H |
| `mac/capture` | Screens, pictures, pointer. `screens.blood`, `course.blood` and the first half of `pointer.blood` decide and are pure, `apple.blood` and `kit.blood` call the system | pure, and calling is system | built. **No real picture has come yet**: `mac/capproof` |
| `pkg/annexb` | What Apple's encoder gives, turned into what goes over the wire, and which frames may be built on | pure | built |
| `mac/encode` | VideoToolbox and the layer `MacSource` | system | built. Not tried with a real screen |
| `pkg/keys` | `to_mac`, `MacTyping` | pure | built |
| `mac/hands` | `MacHands` and a noted injector | pure | built |
| `mac/sight` | Whether the screen may be seen and keys pressed now. Reading the signs is pure | pure, and asking is system | built. A real lock was never tried |
| `mac/inject` | The real injector and the helper, alone, so that no test can press a key by mistake | system | built. The helper was tried with real processes (`mac/injectproof`), and no real key was ever pressed |
| `pkg/sim` | `ClipSource`: a recorded clip as a screen | pure | built |
| `mac/share` | The host and the helper as the app's program starts them | joins | built. Proven with made-up pictures, and never with the real screen, the real keys or launchd |
| `mac/shareproof` | The same in a terminal. Not shipped | joins | built |
| `mac/host` | The host as launchd starts it. Built: the files, why it ends (`Life`, `End`), and the window's side (`Switch`). Also `Agent` with SMAppService, the owner in the Keychain, and the permissions. The program is `mac/share` | joins | built, R tries it |
| `mac/bundle`, `apps/app`, `mac/app` | plist, switch, words | joins | built, never run with a person at the Mac |

**The layers that touch the system**, and what they stand on. No test ever provides `RealMacInjector`, which would press keys, and none that runs by itself provides `ScreenCapture`, because macOS could ask the person.

| Layer | In | Piece |
|---|---|---|
| `MacHostNet(at, bell)`, `AddressWatch` | `bloodmoon.mac.net` | G |
| `DoorThread(bell, owner, blocks)` | `bloodmoon.mac.door` | H |
| `SystemFiles: MacFiles`, `SystemEnds: MacEnds`, `SystemSigned: Signed`, and `SystemSignature` under the last one. They need `MacSys` and `MacSec` | `bloodmoon.who` | I, built |
| `SystemScreens: Screens`, `ScreenCapture(bell): Capture` | `bloodmoon.mac.capture` | J |
| `SystemPointer: PointerDesk needs { Screens, .. }` | `bloodmoon.mac.capture` | M |
| `VideoToolbox(bell): Encoder`, `MacSource(bell): HostSource` | `bloodmoon.mac.encode` | K |
| `SystemSession`, and on it `SystemSight(me: u32, news: u64): Sight` | `bloodmoon.mac.sight` | L |
| `RealMacInjector: MacInjector needs { Screens, Guard, Front, PacketClock, .. }`, which is `SystemPress`, the only layer that presses, and `CarefulInjector`. Beside it `HelperGuard(program, arguments): Guard` and `FrontNews(front: u64): Front`. For the helper's process: `be_helper(host)` | `bloodmoon.mac.inject` | L |

- **One bell** for socket, door, capture and encoder: a semaphore of `mac/threads` that the program makes and ends. Layers only ring it.
- **One thread** calls `Screens`, `Capture`, `PointerDesk`, `Encoder`, `Sight`, `MacInjector` and everything above them: the one that runs `serve_with`. None of them may wait for the system there, but for opening and closing the encoder.
- **The first thread** has to bring news to `SystemSight` (the lock's notifications) and to `RealMacInjector` (the program in front). Each package has a `watch(news)` for that, called there once before the main run loop begins. The program makes the news before (`new_news()`, `new_front()`) and gives the same number to the layer. Until `watch` has been called, `SystemSight` says no.

What both hosts' sources do alike is in `pkg/source`: `Turn`, `Pace`, `History`.

```
namespace bloodmoon.sim

/// A recorded HEVC clip as a screen, over and over. Frame numbers only rise. After `build_on` the clip begins again at once.
pub layer ClipSource(move frames: Vec<Vec<u8>>, size: bloodmoon.picture.Size): bloodmoon.seams.HostSource needs { bloodmoon.seams.PacketClock }
```

Cut a clip of `mac/decode/clips` with `bloodmoon.stream.frames`. Codec, colour and each `base` come from the clip's own headers, and a clip that no viewer could follow makes `start` fail. So the apps of 0.4.0 can be tried before the encoder is there. For them there are `nvenc.clip` and `apple.clip` (640x360); for a clip in 4:4:4 a viewer
that only takes 4:2:0 gets `NoCodec`. Not `apple_far.clip`: a viewer on a Mac refuses one of its frames.

### The network

```
/// The host's socket at `at`. `bell` is a semaphore, and at most one ring of it waits. Port 0 in the address is refused, as in `WinNet`.
pub layer MacHostNet(at: std.sys.SocketAddr, bell: u64): bloodmoon.seams.PacketNet needs { HostSock } fails { NoSocket }

/// Rises when this Mac's addresses may have changed.
pub service Addresses { fn changes() -> u64; }
pub layer AddressWatch: Addresses needs { HostSock } fails { NoSocket }
```

Bound to this Mac's Tailscale IPv4 address and port 24870, never to all addresses, and to that interface with `IP_BOUND_IF`. That holds only for what goes out: a socket bound to another interface still heard the loopback (measured on 27.2.1). What comes in for a tunnel's address through another interface is dropped by macOS itself
(`net.inet.ip.check_interface` is 1, [ip_input.c](https://raw.githubusercontent.com/apple-oss-distributions/xnu/main/bsd/netinet/ip_input.c)), but not while the Mac forwards packets for others. A packet that can't be sent to one address is lost, and the socket goes on, as on
Windows. Error 49 is `AddressGone`: the program then opens a new socket with the same `Host`, and the session goes on.

**The bell.** Windows' event closes itself and holds one ring (`win/net/net.blood:70`). A semaphore counts: each ring lets one wait go (`mac/threads/threads.blood:41`), and the loop takes up to 64 packets after one wait (`apps/host/host.blood:172`), so the other rings would wake it for nothing.
So after each wait the semaphore is emptied without waiting, and only then socket, source and door are looked at.

### Who is calling

```
namespace bloodmoon.who

/// What is at a path, and whose it is: `std.sys.Fs` doesn't say the owner.
pub service MacFiles { fn read(path: str) -> Thing fails { NoAnswer }; }
/// Asks a socket in the file system or a port on 127.0.0.1, and says whose the other end is.
pub service MacEnds { fn ask(at: End, request: [u8], ms: u64) -> Reply fails { NoAnswer }; }
/// Whether the program at `path` is signed by Tailscale's own team, and a mark of it and its place: another one when something else was there in between.
pub service Signed { fn mark(path: str) -> Option<Vec<u8>>; }
/// The first of the three kinds where somebody is there. It remembers which way the round began: see section 7.
pub layer MacApi: LocalApi needs { MacFiles, MacEnds, Signed, std.sys.Process, std.sys.Clock }

/// Whom this Mac belonged to in Tailscale when the person turned sharing on: the UserID, and the server that hands out UserIDs.
pub struct Owner { pub user: u64, pub control: str }
/// `TailscaleDoor`, which also refuses everybody while this Mac belongs to somebody else than `owner`.
pub layer OwnedDoor(move owner: Owner): bloodmoon.seams.Door needs { LocalApi, Blocks }
/// For the click.
pub fn read_owner() -> Option<Owner> needs { LocalApi }
/// For the host: `.Some(false)` ends the sharing, and `.None` is nobody can say.
pub fn still_belongs(owner: Owner) -> Option<bool> needs { LocalApi }
```

**One `MacApi` for each thread.** It knows one round at a time. Two threads with the same one would cut into each other's rounds, and a good caller would be refused now and then.

### The screen

```
namespace bloodmoon.mac.capture

pub service Screens {
    /// As the viewer hears them.
    fn list() -> bloodmoon.wire.ScreenList;
    /// The system's number, the place in points, the size in pixels and the scale of one of them, or of the main one for 0. From memory.
    fn find(number: u16) -> Option<Shown>;
    fn changes() -> u64;
}
/// A picture of the screen: one reference to its `CVPixelBuffer`.
pub linear struct Shot { .. }
pub service Capture {
    fn open(display: u32, size: bloodmoon.picture.Size, codec: bloodmoon.wire.Codec, pointer_in_picture: bool) fails { NoCapture };
    /// The newest picture. The caller holds it from here on.
    fn take() -> Option<Shot>;
    fn give_back(move shot: Shot);
    /// It ended by itself: `.Forbidden`, `.StoppedHere`, `.NoScreen` or `.Failed`.
    fn is_over() -> Option<NoCapture>;
    fn is_blank() -> bool;
    fn close();
}
pub service PointerDesk {
    /// Whether the system gives images: way A of section 5.
    fn has_images() -> bool;
    fn place() -> Option<bloodmoon.wire.PointerPlace>;
    fn shape() -> Option<bloodmoon.wire.PointerImage>;
    /// For each `start` of `MacSource`: the session keeps only 16 images for the next viewer.
    fn forget();
}
```

**Who holds a picture, and who gives it back.** There are 6 buffers, and while all are held no new picture comes. `mac/capture/capture.blood` and `mac/encode/encoder.blood` have the whole table; in short:
- `Capture` takes a reference in the system's callback. At most one picture waits there, and `Capture` gives it back when a newer one comes, and in `open` and `close`.
- `take` hands it to `MacSource`, which ends it with `give_back` and nothing else, also after `close` or another `open`. It keeps the one that went into the encoder last, until the next one has gone in.
- `Encoder.encode` only borrows it. The layer takes a reference of its own before the system gets the buffer, and gives it back in the callback, or at once when the call was refused. `close` returns only when all are back.
- So at most 5 are out: one waits in `Capture`, one in `MacSource`, three are in the encoder, and the kept one is the last of those.
- The compiler refuses code that forgets a `Shot` in a variable, **but not one that is left in a shared box when its layer ends** (tried), and a shared box with a `linear` value in it can't be provided at all. So `MacSource` keeps the parts of its `Shot`, and a `defer` gives it back.

### The encoder

```
namespace bloodmoon.annexb

/// One compressed picture of Apple's, with 4-byte lengths, as the wire has it: start codes, and in front of a complete one its parameter sets.
pub fn write(mut out: Vec<u8>, sets: [Vec<u8>], data: [u8], complete: bool) fails { BadPicture }
/// `shown_us` on our clock, from two clocks.
pub fn shown_at(now_us: u64, display_now_us: u64, display_us: u64) -> u64
/// The frame as the wire has it, never shown after it was encoded.
pub fn Link.frame(l: Link, config: u16, shown_us: u64, encoded_us: u64, move data: Vec<u8>) -> bloodmoon.wire.Frame

/// Which frames came out, and what each one was made from. One for as long as the host runs, so the numbers go on rising.
pub struct Chain { .. }
pub fn Chain.new() -> Chain
/// A new encoder, for what was announced. Each frame's SPS is compared with it.
pub fn Chain.begin(mut c: Chain, stream: bloodmoon.wire.StreamConfig)
/// What to ask of the encoder for the picture that goes in now.
pub fn Chain.next(mut c: Chain) -> Repair
/// Reads a frame that came out. Gives its number and its `base`, or the reason not to send it.
pub fn Chain.came(mut c: Chain, data: [u8], token: Option<i64>) -> Link fails { NotSent }
/// The encoder gave nothing for its oldest picture.
pub fn Chain.left_out(mut c: Chain)
/// The viewer has `good` and not what came after it.
pub fn Chain.build_on(mut c: Chain, good: u32)
/// The viewer has this frame and everything it was made from: it may be acknowledged. Nothing lost has to have come before.
pub fn Chain.has(mut c: Chain, frame: u32)

pub enum Repair { None, Arrived(Vec<i64>), From(Vec<i64>), Complete }

namespace bloodmoon.mac.encode

pub service Encoder {
    /// Whether this Mac proved that it makes 4:4:4.
    fn has_full_color() -> bool;
    fn open(size: bloodmoon.picture.Size, codec: bloodmoon.wire.Codec, rate: u16, bits_per_second: u32) -> Opened fails { NoCoder };
    fn encode(shot: bloodmoon.mac.capture.Shot, repair: bloodmoon.annexb.Repair);
    /// A frame, or that the encoder left the picture out.
    fn take() -> Option<Coded>;
    fn set_bitrate(bits_per_second: u32) -> bool;
    fn close();
}
/// The screen of this Mac. It asks `Sight` whether the screen may be seen, before each picture that it gives away.
pub layer MacSource(bell: u64): bloodmoon.seams.HostSource needs { bloodmoon.mac.capture.Screens, bloodmoon.mac.capture.Capture, bloodmoon.mac.capture.PointerDesk, Encoder, bloodmoon.mac.sight.Sight, bloodmoon.seams.PacketClock, bloodmoon.mac.threads.Threads }

namespace bloodmoon.mac.sight

/// What the system says about the session. `.None` for what it doesn't say.
pub struct Signs { pub there: bool, pub on_console: Option<bool>, pub login_done: Option<bool>, pub user: Option<u32>, pub lock_key: bool, pub told_locked: bool }
/// True only for our own person's open session: see section 9.
pub fn may_be_seen(s: Signs, me: u32) -> bool

/// Locked, another person's session, or not known: all three are `false`.
pub service Sight { fn may_be_seen() -> bool; }
```

**`Chain` and the encoder go in step.** Each `Chain.next` is followed by one `encode`, and each `encode` by exactly one `Coded`, in the same order, which goes to `Chain.came` or `Chain.left_out`. That also goes for a picture that the system refused and for one that `write` refused: the encoder has built on that one all the same, so
`came` gets it, empty. Else answers meet the wrong questions. `encode` has no error for that reason. After `open` comes `Chain.begin`. At most 3 pictures are inside.

`Arrived` is an ordinary picture that names tokens in `AcknowledgedLTRTokens` without `ForceLTRRefresh`: that is how the encoder learns what arrived.

**What `MacSource` promises `apps/host`.** That loop answers each failed `start` or `next` with `Starting` and tries again each second (`apps/host/host.blood:185-191`), and it says `Showing` at each `Stream` (line 203). So, as `WinSource` with a guard (`win/encode/source.blood:57-59`):
- `start` returns at once. No screen, a screen that goes, capture that ends by itself and a lock are no errors: the source says what is so, and goes on trying by itself. It fails only for a codec or an encoder that isn't there.
- It opens capture only while `Sight` says yes, and closes it as soon as it says no. While it says no, it gives no `Stream` and no frame, and says `LockedHere` once. Then comes a new `Stream`, which says `Showing`, and a complete picture.
- It offers `Hevc444` only when `Encoder.has_full_color` says yes (section 5), also when `Wanted.codec` asks for it: the session hands on the viewer's own codecs and doesn't look (`pkg/session/host.blood:469-474`).
- It rings no bell for what is due at a time of its own: a still picture once more, a picture that came too early, a new try. So `serve_with` needs a `nap_us` of a few milliseconds with it.
- After `.Forbidden` and `.StoppedHere` it doesn't open capture again. The program (`mac/host`) sees the same `Capture.is_over()` on the same thread, in `Keeper.should_stop`, and ends as in section 2.

### Keys and mouse

```
namespace bloodmoon.keys

/// The virtual key code at a place, as an American Mac keyboard has it. The reverse of `mac_place`.
pub fn to_mac(usage: u8) -> Option<u16>
pub fn pad_to_mac(key: bloodmoon.wire.PadKey) -> u16

/// Turns the other keyboard's keys into a Mac's: see the table in section 6. After each change it works out which modifiers should be down, and tells the difference.
pub struct MacTyping { .. }
pub fn MacTyping.new() -> MacTyping
/// Lets go of everything on a change, and does nothing for the style that it has.
pub fn MacTyping.use_style(mut t: MacTyping, style: bloodmoon.wire.KeyStyle) -> Vec<MacKey>
/// `terminal`: a terminal is in front.
pub fn MacTyping.key(mut t: MacTyping, usage: u8, down: bool, terminal: bool) -> Vec<MacKey>
pub fn MacTyping.pad(mut t: MacTyping, key: bloodmoon.wire.PadKey, down: bool) -> Vec<MacKey>
/// A mouse button is about to go down.
pub fn MacTyping.click(mut t: MacTyping) -> Vec<MacKey>
pub fn MacTyping.release(mut t: MacTyping) -> Vec<MacKey>
pub fn MacTyping.flags(t: MacTyping) -> u64
/// A release that is sent once more.
pub fn MacTyping.end_of(t: MacTyping, code: u16) -> MacKey
/// One event. `flags` is everything that is down with it, with left and right, and Apple's own flags for the key: function for F keys and arrows, numeric pad for the pad and the arrows.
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
    /// Where screen `on` lies in points, its size in pixels, and how many pixels a point has. The main one for 0.
    fn screen(on: u16) -> Option<Ground>;
    fn double_click_us() -> u64;
    fn terminal_in_front() -> bool;
    fn may_type() -> bool;
}
pub enum Hold { Key(u16), Button(bloodmoon.wire.Button) }
pub layer MacHands: bloodmoon.seams.HostInput, HandsCare needs { MacInjector, bloodmoon.mac.sight.Sight, bloodmoon.seams.PacketClock }
pub layer NotedMacInjector: MacInjector, Noted
```

- **The real injector** gets American key codes, so it puts them through `plain_code` in `send`, `is_down` and `is_held_here`. `is_down` must give `.None`, and not false, if the session's state doesn't show events from our source (0.5): else each release counts as done at once, also while the Mac is locked.
- So it says `false` only after the state once showed one of ours of the same kind (ordinary key, modifier, button) down, which no finger has held since it was pressed and which wasn't there before.
- **Nothing goes down that the helper hasn't heard of**, a text's key included. `may_type` is no until a helper is there and ready. One that is gone is replaced, at most once a second, and the next one hears what is down. The line has two bytes a word: see `mac/inject/words.blood`.
- **While something is down the host says each second that it lives.** After 3 seconds without a word the helper lets go, as it does after the host's end: a finger's key is left alone, and what went into a lock is sent again after unlocking, also if nobody ever ends that host. Once more when the host is gone. For that the program has to go on calling `HandsCare.settle` in every round.
- After the host's end the helper goes on until each key was let go of while the Mac was open, for 2 seconds after that at most, and for 12 hours in a Mac that stays locked. It also sends the end of modifiers and buttons again that the host had let go of, where nobody can say whether that arrived.
- `Sight`, `may_type` and `screen` are asked at every event and every move, so the real ones answer from memory or at once. `screen` is `Screens.find`.

`HandsCare` is as in `win/input/input.blood:23`, with counts of its own: `owed` is what the switch needs for "a key may be down". The program calls `settle` in every round, from `Keeper.should_stop` (`win/share/share.blood:84`).

**The gate is in `MacHands`.** On Windows it is in Screen's own loop (`win/host/screen.blood:121,171-176`), and the shared loop has none (`apps/host/host.blood:143-145`). Before each event, and in `settle`, it asks `Sight` and `may_type`:
- No: everything held is let go of at once, and presses, moves, scrolling and text are dropped.
- **A release is never held back**, whatever `Sight` says.

**What "taken" means.** [`CGEventPost`](https://developer.apple.com/documentation/coregraphics/cgevent/post(tap:)) returns nothing, unlike Windows' `SendInput`. So a release is owed until the session says that the key is up, or a finger at the Mac itself holds it. It is looked at in the next round and not
at once, tried again at most every 250 ms, and once more right after unlocking or after the permission is back, before the first new press. Where the state can't be known, it is sent once at each of these moments.
- While the Mac is locked, a finger at it that holds the same key only puts the next try off: the programs behind the lock may hear nothing of that finger.
- A key that is pressed again is no longer owed, or the retry would take it away from the finger that is on it now.
- **Open:** where the state can't be known and the lock is noticed more than 250 ms late, a release that went into the lock is forgotten. Only the helper covers that.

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

- **`LockedHere`.** `.Locked` can't be used again: viewers of version 3 and 4 show it as "Someone else is using it". `said_to` (`pkg/wire/control.blood:79`) does it: version 1 and 2 hear `.Locked`, which meant
  locked then, 3 and 4 hear `.Starting`, 5 hears it as it is.
- **`Keys` belongs to the input stream**, not to control. There it is in order with the keys, so no key can be taken in the wrong style. A viewer sends it only after `Computer(.Mac)`, and only the Mac app sends `.Mac`. The
  session remembers it beyond the viewer, and at a new session it lets go and says `.Pc` to the hands if the last one said something else. Windows hosts never get it, and `WinHands` ignores it.
- **The style must not get lost.** When the connection breaks, the viewer blanks what wasn't confirmed (`pkg/session/viewer.blood:381`), and a resumed session isn't told `Computer` again (`pkg/session/host.blood:445-450`). So `Viewer` keeps the wished style and what `Computer` said, and puts `Keys` into the
  input stream at `Computer(.Mac)` and after each resumed `Connected`, before any key, also when it is `.Pc`. So the hands often hear the style that they have.
- **For the app** there is no new event. It wishes with `ViewerSettings.keys` or `Viewer.set_keys`, and asks `Viewer.computer()` and `Viewer.keys()` after each `receive` and before the next key. When `keys()` changes, `MacKeyboard` lets go of everything and then changes its own style.
- **In the Mac app** the session and the keys have a thread each. The loop in `apps/view` asks after each `receive` and tells a change with `Watcher.keys_are`. The window's thread looks before each event (`Hands.catch_up`), lets go, changes, and puts `.Keys(style)` into the
  inbox in front of the first key of the new style. The loop keeps that mark for itself. While it differs from `Viewer.keys()`, a press goes nowhere, and an end still goes: so a key that was typed in the very moment of a change is lost, but is never another key. An app whose wish is `.Pc`, as on Windows, never
  hears of a style, and its keys never wait for one.
- **`Keys` also counts while the viewer only looks.** Both sides drop input then (`pkg/session/viewer.blood:276`, `pkg/session/host.blood:654`), and the two streams don't wait for each other, so a `Keys` sent when looking ends could still be dropped. It presses nothing, so both let it through.
- The Windows host says `Computer(.Windows)`, because that is what `HostSettings.computer` is without a word. **`mac/share` and `mac/host` must set `.Mac`.** No `Computer` means Windows.

| Viewer | Host | What happens |
|---|---|---|
| 0.1.0 to 0.4.0 | Mac | Picture, pointer, keys in the PC style. While locked: "Locked", or for 0.3.0 and 0.4.0 the word for starting. From a Mac: Command+C and Command+V don't copy and paste in a terminal, see section 6 |
| new, on Windows | Mac | The same, and "Locked" |
| new, on a Mac | Mac | The same, and Command is Command |
| new | Windows, any version | As before. No `Computer` from an old one means Windows |

**What proves it**, all with a network in memory. Nothing of it was tried with a real second Mac:

| Row | Tests |
|---|---|
| 0.1.0 to 0.4.0 with a Mac | `pkg/session` "a viewer of 0.4.0 and a Mac understand each other", which plays wire versions 1 to 4; `pkg/keys` "Ctrl with a listed key is Command, and every other one stays Control" |
| new, on Windows, with a Mac | `apps/view` "a viewer with a PC's keys hears of no style, and a Mac hears only that they are a PC's"; `apps/app` "a computer whose lock screen can't be shown is called locked" |
| new, on a Mac, with a Mac | `mac/app` "the Mac app and a Mac: Command is Command, in a terminal too"; `pkg/keys` "from a Mac to a Mac every key with every modifier is the same key, in a terminal too" |
| new with Windows, versions 1 to 5 | `mac/app` "the Mac app and a Windows PC of any version: everything is as before"; `pkg/session` "a Windows host never hears of a style" |
| From one to another at the same address | `mac/app` "another computer answers at the address: no key reaches it in the style of the one before"; `apps/view` "a key that was pressed in the old style goes nowhere, however late the window hears of the new one" |

**No change in the rest of the protocol, and two rules for the source** that the session already has:
- A frame with `encoded_us < shown_us` counts as broken: the session drops it, cuts, and asks for a repair (`pkg/session/picture_out.blood:95-104`). Apple gives the time at which a picture *will be* shown, so that could go on for
  ever. `MacSource` never gives a `shown_us` later than `encoded_us`.
- After `build_on(good)` every frame with `base > good` is dropped without a word. So `base` must be true, and the next section reads it from the frame itself.

**The app:** the switch is beside the window's three buttons, and `State.bar` knows its place, so a press on it doesn't move the window. Under it a sheet names the permission that is missing, what to choose, and opens that page. Its words are in `apps/app/share.blood`. "On that Mac…" is help for both kinds of computer, because the window can't
know which one is added. `mac/app` still drops `Act.Share`.

## 5. The picture

### Taking it

| Setting | Value | Why |
|---|---|---|
| Size | `StreamConfig.size`, both sides made even | Capture scales, so the encoder gets what it announces |
| Pixels | `420v` for 4:2:0, `BGRA` for 4:4:4 | [pixelFormat](https://developer.apple.com/documentation/screencapturekit/scstreamconfiguration/pixelformat) *(study)*: no 4:4:4 among them. The header of macOS 27 also names `xf44`, 10 bits and 4:4:4: nobody tried it |
| Colour | `colorMatrix` BT.709, `colorSpaceName` sRGB, no HDR | The colours that we announce already |
| `minimumFrameInterval` | 0, and our own `Pace` | A third party lost 7 of 60 pictures with 1/60: [report](https://github.com/dollarkillerx/NexaDesk/blob/main/docs/spikes/M0-report.md) *(study)*. Compare 0, 1/120 and 1/60 **(Mac)** |
| `queueDepth` | 6 | At most 5 are out (section 3). Apple's header allows 8. Holding all of them stops capture: [WWDC22](https://developer.apple.com/videos/play/wwdc2022/10155/) *(study)* |
| Pointer in the picture | no | It goes on its own, as from Windows. Way B below |
| Sound | no | |
| Scaling | `scalesToFit` yes, `preservesAspectRatio` no, `captureResolution` best | The picture fills what was announced, without bars |

Only pictures with status complete or started count. `shown_us` is our clock now, minus how long ago [`displayTime`](https://developer.apple.com/documentation/screencapturekit/scstreamframeinfo/displaytime) was, and never later than now. Two clocks, so
`annexb.shown_at` works it out for each picture. It is also never earlier than `open`: the first picture of a screen that rests was shown long ago.

**How it ends** (`mac/capture/course.blood`). An error has its reason from Apple's number. What the system only hints at becomes `.Failed`: it says nothing for 10 seconds after `open`, or a stream says that it stopped and gives no reason within a second, or a picture
has another size or other pixels than asked for. **The person's stop is for good**: it also counts when it comes from a stream that was just closed, replaces every other reason, and every later `open` of the same layer fails with `.StoppedHere`.
All calls to ScreenCaptureKit run on one queue of ours, so `open` and `close` never wait for the system. At most one stream exists at a time.

**A display that sleeps** gives none: capture then says [blank](https://developer.apple.com/documentation/screencapturekit/scframestatus). Windows had the same trap (LOCKSCREEN.md, "Display off"). So `Capture.open`, which is only called while the Mac is unlocked, turns the display on with `IOPMAssertionDeclareUserActivity`
("causes the display to power on", [IOPMLib.h](https://raw.githubusercontent.com/alexey-lysiuk/macos-sdk/main/MacOSX26.5.sdk/System/Library/Frameworks/IOKit.framework/Versions/A/Headers/pwr_mgt/IOPMLib.h)), then keeps it on with `kIOPMAssertPreventUserIdleDisplaySleep` until `close`. While it stays blank the viewer hears `Starting`. Question 0.6.

**Screens.** The number is made from the display's UUID, so that it is the same after plugging it in again. The system's list of *connected* displays counts, not of active ones, because a display that sleeps isn't active
and would be gone just when somebody wants to turn it on. A mirror of another one isn't said. Labels are counted. Sizes are in real pixels (a screen with more than 8192 on a side: in points), left and top in points: they only put the buttons in order. The list is said
before the first `Stream`.

**Pointer.** Way A: place from `CGEventGetLocation`, image from `NSCursor.currentSystem`, sent when it changes, at most 10 new ones a second. Apple marks it as deprecated in macOS 27.0 and points to `showsCursor`:
[Apple](https://developer.apple.com/documentation/appkit/nscursor/currentsystem). Way B: the pointer is in the picture, and shape 0 is sent. The host uses B by itself when A gives no image (`PointerDesk.has_images`). Never a private call.
"No image" means 5 looks in a row, and back 10 in a row, a tenth of a second apart, because each change opens capture anew. An image that hides the pointer is empty, and is sent as shape 0. An image keeps its number for 256 others.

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

**What comes out.** Lengths become start codes. VPS, SPS and PPS go in front of each complete picture. A frame gets its number when it comes out, because the encoder may drop one. Then `Chain` runs `Hevc.plan` of `pkg/stream/plan.blood:248` over
it, as a viewer does. VideoToolbox wants a time for each picture that is greater than the last one's, also for the same picture again, so `Encoder` counts its own. Of each frame:
- `base` is the newest frame that it really uses, and 0 for a complete picture. What we asked of the encoder doesn't count.
- If the SPS says another size, colour, depth or chroma than we announced, nothing is sent and the next choice is tried. The Windows viewer would refuse it (`win/decode/decoder.blood:105-122`), and a Mac viewer would show a wrong curve without a word. So the curve is compared too.

### After a loss

The rules are in `pkg/annexb/chain.blood`, tested with recorded clips, and in `mac/encode` with the live encoder and one to three pictures inside. Measured on an M5 Max with macOS 27.2.1 (`docs/proofs/macencode.md`), and the reason for the first two rules:

1. `build_on(good)`. To be trusted are `good` and everything that it was made from, if it is at most 15 frames older than `good`: viewers on a Mac remember 16 (`mac/decode/decode.blood:22`).
2. `ForceLTRRefresh` only when one of these is a long-term frame whose token we have **and** which the encoder still keeps, by `refs` in `Hevc.plan` of the newest frame that came out. Only such tokens are named, at most 15, because HEVC keeps no more, and the encoder reads 16. A small frame.
   And none when the encoder still keeps a newer frame that it was told of and that was lost since: it takes the newest one.
   A refresh that the encoder can't do gives a complete picture that looks right, and then frames that no viewer can decode.
3. Else `ForceKeyFrame`. A large one, and always right. Also when the frame that comes out uses anything else, when a complete picture comes in answer to a refresh, and after **any** failure of `Hevc.plan` on our own encoder's output, `Damaged` as well as `NoReference`.
   What went into the encoder before the loss was heard of, and builds on what is lost, isn't sent, and says nothing about the repair.
4. On a still screen the kept picture is encoded again at once.
5. A refresh can come late. Seen once, with `1920 1080 38 1000000 repair=36:33`: the encoder left out the very picture that was asked to be the refresh, and the next one was it. So a repair that was left out is asked for again, and a complete picture that comes meanwhile isn't trusted to have mended anything.

**Small repairs need to hear of arrivals all the time.** The encoder keeps 6 pictures at 4K and at 1080p up to 20 Mbit/s, and 12 to 16 at 720p, 5K and 1080p from 30 Mbit/s on. Until something is acknowledged, a long-term frame comes only about each 10th to 40th. So at the common sizes an acknowledgement has to be back within about 5 frames, or the repair is a complete picture. The reports of `pkg/wire/report.blood` may be the source for it; `Chain` takes such news (`has`) and tells the encoder (`Arrived`), and whether the session hands it on is decided with measured losses at step P.

**The encoder leaves out pictures by itself** when the bitrate is tight, up to six after a complete one. When the last one was left out, `MacSource` encodes the kept picture again, or a still screen stays old.

**A still picture gets sharper** as on Windows: 2.5 frame times after the last change, then every frame time, at most 12 times (`win/encode/threads.blood:336,443`), always with the `shown_us` of the picture itself.

### Full colour

No page of Apple's promises 4:4:4 from the hardware encoder in the low-latency mode. [A question on Apple's forum](https://developer.apple.com/forums/thread/837412) and [Chromium's change](https://github.com/chromium/chromium/commit/3eaf2f4e5259ef902a25920f85794d2ab4805c4e) say it works on some *(study)*.
So the host tries it once at the start, without a viewer (`Encoder.has_full_color`): convert one made-up picture from BGRA to `444v`, encode it with the profile `HEVC_Main444_AutoLevel` and hardware required, and look whether the SPS says 4:4:4. Only then it offers `Hevc444`. (Whether it was hardware can't be asked in low latency: -12900.)
On an M5 Max it works, with long-term frames. Other chips are open.
The first answer takes 0.4 to 0.5 s and is remembered. `MacSource` asks when the first viewer comes that can decode 4:4:4, so the program had better ask before it serves. Turning a picture into `444v` and handing it over holds the loop for 0.6 ms at 720p and 1.5 ms at 4K. Alternating red and blue columns at 4K
came out after 19 ms, which is more than 60 a second allow: to be looked at in step T.

**Above 4K low latency is too slow for 60 pictures a second.** On an M5 Max a picture takes 5.5 ms at 1080p, 15.1 ms at 4K, 25.9 ms at 5K (38 a second) and 38.1 ms at 6K (26 a second); several at once don't help. The normal mode takes 11.7 ms at 5K and 15.8 at 6K, but has no long-term frames. First build: a screen above 4K is captured at a size that low latency manages at the wished rate (`capture_size`: as many pixels as 4K at 60 a second, twice as many at 30), and the normal mode is compared at step P.

High quality wishes for `Hevc444`. Without it `MacSource` takes 4:2:0 and `PictureUse` says so. No viewer needs a change.

## 6. Keys

The viewer sends places, as today. The host turns them into a Mac's. **In the PC style** (every viewer but the new Mac app):

| On the other keyboard | On the Mac |
|---|---|
| Ctrl with A C F N O P S T V X Z, with or without Shift, and without Alt and the Windows key. Not W: section 12 | Command with that key |
| Ctrl and a click | Command and a click, **in a terminal too**: it goes to what is under the pointer, and opens links there as on a PC |
| Alt+Tab, and Alt held | Command+Tab, and Command held |
| Ctrl with anything else | Control |
| Alt, right Alt | Option, right Option |
| Windows key | Command. So Windows+Space is Spotlight, Windows+Q quits |
| Shift, letters, digits, F1 to F20, arrows, Home, End, Page keys | The same place |
| Backspace, Delete | Delete, Forward Delete |
| Insert | Help |
| Number pad with digits | The pad's digits |
| Number pad without | End, Down and so on. Num Lock is never pressed |
| Menu key, Print Screen, Pause, media keys | Menu key as it is. F13 and F15 for Print Screen and Pause, as Apple's table has them. The rest nothing, and so F21 to F24, three Japanese keys, and the pad's 5 without Num Lock |
| Caps Lock | On or off as the viewer says: a flag on each event, the key itself is never pressed |
| `Text` | Written as it is, one visible character at a time |

- **In a terminal** Ctrl with a key stays Control, or Ctrl+C couldn't stop a program. Windows key+C copies there. The host looks at the program in front: Terminal, iTerm2, and a short list in the code. It learns of a change through the main run loop (section 2), so for a moment after a change it may
  still be the old one. **A terminal inside an editor counts as the editor**, and gets Command. RUNNING.md says so.
- Ctrl goes down as Control first. When a listed key or a click follows, it is lifted and Command goes down. At the next key that isn't listed it goes back.
- **In the Mac style** nothing is exchanged: Command is Command, Control is Control. The viewer then sends Command at once, and Cmd+L too. Cmd+Q still leaves and Control+Cmd+F is still full screen on the viewer's side
  (`pkg/keys/keys.blood:83-87`).
- The Mac app of 0.4.0 turns Command with A C F S V X Z into Ctrl (`pkg/keys/keys.blood:57-60`) and sends Command as the Windows key otherwise. Both end as Command here, **but not in a terminal:** there its Command+C is Ctrl+C and stops the program, and Command+V doesn't paste. The host can't tell it from a real Ctrl+C, and isn't told that a viewer of 0.4.0 is a Mac.
  Only the new Mac app mends it.
- `to_mac` is found by searching `mac_place`, so the two can't disagree, and by a short list for what no Mac key leads to: 0x68 to 0x6A are F13 to F15, which a Mac sends as Print Screen, Scroll Lock and Pause (`pkg/keys/mac.blood:94-96`), and 0x59 to 0x63, the pad without
  Num Lock (`pkg/keys/pc.blood:69-74`), are End, Down, Page Down, Left, nothing, Right, Home, Up, Page Up, Help, Forward Delete. Each other key that a PC can send and a Mac doesn't have is on a written list, in the test. On a European keyboard the two places that Macs exchange go through `plain_code`.

**Mouse.** A pixel's middle, divided by the screen's scale, plus the screen's corner. Moving with a button down is a drag event. The host counts clicks itself (the Mac's own double-click time, within 4 points), because a Mac program reads the count from the
event. Scrolling: 120 a notch is 40 points, in pixel units, the remainder is kept, and sideways is turned round. While the Mac is locked the totals are followed without scrolling, so that nothing jumps afterwards. A button whose place isn't the pointer's last one sends a move first, because the last motion may have been lost.

**How they are sent.** `CGEventPost` at the session's tap, from an event source with a private state: Apple names it for [remote control programs](https://developer.apple.com/documentation/coregraphics/cgeventsourcestateid). Every event carries all its flags with left and right. Repeats are marked.

## 7. Who may come in

**The rule is the one in `pkg/who` and doesn't change:** a device of the same Tailscale person, no tag, not shared in, not blocked, not this Mac. No answer is a no. Asked again every 2 seconds, and after 10 seconds without a clear answer the session ends
(`pkg/session/host.blood:32-34`).

Tailscale comes in [three kinds](https://tailscale.com/docs/concepts/macos-variants) for a Mac. `MacApi` asks in this order, for the four questions of `pkg/who` and nothing else. **The first that is there** is the one where somebody listens: files or a socket that an earlier Tailscale left pass on to the next kind. Every other fault is a no, also when another kind would answer.

| Kind | Where | What must be so |
|---|---|---|
| Open source `tailscaled` | `/var/run/tailscaled.socket` | The other end is root |
| Tailscale's own download | Port: where the link `/Library/Tailscale/ipnport` points. Password: `sameuserproof-ro-PORT`, or else `sameuserproof-PORT`, next to it ([source](https://raw.githubusercontent.com/tailscale/tailscale/main/safesocket/safesocket_darwin.go)) | Link, file and folder belong to root, and nobody else may write to folder and file. The first file only reads, is for everybody, and only newer versions have it. The second can also change things, and is for root and administrators. We take the one that can do less |
| App Store, or neither file can be read | `/Applications/Tailscale.app/Contents/MacOS/Tailscale` with `TAILSCALE_BE_CLI=1`: `status --json --peers=false`, `whois --json ADDRESS`, `debug prefs` | Signed by Tailscale's own team, before the answer and after it, nothing else there in between, ends with 0 |

- The tool's answer has no HTTP around it. Its layer puts `HTTP/1.0 200 OK` in front, so `judge` and `body` stay one piece of code for both systems. Nothing but an end with 0 gets that line.
- **Four questions for each caller:** `status`, `prefs`, `whois`, `prefs`. The server is looked at twice, so that a switch to another account in between is seen; the second look comes only after a yes. All four go to the same Tailscale.
- **One time limit over the whole round: 2 seconds** (`ROUND_MS`), the signature included, and 1 second for each answer. `MacApi` counts from `status` on, gives each question only what is left, and an answer that comes later is none. Only a look at the signature can't be broken off: one that hangs keeps the thread, and the answer after it is no. After it the answer is no: a newcomer hears nothing, and for a viewer that is there it counts as no clear answer, with the 10 seconds of grace.
- 256 KB for an answer, as on Windows. **A viewer's list waits only 900 ms** (`apps/desk/find.blood:9`), and the host answers it after `Door` has said yes (`pkg/session/host.blood:351-361`). A Mac that is later looks as if it weren't shared, and a click opens the help for adding a computer. With Tailscale's program each question is a program that
  starts. Measured through this code with `mac/provewho`, read only, on one very busy Mac with Tailscale's own download, 20 rounds of all four questions. Nobody's address and this Mac's own took the same time:

  | Way | The middle round | The longest | A round at the start |
  |---|---|---|---|
  | The port | 1 ms | 3 ms | 3 ms |
  | Tailscale's program | about 200 ms | 254 ms | about 340 ms, 83 of them for the signature |

  So nothing but the signature is remembered: for the very same file (device, number, size, times, owner, rights), and only a yes. Everything else is asked anew each time.
- **Nothing else there in between:** an administrator's program may rename the whole app, put its own there, and put everything back before the second look. The file's own times don't show that, so the times of each folder above it are compared too, and no part of the way may be a link. An app that is installed in just that moment makes one answer a no.
- **Never** `/usr/local/bin` or `/opt/homebrew/bin`, where `mac/app/find.blood` looks for the list: a program of the person's can write there. For the list that is fine, for this it isn't.
- **The owner is fixed when the person turns the switch on.** `TailscaleDoor` compares a caller with whoever this Mac belongs to *now*. A program of the person's could sign this Mac in to another account (`tailscale switch`, `tailscale login --auth-key`:
  [Tailscale](https://tailscale.com/docs/reference/tailscale-cli)), and that account's devices would get the screen and the keys, which the program itself may not have. So the click stores the `Owner`, `OwnedDoor` refuses everybody while this Mac belongs to another one, which ends a session at once, and with `still_belongs` the port is shut, and the switch asks again.
  The server belongs to it (`ControlURL` in `prefs`), because another server can hand out any UserID. Tailscale's program says it with `debug prefs` (seen with 1.104.6), a command that Tailscale may change; then the answer is no. So is an empty `ControlURL`.
  In Tailscale's source ([prefs.go](https://raw.githubusercontent.com/tailscale/tailscale/main/ipn/prefs.go), [local.go](https://raw.githubusercontent.com/tailscale/tailscale/main/ipn/ipnlocal/local.go), the same in 1.104.6) an empty one means the usual server, `https://controlplane.tailscale.com`, unless a policy of whoever manages the Mac names another. It is empty only until the first word from the server: then Tailscale writes the true one down. All three kinds share that code, so a Mac that runs has one, and an empty one is no answer, never "the usual server".
- **Where the owner is kept: in the login Keychain**, and not in a file that each program of the person's can write. Missing or unreadable means: nothing is shared. Only the click in the window writes it, and the host reads it without letting macOS ask anything.
  The data protection Keychain would be the better place, for programs with our signature only ([TN3137](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains)). It refuses a program without a provisioning profile: -34018 with an ad hoc signature (measured), and by TN3137 with a Developer ID too. If a profile turns up, the owner moves there.
  **Measured on 27.2.1**, in a Keychain made for it and with ad hoc signatures: the same program reads its item again without a question. Another program is refused reading (-25293) and removing through `SecItemDelete` (-25244), so it
  couldn't put its own there. A locked Keychain says -25293 too. **Open (0.3, step R):** the same between window and agent with our real signature and after an update, and whether another way to remove the item is open, for example the Keychain's file itself. If one is, this protects no more than a file, and SECURITY.md says so.
- **The port can be imitated.** It is a port on 127.0.0.1, and after Tailscale has ended any account on this Mac can take it and answer yes to everything. Tailscale's own source says that the files may be out of date. So: link, password and their owner are read again for each question, and the other end must be root's if the system can say whose it is.
  If the port changed between `status` and `whois`, the answer is no. After `AddressGone` nothing that was remembered counts any more. What is left: Tailscale's program crashes, its address stays, and the port is taken before the link is new. **The system doesn't say whose the
  port is, on macOS 27:** the tables `net.inet.tcp.pcblist`, `pcblist64` and `pcblist_n` come back empty for a program of ours (measured on 27.2.1, from a session over SSH). `netstat` sees all, and carries an entitlement of Apple's, which is probably why. Apple's published sources for 15 and 26 have no such rule, and nobody tried it there. So whoever answers at the port that root's link names is believed, and SECURITY.md has to name the gap. Two ways to close it, both unbuilt: `/usr/sbin/netstat -anv` names the process (11 ms a look, but text that Apple may change), or Tailscale's program is asked even where the port would answer (200 ms a round).
- **A list of rights beyond the nine letters** (an ACL) that allows anybody anything counts as "others may write".
- **Whose program:** Apple's own rule for it, as `codesign -d -r-` shows it: a Developer ID of team W5364U7YZB with the name `io.tailscale.ipn.macsys`, or the App Store's signature with the name `io.tailscale.ipn.macos`. In the store Apple signs for everybody, so there the name decides and not the team. That store apps are signed so was seen on seven others, not on Tailscale's.
- **Weaker than on Windows:** `blocked.txt` belongs to the person, so each program that runs as the person can change it. SECURITY.md has to say so.
- `Blood Moon block ADDRESS` in a terminal, as on Windows, **isn't built.** Whoever wants it writes the device's stable ID into `blocked.txt`, or removes the device in Tailscale.

## 8. Permissions

**Nothing is asked before the person turns the switch on**, and the host asks, not the window: macOS remembers the program that asked. Nothing is shared, and the port stays shut, until both are there.

| Moment | macOS asks for | Our call | Name in System Settings |
|---|---|---|---|
| Switch on | To run in the background: a note, or the switch under Login Items when the person had turned it off (`requiresApproval`) | `register()`, `status` | General, Login Items |
| Right after | To record the screen | [`CGRequestScreenCaptureAccess`](https://developer.apple.com/documentation/coregraphics/cgrequestscreencaptureaccess()) | Screen & System Audio Recording |
| When that is there | To press keys and move the mouse | [`CGRequestPostEventAccess`](https://developer.apple.com/documentation/coregraphics/cgrequestposteventaccess()), never `AXIsProcessTrusted` | See below |
| After the yes | Nothing. The host ends with 75 and launchd starts it again, because a yes may count only for a new process. macOS may also offer "Quit & Reopen", which should come as a SIGTERM (not seen yet): also 75 | `CGPreflight…` of both | |
| From time to time | Whether it may go on recording. macOS 15: [about every month](https://www.macrumors.com/2024/08/15/macos-sequoia-screen-recording-app-permissions/) *(study)* | | Later versions **(Mac)** |
| First packet, if the firewall is on | Whether to accept connections *(memory)* | | Network, Firewall |

**Once for each click** (`Permits` in `mac/host/permits.blood`): the click writes `ask`, and the host crosses out each question before it is asked. So neither a sign-in nor a crash asks anybody. Apple's header says that who refused the screen isn't asked again and has to go to System Settings; the switch
leads there. The host looks every 2 seconds, and because its own answer may stay the old one, it starts the app's program with the word `may`, which only says by its exit code what a new process could do. When both are there it ends with 75, at most once a minute.

The second one has had three names:

| macOS | Name | What the person chooses |
|---|---|---|
| 15, 26 | Accessibility | On |
| 27.0 to 27.2 | Device Control and Data Access | On |
| 27.3 and later. The button opens Privacy & Security only: no address of this page is known, and the old one may lead to another page, now called "Accessibility", which is for assistive programs | [System & App Protection Override](https://support.apple.com/en-gb/149699) | "Bypass System Protections", not "Choose Apps": with a list of apps the mouse works in some windows only |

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
person's stop in the menu bar. **When the permission to press keys is taken away while a key is down, we may no longer let go of it.** The release stays owed, and the switch says "A key may be down. Press it once." A Shift that stays down could also spoil the password that the person types. Question 0.5.

## 9. What ends a session safely

| What happens | What the host does |
|---|---|
| The viewer is silent, another device takes over, the device is blocked | `release_all`, as on Windows (`pkg/session/host.blood:265-269`) |
| Another screen, or the screens change | `release_all`, a new stream, a complete picture |
| The Mac is locked, or another person's session comes | No picture, no press, no move, no text. `release_all` at once, and what wasn't let go of comes first after unlocking. Not known counts as locked |
| Capture ends by itself, a screen goes, the Mac wakes up | `MacSource` tries again each second by itself, without an error |
| The display sleeps when a viewer comes | It is turned on, if the Mac is unlocked. Section 5 |
| The person stops it in the menu bar | The same as switching off: the host writes `off`, so it stays off after the next sign-in. When it can't be written: section 2 |
| Switch off, update | Goodbye, `release_all`, then the end with the code of section 2 |
| SIGTERM: sign-out, switched off under Login Items, or "Quit & Reopen" | The same. The handler only sets a flag and rings the bell. launchd sends SIGKILL after a while, and then the helper lets go |
| The host hangs, or is killed | The helper lets go: after 3 seconds without a word, or at once |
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

For 0.2, 0.3, 0.5 and 0.6 there is one program and one sitting of the owner: [MAC-TRIAL.md](design-time/MAC-TRIAL.md). Its self-test with a made-up screen, lock and keyboard passed. **The sitting hasn't been held, so none of the four is answered.** 0.1 is answered, 0.4 is the owner's.

### 1. Without a Mac: built

First these two (the shared state is `bloodmoon.source.Turn`, and three of D1's tests live in `bloodmoon.source` now):

| Piece | Package | Tests |
|---|---|---|
| A1. Version 5's types, their parser and writer, and every arm of section 4, in the Windows host too | `pkg/wire`, and the files of section 4 | wire: "only version 5 knows what computer it is, the keys' style, and a lock that can't be shown"; `win/encode`: "a status is told once" |
| D1. What both hosts use moves, without a change of behaviour | `pkg/source`, `win/encode` | The ones that are there: "the newest picture replaces one that still waits, and its texture is free again", "a complete picture is made once for each wish, also when the screen rests", "while it is held nothing is encoded, and then the newest picture is", "stopping comes before everything", "an older frame serves as base only while the encoder has it", "fewer pictures than the screen shows come evenly, and a lost one is mended at once" |

**Then these.** Each test named here passed on one Mac, with Blood 0.0.30. What they change for Windows was only checked there, not run on Windows.

| Piece | Package | Tests |
|---|---|---|
| A2. Version 5 in the session | `pkg/session` | "a viewer of 0.4.0 and a Mac understand each other", "the style of the keys comes before the key that it is for", "a new session begins with the PC's keys", "the style is said again after a break", "the style is heard while only looking, and nothing is pressed", "a host says what it is before anything else, and only from version 5 on", "a Windows host never hears of a style" |
| B. Key table | `pkg/keys` | "each place that a Mac has leads back to its key", "each key that a PC can send has a Mac's key or is on the list of those without", "Ctrl with a listed key is Command, and every other one stays Control", "in a terminal Ctrl stays Control", "Alt+Tab holds Command until Alt is up", "in the Mac's style nothing is exchanged", "whatever is pressed on a PC, nothing stays down on the Mac at the end", "Ctrl and a click is Command and a click", "two keys that are one on the Mac end together", "arrows, F keys and the pad carry Apple's own flags" |
| C. Hands and sight | `mac/hands`, `mac/sight` | hands: "two clicks are a double click only when they are quick and close", "a move with a button down is a drag", "three notches scroll 120 points, and nothing is lost in between", "a release stays owed until the key is seen to be up", "a key that a finger at the Mac holds isn't owed", "nothing is pressed without the permission", "nothing is pressed while it is locked", "locking lets go, and what wasn't let go of comes first after unlocking", "a finger that types the password doesn't make a release forgotten", "a key that is pressed again isn't let go of for its old release", "a place goes to its own screen, and nowhere when that is gone", "Ctrl and a click is Command and a click, and a terminal keeps Ctrl+C", "text goes one visible character at a time", "everything is let go of when the hands end", "whatever goes wrong, nothing stays down"; sight: "only our own open session may be seen", "what the system doesn't say counts as locked" |
| D2. Frames | `pkg/annexb` | "lengths become start codes, and a length that is too long is refused", "a frame's base is what it really uses", "after a loss only what the viewer has is built on", "a frame older than fifteen isn't built on", "another size than the announced one isn't sent", "a picture is never shown after it was encoded", "a refresh that the encoder couldn't do ends in a complete picture", "the encoder hears once of each frame that arrived" |
| E. Tailscale's answers | `pkg/who` | "the port and the password count only when root owns them", "the password that can only read is taken first", "another port between the two questions is a no", "the tool's answer counts only when it ended well", "a Mac's Tailscale that doesn't answer lets nobody in", "another Tailscale person on this Mac ends the sharing", "the same number from another server is another person", "only the four questions reach Tailscale", "the socket counts only when root is at its other end", "a blocked device stays out on a Mac too" |
| F. App | `apps/app`, `mac/input`, `mac/bundle`, `mac/host` (files and ends) | app: "on a Mac the switch is beside the window's buttons, and a press on it doesn't move the window", "the switch names the permission that is missing", "the switch says off only when the host is gone", "a release that can't share a Mac shows no switch there"; input: "a press on the switch at the left is the app's, and beside it the window moves"; bundle: "the host's own description names the program in the bundle"; host: "without a wish nothing is shared", "a wish of off outlives a switch-off that broke in the middle", "each end has its code", "an old status of a living host isn't off", "half a status file counts as none", "a host that hangs is ended by force after five seconds, and only its end is off", "stopped in the menu bar it stays off, and launchd forgets it", "a new version takes the old host's place, and only after launchd let go of it", "only the new version's own word counts after an update", "a host that can't be renewed isn't starting for ever", "a key that may be down is named after an orderly end too, and when nobody is connected any more", "switched off under Login Items the window asks for that", "only a program that stays where it is can be shared from", "the host's hold is seen from outside, looking doesn't take it, and nobody else may read the files" |
| R, the window's side | `mac/host`, `mac/app` | host: "each answer of launchd's is understood, and one that it kept makes room first", "the owner is kept whole or not at all, and a closed Keychain isn't an empty one", "the person is asked once for each click, and never at a sign-in", "a permission that came asks for a new process, but never for one after the other", "the app in another place is registered again, as after an update", "what went wrong at the click is said, and the next click tries all of it again", "hosts that die one after the other while they start aren't starting for ever", "a host that could only take its wish away was stopped, and the next window says so and writes it down", "allowed again under Login Items, the host gets its time to start", "the window's log names nobody", "Apple's errors are read, and a description that isn't there is nowhere registered", "an item that nobody made isn't in the Keychain, and this Mac says its version"; app: "each permission leads to its page, and from macOS 27.3 on not to the one that took the old name", "a click reaches the switch, and off is written before the window can close" |
| R, the host's side | `mac/share` | "told to end with the wish on it gives 75, and with the wish off 0", "stopped in the menu bar it ends for good, and the wish is off", "a permission that is taken away ends the serving and not the host, and the switch says which", "another Tailscale account shuts the port, and a moved address opens a new one", "after three crashes in a row the host only says that it failed, and an end in order begins anew", "the log has no name, no address and no device", "a log of a stranger who knocks for ever stays short", "the host says that it is a Mac, and offers full colour only when the encoder has it", "the program for the terminal does only what it was told exactly"; **(Mac)** "when this Mac's addresses change, the port is opened again and the same session goes on". The app's own program was started as `host` with an empty home: without a wish 0, and with one but without an owner `Failed`, no port, and 75 after SIGTERM |
| X. A clip as a screen | `pkg/sim` | "the clip's frames name what they are made from, and a loss begins it again", "the clip keeps its pace, and waits while it is held", "a clip that no viewer could follow isn't played" |

**Decided since, and not in the code yet:**

| What | Today | Who builds it |
|---|---|---|
| 75 after a SIGTERM while the wish isn't `off` | Built | R |
| `off` can't be written after the stop in the menu bar | Built | R |
| A host that can't write its `status` doesn't share; the last `status` after the goodbye | Built | R |
| 2 seconds over a whole round of questions | Built | I |

### 2. On a Mac, at the same time

`bloodmoon.mac.capture` and `bloodmoon.mac.encode` hold the services that J, K, L and M share, without a layer. Whoever has to change one tells the others. J and M work in the same package, each in files of their own; both add to `package.blood`.

| Piece | Package | Tests, all **(Mac)**, no window and no sound |
|---|---|---|
| G. Socket | `mac/net` | "no other program can listen at the same address", "a packet that can't be addressed is lost, and the socket goes on", "a wait ends with a packet or on time", "a socket whose address is gone says so", "a hundred packets leave at most one ring behind" |
| H. Door thread | `mac/door` | "a slow answer doesn't hold up the picture", "one answer for each question". It has a `MacApi` of its own |
| I. Asking Tailscale: `SystemFiles`, `SystemEnds`, `SystemSigned`, and the time limit | `pkg/who` | "a program that isn't Tailscale's isn't asked", "a round that takes longer than two seconds is a no". By hand, for each of the three kinds, also for a person who isn't an administrator: how long all four questions and the signature take together (well under 900 ms), whether each can say the server and never leaves it empty, whose the listening socket is, and what happens at `tailscale switch` |
| J. Screens and capture | `mac/capture` (`screens.blood`, `capture.blood`) | "a display keeps its number", "a picture that nobody takes is given back when a newer one comes". By hand, with the permission: pictures a second, times, 5K and 6K |
| K. Encoder 4:2:0 | `mac/encode`, after D | "made-up pictures come out as HEVC that our own decoder takes", "after a lost frame the next one builds on what is left", "a new bitrate needs no complete picture", "a still picture gets sharper and then rests", "locked before the first picture, the viewer hears Locked and not Starting", "without the proof full colour isn't offered, also when it is wished for", "each picture is given back once, whatever became of it", "after the person's stop capture isn't opened again". The last four with made-up parts |
| L. Injector, helper, and asking for the lock | `mac/inject`, `mac/sight` | inject: "when the pipe closes, the helper lets go of what is down", with the noted injector; sight: "before the first thread watches, nothing may be seen". The real one never runs by itself: it would press keys. By hand in a test account |
| M. Pointer | `mac/capture` (`pointer.blood`) | "an image is at most 256 on a side, and its alpha is straight". By hand: way A on 15, 26, 27 |

### 3. Joined, one after the other

**N1, N2 and O over Tailscale.** An M5 Max with macOS 27.2.1 shared on a port of its own, for a Windows PC with an NVIDIA card, over Tailscale, directly and not through a relay. Nothing was shown on either.

| What | What happened |
|---|---|
| The real door and a real second device of the same person | Yes, 8 ms after the viewer's start. Put into `blocked.txt` during the session, the device heard `Blocked` and was out within about 2 seconds |
| `SimSource`, 20 s | 1200 pictures, 60 a second, none of 8595 packets lost. On the way 3.1 ms in the middle, 25.7 ms for the slowest of a hundred, 91 ms at most |
| The list on the PC | The Mac can be opened |
| `ClipSource`, 19 s, today's Windows app and 0.4.1's | 1161 and 1173 pictures, 60 a second, no decode error, nothing lost |
| The host stands still for 4 s | The viewer says lost after 2 s. Once the host goes on the same session does too, with a new stream, at once. The same with 0.4.1 |
| The host is killed, and is back 10 s later | Lost after 2 s, and then a new session by itself, without a click. The same with 0.4.1. launchd was not part of it |

On that PC and this Mac nothing got lost, so **how a Mac's host mends a loss over a real network is still open** (step P).

| Step | Proven by | Needs |
|---|---|---|
| N1. `mac/share` with `SimSource` | `mac/share`, which says `computer: .Mac`: "a viewer on this Mac sees the pattern", with `SimSink` and a made-up `Door`, because the real one refuses this computer (`pkg/who/who.blood:52-54`). Then `mac/view count` from another Mac, if there is one. **Done** on one Mac, over 127.0.0.1 and at its Tailscale address with a door that lets in this Mac alone (`own`), and from a Windows PC with the real door (`win/lookproof`): below. Another Mac wasn't tried | G, H, I |
| N2. `mac/share` with `ClipSource` | The Mac app 0.4.0 and the Windows app 0.4.0 over Tailscale: **the list shows the Mac as open**, and the clip moves. **Done** for the Windows app of 0.4.1 and of today, each built with another port and run with `check`, and for `mac/view offscreen` of both on the same Mac. Also "a viewer on this Mac can read the clip" | N1, X |
| O. Stop `mac/share` for 4 seconds | The same session goes on. **Done** on 127.0.0.1 by `mac/shareproof/try.sh`, and over Tailscale from Windows | N2 |
| P. The real screen, input noted | Windows viewer 0.4.0: picture, pointer, screens, loss, and a display that was asleep. Built, never run | N2, J, K, M, 0.6 |
| Q. `--inject` | By hand in a test account: the table of section 6 from a PC and from a Mac. Command+C of the Mac app 0.4.0 in a terminal. Ctrl+C right after changing between a terminal and another program. Built, never run | P, B, C, L, 0.5 |
| R. Agent, switch, permissions, lock, crash | Signed build: each row of sections 8 and 9 by hand, on 15, 26 and 27.3. `MACS_SHARE` becomes true only when all of it works. Also: an update while sharing; switched on again after launchd kept an agent whose host was gone; the window closed in the middle of switching off; stopped in the menu bar, then a new sign-in; Shift held, the host frozen, switched off; the port taken by another account | Q, F, 0.2, 0.3 |
| S. Version 5 in the apps: **built**, tested in memory only | New and old viewers with new and old hosts: the table of section 4, with its tests. By hand, from a Mac and with a real one: Command+C and Command+V in a terminal, Cmd+L, Cmd+Q | R, A2 |
| T. 4:4:4 | `mac/encode`: "full colour is offered only when the encoder proved it". Loss with and without long-term frames, measured | P |
| U. Texts | CONTRACTS.md (version 5), SECURITY.md (section 11), README.md, RUNNING.md | S |

Then the lead: everything once, on both computers, and the release.

## 11. What SECURITY.md has to say

- The code that reads packets runs as the person, in one process with the screen and the keys. That process tells its helper over a pipe which keys are down, and nobody else can read along.
- A program of the person's can turn sharing on again after the person had it on once, unblock a device, or stop the host. It can't choose who comes in: sharing is tied to the Tailscale account that the Mac had at the person's click, as far as section 7 reaches: the login Keychain protects that less than the one for a single program would.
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

**With a real screen, real keys, a real lock or launchd: everything.** Over a real network only made-up pictures went: section 10, 3. The largest risks first:

1. Apple's HEVC in our reader and in Windows' decoders: **answered, yes, for an M5 Max with macOS 27.2.1 and two NVIDIA cards**, colours included (`docs/proofs/macencode.md`). Open for other chips and for macOS 15 and 26.
2. Permissions of an agent that is the bundle's own program (0.3). What macOS 26 and 27 do at the repeated question: whether the picture stops, and how often it comes. Whether the Remote Desktop pane helps.
3. Long-term frames: **answered for an M5 Max**, see section 5. Open: whether each chip takes `EnableLTR`, and a loss while several pictures are in the encoder. Without tokens every repair is a complete picture.
4. 4:4:4 in hardware, in low latency: **yes on an M5 Max**, open for other chips.
5. The interval 0, whether 6 buffers are enough, and whether a retained `CVPixelBuffer` alone, without the system's sample, keeps its buffer from being used again *(memory)*. Speed above 4K is known for one chip: section 5.
6. The lock screen: what capture gives there and whether keys arrive. Our sources disagree, and the login window has [questions of its own](https://developer.apple.com/forums/thread/768146) *(study)*.
7. Whether events from a private source count as down in the session's state (0.5). The owed releases and the look after a crash need it.
8. Caps Lock as a flag only, above all in password fields. Else `IOHIDSetModifierLockState` *(memory)*.
9. What keyboard type the Mac assumes for our events on European keyboards, and our marked repeats.
10. `NSCursor.currentSystem` from an agent, and on 27.
11. Two of the three kinds of Tailscale were never seen. **The App Store's:** that its program answers when it is started with nothing but `TAILSCALE_BE_CLI` and `PATH` around it, that macOS asks the person nothing then, its signature, and its times. **The open source one:** that `getpeereid` says root at its socket, and its times. By Tailscale's source (`ipn/ipnserver/server.go`) every person of the Mac may read there. Also open: Tailscale's own download for a person who isn't an administrator (1.104.6 has no password file for them, so its program is asked; here that was only played through by hiding the files), and what `tailscale switch` does to a round.
12. The firewall's question: the Mac of the trials had its firewall off. `IP_BOUND_IF` on Tailscale's interface: **works** on 27.2.1.
13. That the shared packages link into one Mac program together: **they do**, and its roles `host`, `helper` and `may` start and end as section 2 says, without a permission or an owner.
14. The login Keychain's item between window and agent, who else can replace it, and the helper's permission (0.3).
15. The pages of System Settings behind the switch's button. `Privacy_ScreenCapture` and `Privacy_Accessibility` are in the list of 27.2.1's own settings program, and were never opened. Apple documents none of them, except the call for Login Items.
16. What launchd does with `register()` for an agent that it still has, after `unregister()` failed. The switch lets go of it first.
17. Whether opening the app while the host runs opens a window: both are the same program of the same bundle, and macOS could take the host for the app that is already open.

**Found on the way, in code from before this work, and not mended:** on a bad network a steady stream of 800 input events a second made the connection break and come back again and again. By reading, in `Outbox` each new event puts the resend off, and with more than 16 unconfirmed ones the oldest no longer go along. No person types that fast.

**For the owner to decide:**
- Whether N, O, P, T and W join the list of Ctrl keys. Built: today's list of the Mac app, A C F S V X Z, with N, O, P and T. Not W, because in a terminal inside an editor Ctrl+W would close the tab instead of deleting a word. Ctrl with arrows and Ctrl with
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
