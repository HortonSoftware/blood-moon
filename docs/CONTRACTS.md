# Contracts

What the parts agree on. The source says it exactly; this page gives the picture and the reasons.

    host:    HostSource ─ Frame ─ session ─ wire ─ PacketNet ══ UDP ══ PacketNet ─ wire ─ session ─ Frame ─ ViewerSink
             HostInput  ◄──────── session ◄─────────────────────────────────────────────── session ◄─────── ViewerInput

Inside `HostSource` a `Picture` goes from capture to the encoder. Inside `ViewerSink` one goes from the decoder to the window.

## 1. Picture (`pkg/picture/picture.blood`)

A graphics object with its size, layout, colour and times. **It never holds pixels, and no pixels go through main memory.**

- `Picture.new(handle, about, stamps) -> Picture fails { BadPicture }` takes over **one reference**. If it fails, the caller
  still owns the reference.
- `Picture` is `linear`: the compiler refuses code that forgets one. Every picture ends in `Picture.into_handle(move p)`, and
  whoever calls that releases the object (`Release`, `CVPixelBufferRelease`).
- `handle`, `about` and `stamps` read it. An address from `handle` is good only while the picture lives.
- To pass a picture through a callback of the system, pass the raw address and make the `Picture` on the other side.
- On Windows a texture belongs to the Direct3D device of whoever receives the picture. Capture has a device of its own, because
  waiting for the screen locks the device it waits on.
- `size` is what to show and `coded` is the whole texture. Decoders round up, so 1080 lines may lie in 1088.
- The colour is always stated. There is no "unknown" and nobody guesses. A viewer obeys `StreamConfig.color`. If the video
  stream says something else, that is a fault in the host. The host turns RGB into the stream's colours: `WinSource` lets the
  card do it, as BT.709 limited range (measured). FFmpeg's NVENC writes BT.601 for RGB in 4:4:4, so its clips aren't ours.

## 2. Wire (`pkg/wire`)

- `parse(packet: [u8], from: Side) -> Packet fails { WireError }`. `from` is who sent it. Data parts are views into `packet`,
  so use or copy them before the buffer is filled again.
- `write(mut out: Vec<u8>, from: Side, packet: Packet) fails { WireError }` replaces `out`, and empties it when it fails.
- One UDP packet holds one message, at most 1,200 bytes. The 22-byte header and the kinds are in `wire.blood`.

**Strict:** every length, count, range and enum is checked before use. An unknown value, a missing byte or a byte too many
refuses the packet, and so does the wrong direction. Drop a refused packet, count it, and never answer it. There is exactly one
way to write each message, and a test holds the parser to that with random and damaged packets.

**The parser doesn't know who is calling.** Ask `Door` before answering anything. A caller who isn't allowed gets no answer.

### Starting
1. The viewer sends `Hello` with a fresh `nonce`, and repeats it until an answer with that `nonce` comes.
2. The host asks `Door`. If the answer is no, it stays silent.
3. The host answers `Welcome`, with a random session number in the header, or `Refused` with the reason.
4. The host sends `Control.Stream`, then a complete picture.

While the session is open, the host asks `Door` again every 2 seconds. A clear no ends it with `Bye(Blocked)`; no answer for
10 seconds ends it in silence. Once the host is told to close, it lets nobody in.

After a lost connection the viewer sends `Hello` with `resume` set to the old session number. The host checks `Door` again,
and also that it is the same device. If `Welcome.resumed` is false, everything starts from the beginning. If it is true,
packet, item and frame numbers go on. The address may have changed.

**Versions:** `Hello`, `Refused` and `Welcome` keep their bytes for ever, and their header always says version 1. `Welcome.version` holds
for every later packet, in both directions; a packet of the session with another version is refused. Releases 0.1.0 and 0.2.0
speak 1 and 2. Version 3 (0.3.0) adds `HostStatus.LockScreen`, version 4 the screens, and version 5 `Control.Computer`, `HostStatus.LockedHere` and `InputEvent.Keys`. Any further change is a new version. What version 5 is for: see "A Mac as the host" below. Never send an unknown `Control` item to an older program: it refuses the whole packet, which is
then repeated for ever, and nothing after it gets through.

