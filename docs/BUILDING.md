# Building Blood Moon

- Where it stands: [PLAN.md](../PLAN.md). Measurements: [proofs](proofs)
- What the parts agree on: [CONTRACTS.md](CONTRACTS.md)
- The host on Windows: [RUNNING.md](RUNNING.md). A release: [RELEASING.md](RELEASING.md)
- Compiler and tools: [TOOLCHAIN.md](TOOLCHAIN.md)
- The website: [website](../website), a workspace of its own. The app draws with its `moon` and `press`
- `DESIGN.md`, which some files name, is not in this repo

It is built on a Mac with Apple silicon and a Windows PC with an NVIDIA card, which the Mac reaches over ssh. The texts call that one the AI PC.
For the Mac's part alone, no PC is needed, but `local.env` still has to name one. The Mac needs Xcode's command line tools with Apple Clang 17 or newer, and
[Blood](https://blood-lang.org/) 0.0.30.

## Settings

```sh
cp local.env.example local.env            # once, in the main checkout, then fill it in. Git ignores it, and all worktrees use it
```

## Check, test, build

On the Mac, in any checkout:

```sh
scripts/check.sh                  # check, lint and test the app
scripts/build-app.sh              # out/Blood Moon.app, for this Mac only. Opens nothing
scripts/website.sh check          # the same for the website
scripts/website.sh build          # makes website/docs again; -- --dev is faster
scripts/website.sh branch         # puts the committed website/docs on the local branch gh-pages
scripts/release.sh                # the two downloads and their sums, in out/release: see RELEASING.md
```

or one at a time:

```sh
. scripts/env.sh                  # our compiler, for this shell only
blood check --all-errors
blood lint
blood test                        # everything; `blood test bloodmoon.wire` for one package, -k TEXT for some tests
blood build bloodmoon.NAME.main -o out/NAME      # for a package with a `pub fn main`
```

On the AI PC, started from the Mac. This copies the working tree to `PC_ROOT\src\BRANCH` first, without the website's pages:

```sh
scripts/to-windows.sh 'scripts\check.cmd'
scripts/to-windows.sh 'call scripts\env.cmd && blood build bloodmoon.NAME.main -o out\NAME.exe'
```

## Try it

```sh
scripts/to-windows.sh 'scripts\build-setup.cmd'  # out\bloodmoon-setup.exe, the one file for Windows. Installs nothing
scripts/build-share.sh                    # once in each checkout, and after changes: builds the host's program on the AI PC
mac/view/try.sh offscreen desktop 60      # shows nothing, prints numbers
mac/capproof/try.sh screens               # this Mac's screens as a viewer would see them. Needs no permission
mac/capproof/try.sh capture 10            # NEEDS THE PERMISSION to record the screen, and ends at once without it. Counts pictures, keeps none
mac/app/check.sh                          # the whole app against the AI PC, without showing it
mac/app/open.sh look                      # OPENS THE APP here and takes the focus. It only looks
mac/app/open.sh control                   # the same, and this keyboard and mouse work on the PC. Ask at both computers first
mac/view/try.sh window desktop 300        # opens a window here and takes the focus. It only looks
mac/view/try.sh control desktop 300       # the same, and this keyboard and mouse work on the PC. Ask at both computers first
```

The PC has one screen, one encoder in use and one port 24870, so only one checkout can measure at a time. A second one is refused.

## Layout

| Folder | Package | Holds | State |
|---|---|---|---|
| `pkg/product` | `bloodmoon.product` | The name, and everything made from it | done |
| `pkg/picture` | `bloodmoon.picture` | `Picture`: a picture on the graphics card | done |
| `pkg/wire` | `bloodmoon.wire` | Every message and its parser | done |
| `pkg/choice` | `bloodmoon.choice` | Low, Medium, High, and each number of the picture | done |
| `pkg/update` | `bloodmoon.update` | Asks GitHub for the latest version, and compares | done |
| `pkg/seams` | `bloodmoon.seams` | The interfaces between the parts | done |
| `pkg/source` | `bloodmoon.source` | What every host's screen source does alike: which picture is encoded next, how often, and which frames may be built on | done |
| `pkg/sim` | `bloodmoon.sim` | Simulated clock, network, screen and window | done |
| `pkg/session` | `bloodmoon.session` | Channels, resend, reconnect, bitrate | done |
| `pkg/who` | `bloodmoon.who` | Tailscale lookup and the rule for who may come in | done |
| `pkg/stream` | `bloodmoon.stream` | HEVC and H.264 headers | done |
| `pkg/annexb` | `bloodmoon.annexb` | What Apple's encoder gives, as frames of the wire, and which ones the next may build on | done, no live encoder yet |
| `pkg/inner` | `bloodmoon.inner` | What the host's network part and its screen part say to each other | done |
| `pkg/keys` | `bloodmoon.keys` | Key tables, number pad, Caps Lock | done |
| `win/capture`, `win/encode` | `bloodmoon.win.*` | The host's side on Windows | done |
| `win/input` | `bloodmoon.win.input` | Keys and buttons into Windows, and which are down when a program crashes | done |
| `win/typeproof` | `bloodmoon.win.typeproof` | The number pad in Notepad, for an agreed time | not run |
| `win/net`, `mac/net` | `bloodmoon.win.net`, `bloodmoon.mac.net` | One UDP socket each | done |
| `win/share`, `mac/view` | `bloodmoon.win.share`, `bloodmoon.mac.view` | The two programs, for proofs so far | done |
| `mac/threads`, `pkg/queue` | `bloodmoon.mac.threads`, `bloodmoon.queue` | Real-time threads, and what waits for a decoder | done |
| `mac/plain`, `win/plain` | `bloodmoon.mac.plain`, `bloodmoon.win.plain` | Plain UDP between the two computers, to compare with | done |
| `win/host` | `bloodmoon.win.host` | The host as it is installed: service, network, screen and icon. `bench.ps1` makes the test machine | done |
| `win/tray` | `bloodmoon.win.tray` | The icon next to the clock: who is connected, on and off, a newer version, quit | done |
| `win/door` | `bloodmoon.win.door` | The thread that asks who is calling, and what the icon and the service say to each other | done |
| `win/setup` | `bloodmoon.win.setup` | The one file to download: installs, updates, removes, blocks a device | done |
| `win/pack` | `bloodmoon.win.pack` | Not shipped: puts the icon and the files into the programs for Windows | done |
| `win/standin`, `win/standenc` | `bloodmoon.win.standin`, `bloodmoon.win.standenc` | Not shipped: Tailscale, a viewer and NVIDIA's encoder for the test machine of [LOCKSCREEN.md](LOCKSCREEN.md) | done |
| `mac/provewho` | `bloodmoon.mac.provewho` | Not shipped: asks the real Tailscale of this Mac who is calling, and measures | done |
| `apps/soak`, `win/soak`, `apps/far` | `bloodmoon.*soak`, `bloodmoon.far` | Loops that look for growing memory | done |
| `win/decode`, `win/show` | `bloodmoon.win.*` | The viewer's side on Windows | done |
| `mac/decode`, `mac/show`, `mac/input` | `bloodmoon.mac.*` | The viewer's side on the Mac | done |
| `apps/host`, `apps/view`, `apps/meter` | `bloodmoon.host`, `bloodmoon.view`, `bloodmoon.meter` | The loops that join the parts, and the meter | done |
| `apps/app` | `bloodmoon.app` | The app that people open: its states and how they look | done |
| `apps/desk`, `pkg/hands` | `bloodmoon.desk`, `bloodmoon.hands` | What the Mac's and Windows' app programs share: mail between threads, the list, files, sessions, the pointer | done |
| `win/app`, `win/view` | `bloodmoon.win.app`, `bloodmoon.win.view` | The app's program on Windows, and other computers' screens in it | done |
| `win/apptrial` | `bloodmoon.win.apptrial` | Not shipped: how `ui` works on Windows | done |
| `mac/app`, `mac/bundle` | `bloodmoon.mac.app`, `bloodmoon.mac.bundle` | The app's program on the Mac, and its bundle | done |
| `mac/hands`, `mac/sight` | `bloodmoon.mac.hands`, `bloodmoon.mac.sight` | Sharing a Mac, see [MACHOST.md](MACHOST.md): what the viewer's keys and mouse are there, and when nothing may be pressed or seen | done. A real lock was never tried |
| `mac/inject` | `bloodmoon.mac.inject` | Sharing a Mac: presses the keys, and the helper that lets go of them when the host is gone | done, and never pressed a real key |
| `mac/injectproof` | `bloodmoon.mac.injectproof` | Not shipped: host and helper as real processes that press nothing. `mac/injectproof/try.sh` | done |
| `mac/share` | `bloodmoon.mac.share` | Sharing a Mac: what the host and the helper do, for `mac/app` | not proven with a real screen or real keys |
| `mac/shareproof` | `bloodmoon.mac.shareproof` | Not shipped: `mac/share` in a terminal, with a made-up picture, a clip or the screen. `mac/shareproof/try.sh` | done |
| `win/lookproof` | `bloodmoon.win.lookproof` | Not shipped: a viewer on Windows that shows nothing and counts the made-up picture of `mac/shareproof` | done |
| `mac/door` | `bloodmoon.mac.door` | Sharing a Mac: the thread that asks Tailscale who is calling | done, no yes for a second device was seen yet |
| `mac/host` | `bloodmoon.mac.host` | Sharing a Mac: the files between window and host, how the host ends, and the window's side of the switch | built, launchd was never asked |
| `mac/capture` | `bloodmoon.mac.capture` | Sharing a Mac: screens, pictures and pointer | built, not run with a real picture |
| `mac/capproof` | `bloodmoon.mac.capproof` | Not shipped: counts the real screen's pictures and their times | needs the permission |
| `mac/encode` | `bloodmoon.mac.encode` | Sharing a Mac: VideoToolbox, and everything together as a `HostSource` | built, not tried with a real screen |
| `apps/shots` | `bloodmoon.shots` | Draws every state into a picture | done |

Any new folder with a `package.blood` under `pkg`, `win`, `mac` or `apps` is found by itself. Sound, clipboard
and Android get theirs when their milestone starts.

## Names

Text that people see takes the name from `bloodmoon.product`. In code it is `bloodmoon`, in file and task names `blood-moon`. The two bytes that begin
every packet, `RM`, are older than the name and stay.
