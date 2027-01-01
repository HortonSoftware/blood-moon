# Tools

Pinned: **Blood 0.0.30**, in `workspace.blood`. Upgrade on purpose, and never in a track's branch.

| | MacBook | AI PC |
|---|---|---|
| Blood 0.0.30 | `MAC_TOOLS/mac/v0.0.30`, a copy of the release already on this Mac, whose archive has SHA-256 `302e8fa1c7cdf15822870f8c4577eb7fd1f4796f06beedba6f545f2ac55007ed` | `PC_ROOT\tools\blood-0.0.30`, from the release page, SHA-256 `cd2afe5aeeb4a63d72cf7800b27bb349a99b069ddbae7592852778dbf9fddbec` |
| C compiler and linker that Blood calls | `/usr/bin/clang` from Xcode, through `BLOOD_CC`. Since 0.0.30 Blood refuses anything older than Apple Clang 17: `/usr/bin/clang --version` says which it is | Zig 0.17.0 behind small stand-ins named `clang.exe` and `lld-link.exe`, copied from another project on that PC |
| System libraries | Xcode's SDK | Microsoft C++ Build Tools 2022 and the Windows SDK, already installed, only read |
| Settings | `. scripts/env.sh` | `call scripts\env.cmd` |
| Set up again | `cp -cRp ~/.blood/toolchains/v0.0.30 MAC_TOOLS/mac/` | `scripts\setup-windows.ps1 -From FOLDER`, where FOLDER has `zig-0.17.0` and `shim` |

`MAC_TOOLS` and `PC_ROOT` are yours to choose, in `local.env`: see [local.env.example](../local.env.example). On the PC the
scripts find their folder from where they lie, `PC_ROOT\src\BRANCH`.

Both settings files change one shell only. Neither computer's PATH, profile or existing Blood is changed.

- Windows programs are linked on Windows. `blood check` on the Mac still checks all Windows code.
- `BLOOD_TOOLCHAIN_AUTO=0` on the Mac and `BLOOD_TOOLCHAIN=local` on the PC keep Blood from fetching another version.
- The PC uses 4 threads (`BLOOD_JOBS`), because other work runs there.
- On Windows the cache must lie outside the checkout, so it is in `PC_ROOT\cache`.

## Rules for Blood 0.0.30

From report 1 of the study, and from building this base. They were written for 0.0.28. The first was tried again with 0.0.30 and is still so,
#12218 is still open, and the others were not tried again:

- One change per statement. `f(v, g(mut v))` can read `v` after the change.
- Write the return type on a closure that uses `?`.
- No `@inline` on a function that takes a closure that can fail.
- One namespace per package.
- `std.Unsafe` can't enter `Thread.spawn` (#12218). Let the system make the thread with a `@c_fn` entry, or look up all
  addresses first.
- A trap in a callback ends the program. Check every length from outside before using it.
- A `priv fn Type.method` is seen only in its own file. A `priv fn name` is seen in the whole package.
- A slice cut from a local reader can't be returned. Cut it from the parameter, as `take_rest` in `wire` does.