### Picture settings, from version 2 on
- The viewer sends `Control.Wish(PictureWish)` right after every new `Welcome`, also when it wishes for nothing, and again on each change.
  0 and `.None` leave a value to the host. `lines` is the most pixels along the shorter side.
- **Limits, checked by the parser:** 3 to 150 Mbit/s, 10 to 120 pictures a second, 480 to 4320 lines. The host has its own limit too,
  `HostSettings.most_bits_per_second`. `PictureWish.limited()` gives the nearest wish that is allowed, and `Viewer` always uses it.
- The host waits up to 0.5 seconds for the first wish, so the picture starts once. Later the newest wish counts, at most one each 0.25
  seconds. A new bitrate goes to the running stream. A new codec, rate or size is a new `HostSource.start`, with a complete picture.
- The host answers `Control.Use(PictureUse)`: the newest wish it answers, and the codec, size, rate and bitrate limit **really** in use. It
  comes again whenever the stream changes by itself. Show these values, not the wish.
- The bitrate is a limit. The session still lowers it when the connection carries less.
- A wish survives a lost connection, and is said again to a host that started anew.
- With a host of version 1 nothing is sent, `ViewerEvent.PictureFixed` comes, and the picture is as before.
- `StreamConfig.screen` is the host's screen and `size` the picture, which may be smaller. **Pointer places and images are in pixels of the
  screen**; the viewer scales them. `Spot` goes across the whole picture, so it doesn't change.

In the app: `Watcher.wish()` in `apps/view` is asked in every round and gives a wish once per change. `News.Picture` and
`News.PictureFixed` come back.

| `bloodmoon.choice` | Mbit/s | Pictures a second | Size | Codec | Where it comes from |
|---|---|---|---|---|---|
| High, the default | 40 | 60 | the screen's | HEVC 4:4:4 | The settings used so far: 60 a second, 32 to 35 ms (`docs/proofs/stream.md`) |
| Medium | 20 | 60 | the screen's | HEVC 4:2:0 | Measured at 20 Mbit/s: 60.2 a second, 28 ms, the same as at 40 (`docs/proofs/net.md`) |
| Low | 8 | 60 | 1080 lines | HEVC 4:2:0 | **Measured since: 59.9 a second at 1080 lines (`docs/proofs/stream.md`).** At 4K so few bits would stop at each complete picture; 1080 lines have a quarter of the pixels |

There is no "automatic": every preset already goes down with the connection, and a very high limit measured worse than High. More than 60
pictures a second was never measured, so it isn't offered. `Choice` is what the app keeps in its file, as one line.

### The lock screen, from version 3 on
- `Showing`: pictures flow. `LockScreen`: pictures flow and keys work, and what they show is the lock or the sign-in screen. The viewer
  never covers it and adds no word: the screen speaks for itself. `Locked`: there is no picture, because another person uses the computer. The
  viewer says so, or "Locked" to a host below version 3, where it meant just that.
- Viewers of 0.1.0 and 0.2.0 cover the picture for everything but `Showing`. So a host sets `LockScreen` for everybody, and `Host.status` says
  `Showing` to a viewer of version 1 or 2 (`HostStatus.said_to`). The writer and the parser refuse `LockScreen` below version 3.
- An administrator's question on an unlocked computer is `Showing`.
- **Old pictures:** from anything but `Showing` and `LockScreen`, and from a lost connection, until a newer picture is drawn, the one that is there is
  old, and the app keeps it dark. `ViewerSink.status` starts that, `Board.old` tells it. It ends after 3 seconds in any case, for a host that sends nothing new.
- A new session begins with `Showing`. A viewer forgets what an earlier host said, for example before a restart of the PC.
- `LockedHere`, from version 5 on: there is no picture, because the computer is locked and its lock screen can't be shown. Only a Mac says it. See below.
- **Caps Lock** is said by the viewer when it gets the keys and on each change. `Host.status` hands the last word to `HostInput` once more
  whenever it becomes `Showing` or `LockScreen` from something else, because another desktop may have its own. `HostInput` presses the key only if Windows differs. So a source that
  loses its hands has to say `Starting` in between.
