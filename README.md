# Remote (no name yet)

One app that shows and controls your own computers from each other, written in Blood. First: the AI PC's screen on the MacBook.

- The plan: `/Users/stephenhorton/projects/blood-remote-study/DESIGN.md`
- Where it stands: [PLAN.md](PLAN.md). Measurements: [docs/proofs](docs/proofs)
- What the parts agree on: [docs/CONTRACTS.md](docs/CONTRACTS.md)
- Compiler and tools: [docs/TOOLCHAIN.md](docs/TOOLCHAIN.md)

State: the AI PC's desktop is captured, sent over Tailscale, decoded and drawn on the MacBook, so far only in memory. Nobody has
seen it in a window, and no key reaches Windows yet. What is done and what isn't: [PLAN.md](PLAN.md).

## Check, test, build

On the Mac, in any checkout:

```sh
scripts/check.sh                  # check, lint and test everything
```

or one at a time:

```sh
. scripts/env.sh                  # our compiler, for this shell only
blood check --all-errors
blood lint
blood test                        # everything; `blood test remote.wire` for one package, -k TEXT for some tests
blood build remote.NAME.main -o out/NAME      # for a package with a `pub fn main`
```

On the AI PC, started from the Mac. This copies the working tree to `C:\Users\Stephen\projects\blood-remote\src\BRANCH` first:

```sh
scripts/to-windows.sh 'scripts\check.cmd'
scripts/to-windows.sh 'call scripts\env.cmd && blood build remote.NAME.main -o ..\..\out\NAME.exe'
```

## Try it

```sh
scripts/build-share.sh                    # once, and after changes: builds the host's program on the AI PC
mac/view/try.sh offscreen desktop 60      # shows nothing, prints numbers
mac/view/try.sh window desktop 300        # opens a window here and takes the focus. It only looks
```

## Layout

| Folder | Package | Holds | State |
|---|---|---|---|
| `pkg/product` | `remote.product` | The name, and everything made from it | done |
| `pkg/picture` | `remote.picture` | `Picture`: a picture on the graphics card | done |
| `pkg/wire` | `remote.wire` | Every message and its parser | done |
| `pkg/seams` | `remote.seams` | The interfaces between the parts | done |
| `pkg/sim` | `remote.sim` | Simulated clock, network, screen and window | done |
| `pkg/session` | `remote.session` | Channels, resend, reconnect, bitrate | done |
| `pkg/who` | `remote.who` | Tailscale lookup and the rule for who may come in | done |
| `pkg/stream` | `remote.stream` | HEVC and H.264 headers | done |
| `pkg/keys` | `remote.keys` | Key tables, number pad, Caps Lock | done |
| `win/capture`, `win/encode` | `remote.win.*` | The host's side on Windows | done |
| `win/input` | `remote.win.input` | Keys and buttons into Windows | missing |
| `win/net`, `mac/net` | `remote.win.net`, `remote.mac.net` | One UDP socket each | done |
| `win/share`, `mac/view` | `remote.win.share`, `remote.mac.view` | The two programs, for proofs so far | done |
| `win/decode`, `win/show` | `remote.win.*` | The viewer's side on Windows | done |
| `mac/decode`, `mac/show`, `mac/input` | `remote.mac.*` | The viewer's side on the Mac | done |
| `apps/host`, `apps/view`, `apps/meter` | `remote.host`, `remote.view`, `remote.meter` | The loops that join the parts, and the meter | done |
| `apps/app` | `remote.app` | The app that people open | missing |

Any new folder with a `package.blood` under `pkg`, `win`, `mac` or `apps` is found by itself. Sound, clipboard, the service,
updates and Android get theirs when their milestone starts.

## Tracks

The five track branches are merged into `main`. Their checkouts beside this one are no longer needed. Local git only: nothing
is pushed.

## The name

`scripts/rename.sh NEWSLUG "New Name"` puts in the real name everywhere. Text that people see must come from `remote.product`.
