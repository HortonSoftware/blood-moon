# Remote (no name yet)

One app that shows and controls your own computers from each other, written in Blood. First: the AI PC's screen on the MacBook.

- The plan: `/Users/stephenhorton/projects/blood-remote-study/DESIGN.md`
- What the parts agree on: [docs/CONTRACTS.md](docs/CONTRACTS.md)
- Compiler and tools: [docs/TOOLCHAIN.md](docs/TOOLCHAIN.md)

State: the contracts and simulated ends are done and tested. Nothing captures, connects or shows a real screen yet.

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
blood build remote.NAME.main -o out/NAME      # once that package has a `pub fn main`; none has one yet
```

On the AI PC, started from the Mac. This copies the working tree to `C:\Users\Stephen\projects\blood-remote\src\BRANCH` first:

```sh
scripts/to-windows.sh 'scripts\check.cmd'
scripts/to-windows.sh 'call scripts\env.cmd && blood build remote.NAME.main -o ..\..\out\NAME.exe'
```

## Layout

| Folder | Package | Holds | State |
|---|---|---|---|
| `pkg/product` | `remote.product` | The name, and everything made from it | done |
| `pkg/picture` | `remote.picture` | `Picture`: a picture on the graphics card | done |
| `pkg/wire` | `remote.wire` | Every message and its parser | done |
| `pkg/seams` | `remote.seams` | The interfaces between the parts | done |
| `pkg/sim` | `remote.sim` | Simulated clock, network, screen and window | done |
| `pkg/session` | `remote.session` | Channels, resend, reconnect, bitrate | track `session` |
| `pkg/who` | `remote.who` | Tailscale lookup and the rule for who may come in | track `who` |
| `pkg/stream` | `remote.stream` | HEVC and H.264 headers | track `windecode` |
| `pkg/keys` | `remote.keys` | Key tables, number pad, Caps Lock | track `mac` |
| `win/capture`, `win/encode`, `win/input` | `remote.win.*` | The host's side on Windows | track `host` |
| `win/decode`, `win/show` | `remote.win.*` | The viewer's side on Windows | track `windecode` |
| `mac/decode`, `mac/show`, `mac/input` | `remote.mac.*` | The viewer's side on the Mac | track `mac` |
| `apps/host`, `apps/view`, `apps/app`, `apps/meter` | `remote.host` and so on | The programs that join the parts | when joining |

Any new folder with a `package.blood` under `pkg`, `win`, `mac` or `apps` is found by itself. Sound, clipboard, the service,
updates and Android get theirs when their milestone starts.

## Tracks

| Checkout | Branch |
|---|---|
| `~/projects/blood-remote` | `main` |
| `~/projects/blood-remote-host` | `track/host` |
| `~/projects/blood-remote-mac` | `track/mac` |
| `~/projects/blood-remote-session` | `track/session` |
| `~/projects/blood-remote-who` | `track/who` |
| `~/projects/blood-remote-windecode` | `track/windecode` |

A track changes only its own packages. A change to `picture`, `wire`, `seams` or `sim` goes to `main` first, and the tracks
take it from there. Local git only: nothing is pushed.

## The name

`scripts/rename.sh NEWSLUG "New Name"` puts in the real name everywhere. Text that people see must come from `remote.product`.