- A PC that shuts down should end without `Bye`: the viewer then looks for it for 5 minutes. After `Bye(Stopping)` the app says "Stopped there".
- How the host gets those pictures: [LOCKSCREEN.md](LOCKSCREEN.md).

### Several screens, from version 4 on
One screen is shown at a time, and the viewer can switch. Several at once, and changing the PC's display settings, are not part of it.

| Message | From | What |
|---|---|---|
| `Control.Screens(ScreenList)`, item 7 | host | All screens that it can show, 1 to 16, and how many it had to leave out. At the start of a session, and again on each change |
| `Control.Show(u16)`, item 8 | viewer | A wish for one of them |
| `on`, two more bytes at the end of `StreamConfig`, `Button`, `Motion` and `PointerPlace` | both | The screen that this belongs to. 0: not said |

- **`ScreenInfo`:** `number` stays the same while the screen is plugged in, and says nothing to a person. `label` is what people call it: "Screen 2". Then its place on
  the desktop (left of and above the main screen it is negative), its size the way that it is turned, and whether it is the main one.
- **A number is only looked up.** The parser refuses 0, a number that comes twice, two main screens and odd sizes and places. The host ignores a wish for,
  and input on, a number that isn't in its own list. Nothing else about a screen ever comes from a viewer.
- **Switching** keeps the session. The host waits at least 0.25 seconds between two changes of the stream, lets go of everything that is held, and starts
  the source with the new screen, so it begins with a complete picture. `StreamConfig.on` says whose it is. A viewer goes on showing the old screen until then, and its clicks go to that one.
- **Places:** `Button` and `Motion` name the screen that the person saw when they pressed. So a click made just before a switch still lands on the
  old screen. When the new picture comes, the viewer sends `ReleaseAll`, and the app's hands send it again when they hear of the switch and when the picture in the window changes: a
  key or button pressed between those moments would stay down otherwise. The pointer's image is hidden from the switch until the host says where it is on the new screen.
- **The screen is gone:** the source goes to the main one, the wish for the other is forgotten, and `ScreensNow.gone` says which it was. Plugged in again, it is
  in the list again, but isn't shown by itself.
- **Older programs:** with version 1 to 3 on either side every byte is as before. An older viewer sees the main screen, and its input, which names none, goes to
  the one in the picture. A newer viewer of an older host has an empty list.

**For the app.** `Viewer` in `pkg/session` has all of it, and there is no new `ViewerEvent`:

| Call | Gives |
|---|---|
| `Viewer.screen_changes() -> u32` | Rises when `screens` gives something else. Ask in every round |
| `Viewer.screens() -> ScreensNow` | `list` (`screens`, `left_out`), `shown` in the picture now, `chosen` by the person or 0 for the main one, `gone` |
| `Viewer.show_screen(number, now_us) -> bool` | The wish. False without a connection, with an older host, or for a number that isn't in the list |

Name a screen "Screen ${label}", offer the choice only when the list has two or more, and mark `shown`. `gone` stays until the next `show_screen`, or until that screen
is back. `chosen` differs from `shown` for a moment after a wish, and while Windows asks something elsewhere. The viewer keeps the choice through a lost connection only when the
host resumes the session; a new one begins on the main screen.

**The style of the keys, from version 5 on:** `apps/view` tells a change of `Viewer.keys()` with `Watcher.keys_are(style)`. Whoever reads the keys lets go of everything and answers with the act `.Event(.Keys(style))` in
front of the first key in that style. Only the Mac app wishes for another style than a PC's: see [MACHOST.md](MACHOST.md), section 4.

**In the app:** `apps/view` looks at `screen_changes` in every round and gives `News.Screens(ScreensNow)`. `Watcher.screen()` is the way back, like `wish()`: a number, once for each
pick. `desk.tell_screen` puts it into the mailbox for one session, and `Act.Screen { number }` tells the program to call that.
- `State.offer(wide)` says what the strip has: nothing (fewer than two screens, an older host, or no connection just now), a button for each, or one button with a list when they
  would leave the name less than 110 points. So `State.bar` needs the window's width. While the list is open, keys and pointer are this computer's, as with the settings.
