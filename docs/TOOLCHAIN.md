# Tools

Pinned: **Blood 0.0.28**, in `workspace.blood`. Upgrade on purpose, from the Mac, and never in a track's branch.

| | MacBook | AI PC |
|---|---|---|
| Blood 0.0.28 | `MAC_TOOLS/mac/v0.0.28`, a copy of the release already on this Mac | `PC_ROOT\tools\blood-0.0.28`, from the release page, SHA-256 `096ab95093b94792736121437f43f5eed7a240d14030196c126db79dd1f6aa0b` |
| C compiler and linker that Blood calls | `/usr/bin/clang` from Xcode, through `BLOOD_CC` | Zig 0.17.0 behind small stand-ins named `clang.exe` and `lld-link.exe`, copied from another project on that PC |
| System libraries | Xcode's SDK | Microsoft C++ Build Tools 2022 and the Windows SDK, already installed, only read |
| Settings | `. scripts/env.sh` | `call scripts\env.cmd` |
| Set up again | `cp -cRp ~/.blood/toolchains/v0.0.28 MAC_TOOLS/mac/` | `scripts\setup-windows.ps1 -From FOLDER`, where FOLDER has `zig-0.17.0` and `shim` |

`MAC_TOOLS` and `PC_ROOT` are yours to choose, in `local.env`: see [local.env.example](../local.env.example). On the PC the
scripts find their folder from where they lie, `PC_ROOT\src\BRANCH`.

Both settings files change one shell only. Neither computer's PATH, profile or existing Blood is changed.

- Windows programs are linked on Windows. `blood check` on the Mac still checks all Windows code.
- `BLOOD_TOOLCHAIN_AUTO=0` on the Mac and `BLOOD_TOOLCHAIN=local` on the PC keep Blood from fetching another version.
- The PC uses 4 threads (`BLOOD_JOBS`), because other work runs there.
- On Windows the cache must lie outside the checkout, so it is in `PC_ROOT\cache`.

## Rules for Blood 0.0.28

From report 1 of the study, and from building this base:

- One change per statement. `f(v, g(mut v))` can read `v` after the change.
- Write the return type on a closure that uses `?`.
- No `@inline` on a function that takes a closure that can fail.
- One namespace per package.
- `std.Unsafe` can't enter `Thread.spawn` (#12218). Let the system make the thread with a `@c_fn` entry, or look up all
  addresses first.
- A trap in a callback ends the program. Check every length from outside before using it.
- A `priv fn Type.method` is seen only in its own file. A `priv fn name` is seen in the whole package.
- A slice cut from a local reader can't be returned. Cut it from the parameter, as `take_rest` in `wire` does.