- The buttons stand as the screens do: from the left, and from the top where two begin at the same place. So "Screen 3" can come first.
- Screens without a label, or with the same one, are counted in that order.
- A click is asked for at once and the old picture goes on. After a second "Switching to Screen 2" stands at its top; the picture isn't darkened, because it is a live one. After 10
  seconds nobody waits any more, and it can be picked again. That is mostly a question of Windows on the screen that is shown. Only the screen that was picked last ends the wait.
- With another `shown`, `desk.Reporter` tells the hands the same as after a break, and they let go of everything.
- The mouse belongs to the picture that stands in the window. Both sinks put a picture's size and its screen (`Board.on`) on the board together: the Mac's when the first new one is
  decoded and about to be drawn, Windows' when Windows has taken it. `hands.Pointer` puts that screen into `Button` and `Motion`, and `Viewer.input` and `Viewer.motion` keep it. Only
  input that names none gets the screen that the session shows.
- No key for it: every one that would fit, such as Ctrl+Alt+Shift with a digit, means something to programs on the other computer.

**The lock screen, the sign-in and an administrator's question** are shown where they are, and then the chosen screen comes back (`seams.ScreenPick`). Whoever
switches meanwhile gets that screen until the question is over or the source is stopped, so a new or returning viewer sees the question first. This also goes for older viewers. Microsoft documents no screen for them, so the host asks: the monitor of
`GetForegroundWindow` on the desktop that has the input, and the main one when there is no such window. **Not tried on a computer with two screens.**

**In `WinSource`:**
- `win/capture/screens.blood` asks DXGI for all outputs of all cards that are part of the desktop, at each start and every 2 seconds. On the AI PC, with one screen, that takes 1 ms. `number` is a hash of the monitor's
  device path, so it survives moving, turning and a restart of the program. `label` counts from 1 in the order of `\\.\DISPLAYn`. Microsoft documents no way to ask
  for the number that its settings show, so on some computers they may differ.
- Capture and encoder run on the card that the screen hangs on, because Windows duplicates it only there. When the screens hang on more than one card, each card is tried once
  with a real encoder. Screens on a card without one are left out and counted in `left_out`, not listed.
- Windows gives a turned screen as the panel has it, so the shader that makes a picture smaller also turns it.
  A test on the AI PC's card compares every pixel of all three turns with Microsoft's sample. No turned screen was tried.
- `HostSource.start` gets `Wanted.screen` (0 is the main one) and `asks`, which rises with each wish. `SourceEvent.Screens` comes at each start before the first `Stream`, and on
  each change. `Wanted.among(list)` forgets a screen that is gone.
- `Injector.screen(on)` finds the place in real pixels. Without that screen nothing is pressed and nothing moves, but what is down is still let go of.

### A Mac as the host, from version 5 on
The design, and what is not proven: [MACHOST.md](MACHOST.md). A viewer of 0.4.1 or older needs nothing new to see and use a Mac. Version 5 adds three things, and none of them is ever sent below it.

| Message | From | What |
|---|---|---|
| `Control.Computer(System)`, item 9 | host | `Windows` or `Mac`. At the start of a new session, before the first `Stream`. Not said again when a session is resumed. A host that doesn't say it is a Windows PC |
| `HostStatus.LockedHere`, 6 | host | No picture, because the computer is locked. Version 3 and 4 hear `Starting` instead, 1 and 2 hear `Locked` (`HostStatus.said_to`) |
| `InputEvent.Keys(KeyStyle)`, tag 7 | viewer | `Pc` or `Mac`: how the keys that follow are meant. It is in the input stream, so it can't be overtaken by a key |

- **The styles:** in `Pc` the Mac turns the usual Ctrl keys into Command, and the Windows key too (`MacTyping`, `pkg/keys`). In `Mac` nothing is exchanged. `Pc` holds until something else is said, and again at each new session.
- **Only a Mac hears `Keys`.** `Viewer` sends it after `Computer(.Mac)` and after each resumed `Welcome`, before any key. It presses nothing, so it also counts while the viewer only looks. `WinHands` ignores it.
- A program that serves a Mac must set `HostSettings.computer` to `.Mac`. Without a word it is `.Windows`.

| `Viewer` | Gives |
|---|---|
| `computer() -> System` | What the host said it is |
| `keys() -> KeyStyle` | How the host takes the keys that are handed in from now on. Ask after each `receive` and before the next key. When it changes, let go of everything first |
| `set_keys(style)`, `ViewerSettings.keys` | The wish. It stays through a break and into the next session, and only counts for a Mac |

### The kinds of traffic

| | Messages | Rule |
|---|---|---|
| Reliable | `Control`, `Input` | Items are numbered from 1 for each stream and direction. Repeat them until `Confirm.next` passes them. Apply each once, in order |
| Newest wins | `Motion`, `Pointer` | The highest packet number counts. The last one is repeated a few times with new numbers, or its loss would go unnoticed. Scrolling is a running total, so a lost packet loses no movement |
| Picture | `Video`, `Resend`, `Refresh` | See below |
| Pointer image | `Shape` | In parts, like a frame. A viewer that sees an unknown number in `Pointer.shape` asks with `Resend` |
| Timing | `Ping`, `Pong`, `Report` | Round trip, clock difference, arrival times. A resent part gets a new packet number, so a `Report` is never ambiguous |

### Pictures
- Frames rise by one while the host runs, so a later session begins with a higher number. They arrive in the order they are shown:
  no encoder here reorders. `base` is the frame that a frame builds on, and 0 means a complete picture. A viewer hands a frame to its
  sink only after its base.
- `Frame.part(i)` cuts, and `index * PART_LEN` says where a part belongs. Every part but the last is full. A viewer needs only one
  part to know the size of the whole, at most 8 MiB. A complete picture can be several times one frame's share of the bitrate, so
  the sender paces every frame. Don't reserve memory for more than a few frames at once.
- All parts of a frame must agree in everything but `index` and `data`. The parser sees one packet at a time, so `session` checks
  this.
- `shown_us` belongs to the picture, not to the frame. A frame that repeats an unchanged picture, to sharpen it or to repair it,
  carries the time of the first one. So two frames with the same `shown_us` show the same picture, and a meter counts it once.
- Missing parts: `Resend` while there is time. After that `Refresh { lost, last_good }`, repeated until a frame arrives that
  builds on `last_good`, on an older one the viewer has, or on nothing.

### Input
- `Key.usage` is the USB HID number of the key's place (page 7). It tells left from right and the number pad from the rest. The host's layout says
  what it types. A Mac exchanges two codes on European keyboards, and `bloodmoon.keys.plain_code` puts them back.
- `Pad` is for number-pad keys that mean a digit or the decimal point on the viewer. The host types the meaning.
- `Button` carries its own place. A `Motion` in a packet older than that button's packet is ignored.
- `Spot` runs from 0 to 65535 across the picture. Pixel = value * width / 65536.
- With `view_only`, or after `Control.ViewOnly(true)`, the host drops input itself. It doesn't rely on the viewer.
- On Windows the only call that presses anything is `Injector.send` in `win/input`. `RealInjector` makes it, and `NotedInjector` stands in for
  it. A program provides the real one only after an explicit switch (`share --inject`), and a test never does.
- The host's program calls `HandsCare.settle` in every round. Windows takes no release while the lock screen is up, so it is kept until then.
- Never kill a program that presses keys: it can't let go then. `win/share/run.ps1 -Stop` sets an event, the program says goodbye and lets go,
  and only one that doesn't end within 5 seconds is killed. Tried on the PC with a test key held and its viewer killed, without pressing anything.
- A lost connection, a takeover or an end: the host calls `HostInput.release_all`. Scroll totals begin at 0 again after it.

## 3. Interfaces (`pkg/seams/seams.blood`)

Blood services. The session code says `needs { ... }`, and each platform writes a `layer`.

| Service | Made by | Used by | In a test |
|---|---|---|---|
| `PacketClock` | each platform | everything with time | `bloodmoon.sim.ManualClock` |
| `PacketNet` | each platform; `mac.net.MacHostNet` for a shared Mac | `host`, `view` | `bloodmoon.sim.MemoryNet` |
| `HostSource` | `win.encode` with `win.capture`, `mac.encode` with `mac.capture` | `host` | `bloodmoon.sim.SimSource`, or `ClipSource` for a recorded clip |
| `HostInput` | `win.input`, `mac.hands` | `host` | write one that notes the calls |
| `ViewerSink` | `mac.show`, `win.show` | `view` | `bloodmoon.sim.SimSink` |
| `ViewerInput` | `mac.input`, later Windows | `view` | write one that plays a list |
| `Door` | `who` | whoever answers a `Doorman` | write one that says yes or no |
| `Doorman` | `win.door` and `mac.door`, each on a thread of its own | `host` | `bloodmoon.host.DoorHere`, which asks `Door` at once |

- `PacketClock` and `PacketNet` are `shareable`, so threads may use them. The others belong to one thread.
- `session` is plain state: hand it the time and the packets. It needs none of these services, and `bloodmoon.sim.Link` is the bad
  network for its tests: delay, unevenness, loss, copies and a narrow place, all repeatable from a seed.
- `HostSource.next` and `PacketNet.receive` may wait. Nothing else may.
- `ViewerSink.show` shouldn't wait for the decoder: while it waits, packets fill the socket and get lost. `mac.show.MetalThread`
  decodes and draws on a thread of its own. `mac.show.MetalSink` waits, and is for tests.
- `HostSource.start` gets `Wanted.codec`, `rate` and `lines`. The picture's size is `screen.fit(lines, largest)`. A source that can't do one
  of them announces what it does instead, and never claims more. `WinSource` does all three:
  the card makes the picture smaller, and `StreamConfig.screen` still says how large the screen is.
- `HostSource.set_bitrate` is called while the stream runs, when the connection carries less or again more. `HostSource.hold(true)`
  says that too much is still on its way out: make no frames until `hold(false)`, then go on with the newest picture. A picture that
  was never encoded costs nothing, but one that is dropped later costs a repair. `start` ends a hold.
- `HostSource.build_on(n)`: NVENC keeps 15 frames of HEVC, a quarter of a second at 60 a second. For an older `n`, and always with
  H.264, a complete picture comes instead.
- `Door.admit` can take about two seconds, so the session asks through `Doorman`.
- `TailscaleDoor` needs `bloodmoon.who.Blocks`, the list of blocked devices, and reads it for every question. A list that can't be
  read refuses everybody.
- `bloodmoon.host.Keeper.has_address` is asked once a second. When it says no, the loop fails with `AddressGone`. Then open a new
  socket and call `serve_with` again with the same `Host`: the viewer goes on in its session.
- A viewer whose sink can't open a stream calls `Viewer.cannot_decode`, which says hello again without that codec.
- A worker under `bloodmoon.who.supervise` must write nothing to its standard output: that is the pipe to the supervisor. It has to
  ask something at least every `silent_ms`, or it counts as hanging. `Home.address`, where to listen, serves as that. When its
  standard input closes, `Line.is_broken` turns true and it has 5 seconds to say goodbye.
- `SinkEvent.Broken.last_good` says what the decoder can still build on. VideoToolbox refuses everything after damage until a
  complete picture, and then it is 0.
- Pointer images keep their number for as long as the host runs, also across `HostSource.start`. A sink keeps at least 256, as many
  as the session remembers. A host that was started again begins at 1, so a new image takes the place of an old one with its number.
- A frame is handed over whole. Sending slices before the frame is finished would need another form of `Frame`; nobody needs it yet.
- No clock is shared. `shown_us` and `encoded_us` in a frame are the host's. `Ping` and `Pong` give the difference.
- No frame may say that it was shown after it was encoded: the session drops one whose `encoded_us` is before its `shown_us`.

**What a shared Mac does with them**

- **`HostSource`** is `MacSource`. No screen, a lock, and capture that ends are no failures of `start` or `next`: the source says `LockedHere` or `Starting`, and tries again by itself. `start` fails only without a codec that both can. After the lock comes a new `Stream`
  with a complete picture. Without `Wanted.codec` it takes HEVC 4:2:0 first, and 4:4:4 only when this Mac's encoder has proved it. It makes no H.264. It doesn't end a wait for what is due at a time of its own, so `serve_with` needs a `nap_us` of a few milliseconds.
- **Nothing is seen or pressed unless `mac.sight.Sight` says yes.** Locked, another person's session and "nobody can say" are all a no. `MacSource` asks before each picture that it gives away, `MacHands` before each event. A release is never held back.
- **`HostInput`** is `MacHands`. Apple's call to press a key gives no answer, so a release is owed until the Mac says that the key is up. The program has to call `HandsCare.settle` in every round, as on Windows. That is also the sign of life for the helper, a
  process that lets go of the keys when the host ends, or says nothing for 3 seconds while something is down. Without a helper nothing is pressed.
- The only layer that presses is `SystemPress` in `mac/inject`, inside `RealMacInjector`. No test provides it.
- **`Doorman`** is `DoorThread`, with `OwnedDoor` behind it: the same rule, and a no for everybody while the Mac belongs to another Tailscale user than when sharing was turned on. One round of questions has 2 seconds.
- **`PacketNet`** is `MacHostNet`, at the Mac's Tailscale address only. `AddressWatch` says when the addresses may have changed.
- All but the door's own thread is called from one thread, and the first thread of the program must run the main run loop, or the lock isn't heard of.

## 4. The app's window on Windows, from 0.4.0 on

What was tried, and what came out: [proofs/winapp.md](proofs/winapp.md).

**One drawing, two programs.** `apps/app` draws and decides, `apps/desk` holds what both programs do around it. `mac/app` and `win/app` only connect
that to their system. A rule about the list, a setting or a word on the screen belongs in `apps/app`, never in `win/app`.

| Part | What it needs from the system | Mac | Windows |
|---|---|---|---|
| `desk.Bell` | wake the window's thread | `SocketBell` | `WindowBell`: `blood_win_wake_ui`, then the loop reads the mail itself |
| `desk.Tailnet` | what `tailscale status` says | `Command` | `Pipe`: Tailscale's own pipe, `/localapi/v0/status` |
| `desk.Keep` | three small files | `Kept` | `Files`: `picture.txt`, `removed.txt`, `update.txt` in `%LOCALAPPDATA%\bloodmoon` |
| `desk.Showing` | whether the picture's place is closed | `OnBoard` | in `win/view` |
| `hands.Pointer`, `hands.WindowInput` | pointer places and buttons | `mac/input` | `win/view` |

### The program
- **`bloodmoon.exe` is a program of its own** (`win/app`), beside `bloodmoon-host.exe`. It runs with the person's ordinary rights and asks for no more.
  The service, its worker and the icon load nothing of `ui`. The name comes from `win.door.window_file()`, its two fonts from
  `PLAIN_FONT` and `BOLD_FONT`. They lie beside it.
- **The fonts** are the website's, unpacked while setup is built (`pack fonts`). `win.door.Piece` has one entry for the program and one for each font, and
  `win.door.window_files()` names all three. The fonts' licenses are in the notices.
- **Never start it with an administrator's rights.** Setup's part that runs as an administrator doesn't start it. The person's part does, after the last page.
  When that part is an administrator's too (`Windows.is_admin()`), it starts nothing and the page has only "Close".
- **One for each signed-in person's session.** The first one holds `Local\bloodmoon-window` and has a message-only window of the class `BloodMoonWindow`. A second start
  finds that window, calls `AllowSetForegroundWindow` for its process, sends it the registered message `BloodMoonShow` with a time limit, and ends with 0. The
  first one then restores its window and comes to the front. The message carries nothing, and nothing else is accepted.
- **Closing the window ends this program and nothing else.** Sharing goes on, because the service does it.
- **Who opens it:** the Start menu (no arguments), a click on the icon and "Open" in its menu, and the first button of setup's last page. `bloodmoon-host.exe open` stays
  for shortcuts of older versions, and starts the window too. The box "is running. Its icon is next to the clock" goes.
- **An update** asks open windows to end through the event `Global\bloodmoon-window-stop`, beside the host's own, before it moves files. A window that doesn't end
  mustn't stop the update: Windows lets the file of a running program be renamed, so setup moves it to `Windows\Temp`, which is emptied of it at the next start.

### Sharing this computer
- `State.sharing` is `.None` where nobody can say or change it: on a Mac in a release that can't share one (`MACS_SHARE`), and on Windows where it was installed for viewing only or belongs to another person. Then no switch is drawn.
  Where setup made a host (`kept\person`) that doesn't run, `can` is false: the switch is grey, and the line says so.
- `Msg.Share { on }` → `Act.Share { on }` → the program asks the host → `Note.Sharing(facts)`. **The switch moves when the host has done it, not before.**
- `win/app` uses `win.door.ask_host`, the pipe of the icon, with `.State`, `.On`, `.Off` and `.Open`, and nothing else (`tell_host` is the same with the reason when there is no answer). The pipe's rules stay as they are: the service answers only
  the person whose computer it is. **No new pipe, no new question, no way to the list of blocked devices.** It asks on a thread, because an answer can take a second.
- The line is `win.tray.status`, so that the icon and the window say the same.
- **On a Mac** there is no service and no icon. The switch writes the person's wish into a file, and `launchd` starts the app's own program a second time as the host. Window and host hear of each other through four small files (`mac/host/files.blood`), and the host takes no
  command that starts a picture or presses a key. The words come from `MacHost.sharing` in `apps/app/share.blood`. **The switch says off only when the wish is off and the host is gone.** `Sharing.need` names a permission that is missing.
- **After "Quit" at the icon, opening the window doesn't share again.** The switch is off then: the answer to `.State` says `quit`. Turning it on forgets the quit, says `.Open`, says `.On`, and
  runs the icon's task. Up to 0.3.0 opening from the Start menu shared again. Now that it opens a window for other computers, that would be a surprise.

### The other computer's picture
- `ui` draws through DirectComposition, on top of everything in its window. The picture is a **child window of `ui`'s window**, `win.show.Window.inside`, with the
  usual Direct3D 11 swap chain, below the strip. `ui` leaves those places clear, as on the Mac, and draws settings and messages over it.
- Its place comes from the pixels inside the window: the strip is `STRIP` points high, and one point is pixels divided by points. Don't use `Window.scale` for it.
- The child is disabled, so all of the mouse goes to `ui`'s window. `win/view` takes it there.
- `win.view.Viewer` is all that `win/app` knows of it, always on the window's thread: `new`, `set_window`, `begin(session, address)`, `end`, `round(mut state) -> bool`,
  `next_wish() -> Option<Msg>`, `close`. A session's thread gets a `desk.Job` and reports through `desk.Reporter`.
- Keys go to the other computer only while its picture is live, this window is in front, settings are closed and `how` is `CONTROL`. The low-level keyboard hook is there only for
  that time. When any of it ends, all keys and buttons are let go. Keys are never logged. Ctrl+Alt+Del and Win+L always stay with this computer.
- `how` is `LOOK`, `MEASURE` or `MEASURE_420` in checks: then no hook is set, and no key and no pointer is sent.

### Who changes what

| Branch | Files |
|---|---|
| `r7/list` | `win/app`, `apps/app` (the switch and what Windows' strip needs), `win/tray`, `win/host/icon.blood`, `win/door`, `win/setup`, `win/pack`, `scripts/build-setup.cmd`, notices |
| `r7/view` | `win/view`, `win/show`, `win/decode`, `pkg/hands`, `pkg/keys` |
| Neither without asking | `apps/desk`, `apps/view`, `pkg/session`, `pkg/wire`, `pkg/seams`, `pkg/who`, `mac/*`. Another branch, `r8/screens`, works in some of them |

`win/app/main.blood` calls `win/view` already, so the two branches meet only there. `r7/view` changes nothing in `win/app`; if `Viewer` needs something new, it goes into `Viewer.new`.

## Chosen here, not in the design

- `Input` uses USB HID numbers, because a Mac viewer and a phone don't have Windows' scan codes.
- The port is 24870, in `bloodmoon.product`. It was free on the AI PC on December 30, 2026.
- `HostInput`, `ViewerInput` and `Door` were added to the four interfaces asked for, so that those tracks have an end to build to.
- The version is in `pkg/product/product.blood` and nowhere else. Scripts ask `scripts/version.sh`.
- Lock and Ctrl+Alt+Del requests, sound and clipboard have no messages yet. They come with their milestones.
