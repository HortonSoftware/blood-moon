# The lock screen, the sign-in screen and the administrator's question

**State: built, and tried from end to end in a virtual machine with stand-ins for NVIDIA's encoder and for Tailscale. Not yet tried on a real PC.** After a restart, at the
lock screen and at an administrator's question, a viewer connects as usual, sees the screen and types, and the same session goes on to
the desktop.

Not part of it: sound, clipboard, a Windows viewer, a Lock button, storing or filling in passwords, automatic sign-in, Remote Desktop
sessions. Only the session on the computer's own screen (the console session) is shared.

## 1. Who runs as what

One program, `bloodmoon-host.exe`, in four roles.

| Role | Runs as | Where | Does | Never |
|---|---|---|---|---|
| **Service** | SYSTEM, started by Windows at boot | session 0 | Starts the others and starts them again, asks Tailscale (`pkg/who`), block list, on and off, log | reads a network packet, touches the screen |
| **Net** | LocalService, all privileges removed, integrity level Low | session 0 | The UDP socket, the session, the bitrate | Tailscale, files, the screen |
| **Screen** | SYSTEM | the console session, `winsta0\winlogon`, then whichever desktop gets the input | Capture, NVENC, keys and mouse, the list of held keys | a socket, a path or a command from anyone |
| **Icon** | the person, ordinary rights | their session, started by the task at sign-in | The icon next to the clock, on, off, quit, update check | anything privileged |

Why Screen is SYSTEM: Microsoft's page for `DuplicateOutput` asks for LOCAL_SYSTEM on the secure desktop, and `SendInput` reaches only
programs of the same or a lower integrity level. Why one Screen for all desktops, not a second one for the locked ones: the session
stays the same through sign-in, lock and administrator's questions, so one process can follow. Pictures then never leave the card, and only
encoded frames go to Net.

- **Service:** `SERVICE_AUTO_START`, not delayed, quoted path, no dependency on Tailscale (it waits for an address, as today). It
  calls `StartServiceCtrlDispatcherW` first thing and accepts stop, preshutdown and session changes.
- **Net:** `LogonUserW("LocalService", "NT AUTHORITY", LOGON32_LOGON_SERVICE)`, then every privilege removed (`SE_PRIVILEGE_REMOVED`), level
  S-1-16-4096, then `CreateProcessAsUserW` with only its own pipe ends in the handle list. It is in a job that ends with Service.
- **Screen:** Service's own token duplicated with `TokenSessionId` set to `WTSGetActiveConsoleSessionId()`. A job in session 0 refuses a
  process of another session (error 5, tried), so Screen holds a handle to Service and ends itself when Service ends. **This is needed:**
  in the trial the old one stayed when Service was killed, and two were capturing.

## 2. How they talk

    Net  ◄── stdin/stdout, the questions of pkg/who, as today ──►  Service  ── starts ──►  Screen
    Net  ◄──────────── one pipe, the messages of pkg/inner ───────────────────────────►  Screen
    Icon ◄── one pipe: one byte, and 67 back ──►  Service

**Net and Screen.** Service creates `\\.\pipe\ProtectedPrefix\Administrators\bloodmoon-screen-<random>`: a name that only administrators
can create, access for SYSTEM only, `FILE_FLAG_FIRST_PIPE_INSTANCE`, one instance, `PIPE_REJECT_REMOTE_CLIENTS`. Screen opens it. Service checks that
`GetNamedPipeClientProcessId` is the process it just started, copies its own end into Net with `DuplicateHandle`, tells Net the number, and
closes its own. Net can't open such a pipe by itself.

- Service waits for {the pipe, the end of Screen, stop, 5 seconds} together, never for the pipe alone. Windows ends Screen while a person signs out,
  and the first proof then waited for ever.
- An inherited handle did reach a process in another session in the trial. Microsoft's page says that it can't, so nothing relies on it.
- Net hears of a new Screen through a small read-only section {count, handle} and an event, both inherited at its start.

**`pkg/inner`** (new, pure, no Windows in it). Both sides treat the other as hostile: lengths, ranges and enums are checked with the
rules of `pkg/wire`, an unknown or damaged message closes the pipe, and there is one way to write each.

| To Screen | To Net |
|---|---|
| `Start(Wanted)` (answered by `Started`, so that what the last one still had to say isn't taken for the new one's), `BuildOn(u32)`, `Bitrate(u32)`, `Hold(bool)`, `Stop` | `Started`, `Failed(SourceError)` |
| `Input(InputEvent)`, `Motion(Motion)`, `ReleaseAll` | `Stream`, `Frame` (at most 8 MiB), `Pointer`, `Shape`, `Status(HostStatus)` |

There is no message with a path, a name, a command or a desktop to choose.

**In Net** a layer `FarSource` provides `HostSource` and `HostInput` over the pipe, so `apps/host` and `pkg/session` don't know that anything changed.
- It keeps the last `Wanted` and sends `Start` again on each new pipe. Meanwhile it says `Status(.Starting)`.
- It adds an offset, so that frame, config and shape numbers go on rising across a new Screen. Base 0 stays 0, and `build_on` of a frame from the
  old Screen becomes 0.
- `Status` comes just **before** `Stream`, so the viewer never hears `Showing` over a lock screen.

**Icon and Service.** A pipe under the same prefix; SYSTEM and administrators may do all, the person's SID may read and write but not
create an instance. It asks for the state, on, off, quit or open, each one byte, and hears what the host does, whether it is off, and the
ID of the connected device (`win/door/ask.blood`). Nothing else exists.

## 3. Following the screen

**Desktops.** The capture thread and the input thread each look with `OpenInputDesktop` and `UOI_NAME`, and call `SetThreadDesktop` when the name has
changed: before every key, before every picture, and on `DXGI_ERROR_ACCESS_LOST`. These threads must own no window and no hook, or Windows refuses.
A new session refuses duplication (0x80070005) or has no screen for its first 0.3 to 1.5 seconds: try again every 50 ms and say
`Starting`, not `NoEncoder`.

**What is locked.** Not the name of the desktop. The clock picture of the lock screen is on `Default`, the ordinary desktop, and only the page with the
password is on `Winlogon`; an administrator's question is on `Winlogon` too. The state comes from `WTSSessionInfoEx`:

| `WTSUserName` | Flag | Desktop | Means | Viewer hears |
|---|---|---|---|---|
| empty | any | any | sign-in screen | `LockScreen` |
| somebody | 0, locked | any | lock screen | `LockScreen` |
| the person | 1 | `Default` | desktop | `Showing` |
| the person | 1 | `Winlogon` | administrator's question, or a lock that began up to half a second ago | `Showing` |
| somebody else | 1 | any | another person at work | `Locked`, and no picture |

The flag's meaning is as on Windows 8 and later. -1 means that Windows doesn't know yet: treat it as somebody else.

**Several screens.** While Windows asks something, the screen with that question is shown, and then the chosen one again: see [CONTRACTS.md](CONTRACTS.md), "Several
screens". Only made-up layouts were tried.

**Display off.** By default Windows turns the display off one minute after locking. Capture then gives **no picture at all**, so a viewer who connects would
wait for ever. On `Start` Screen moves the mouse by nothing (`SendInput`, `MOUSEEVENTF_MOVE`, 0, 0), which turns the display on, and holds
`SetThreadExecutionState(ES_CONTINUOUS | ES_DISPLAY_REQUIRED)` until `Stop`. That call alone doesn't turn it on. The computer's
power settings are never changed.

**Held keys.** On a change of desktop everything held is let go **on the new desktop** before the next key, and forgotten; a later "up" from the viewer is
ignored. Windows itself had already let go in the trial, and an extra "up" does no harm. In a crash without a change of desktop the key stays down
(seen), so the list of held keys is in a section that only SYSTEM opens, and the next Screen in that session lets go first, **after** it has
moved to the input desktop: before that Windows says that nothing is down. When the pipe to Net breaks, Screen lets go of everything.

**Several people.** Setup keeps the SID of the person it was installed for. Pictures and keys flow only when that person's session is on the
screen, or nobody is signed in, or it is locked. Screen checks this for each picture and each key, and in doubt sends nothing. Windows says "locked" up to half
a second late, so over another person's session the clock page counts as a lock screen only after a second without a change. A switch of
people or a sign-out changes the console session: Service ends Screen and starts one in the new session. 0xFFFFFFFF from
`WTSGetActiveConsoleSessionId` means "in between": wait. The viewer's session lives in Net and goes on.

**Ctrl+Alt+Del:** left out. A Windows 11 that belongs to no organisation doesn't ask for it (`DisableCAD` is 1 on the fresh machine, and its sign-in
screen took a password without). `SendSAS` would need a policy for the whole computer. A computer whose organisation demands it can't be
signed in to from a viewer; RUNNING.md says so.

## 4. When something ends

| What | Then |
|---|---|
| Screen crashes | A new one at once, then 250 ms, doubled up to 10 s. The session goes on, the viewer sees "Starting" briefly. Trial: capture was open again after 40 to 230 ms |
| Screen ends with 0x40010004 | Windows is signing somebody out. Not a crash: no longer waits, try every 250 ms until the session changes |
| Net crashes | As today: a new one, and the viewer says hello again |
| Service crashes | Windows starts it again after 1 s (`sc failure … restart/1000`, `failureflag 1`). Net ends by the job, Screen by itself |
| Tailscale stops | As today: no address, no socket, look again each second |

**Nothing typed may reach a file.** `SetErrorMode` and `WerSetFlags(WER_FAULT_REPORTING_FLAG_NOHEAP)` in Net and Screen, no error output from either, only fixed words with
numbers in the log, no key and no count of keys. The buffers of the pipes with input are overwritten after use. What Net has unpacked from
a packet, and the queue of its session, are not: they go when their memory is used again. A trap message must not contain data.

## 5. Files and setup

| What | Where | Who can change it |
|---|---|---|
| Programs | `Program Files\Blood Moon` | administrators, as today |
| `blocked.txt`, `person` (a SID), `off`, `host.log` | `Program Files\Blood Moon\kept` | administrators. Anyone may read `blocked.txt` and the log |

Not `ProgramData`: any user can make a folder there first (tried). Installing takes over the old `%LOCALAPPDATA%\bloodmoon\blocked.txt` once, with the
strict parser, and keeps going only if that worked. `bloodmoon-setup block` then needs an administrator and asks for one.

- Setup replaces the task that starts the host by the service, and a task that starts the icon. Remove undoes both.
- An update may run through the only way into that computer. It keeps the old files until the new service has answered and has made one picture as SYSTEM
  (`host try`), and goes back otherwise. Before it changes anything it writes a note and makes a task that goes back, or ends the update, when setup itself
  was interrupted: see RUNNING.md. The test in `win/setup/plan_tests.blood` stops an update before each of its steps, and the way back at each of its own.
- While that note is there, Net ends without a goodbye, so a viewer comes back by itself.
- **Tailscale must "Run unattended"**, or it has no address before sign-in. Setup reads the setting (`ForceDaemon`) and says so when it is off; it doesn't change it.

## 6. Threat model

What is at stake: whoever controls Screen has the computer, and what is typed at these screens are passwords.

### An ordinary program on the PC, run by the person
| It tries to | Answer |
|---|---|
| Take our pipe name first and play Service or Screen | It can't create names under `ProtectedPrefix\Administrators` (tried: refused), and the name is random |
| Open the pipe between Net and Screen | SYSTEM only, one instance and taken at once; the client's process is checked |
| Take the names of sections or events first | Those between our processes have no name. The board for held keys is `Global\`, random, SYSTEM only, and made by Service, which refuses one that exists |
| Replace a program or a DLL | `Program Files`, and DLLs only from System32 (`/DEPENDENTLOADFLAG:0x800`, as today) |
| Unblock a lost device | The list is now administrators' only. **Better than 0.2.0** |
| Send orders through the icon's pipe | It can turn sharing on or off, as the person can. No more |
| Connect to the host itself, to get SYSTEM's keyboard | Refused: `ThisComputer`. The most important rule here, because Screen can answer an administrator's question |
| Draw a false lock screen | Possible, as for somebody at the desk. We can't tell |

A program that runs as an administrator already has the computer.

### Another person with an account on the PC
- Doesn't see or steer the installer's session, and isn't seen: their unlocked desktop sends no picture and takes no key.
- Can't use the icon's pipe (SID), nor change what is kept. Can read which devices are blocked and the log.
- The lock and sign-in screens are the same for all, so the viewer sees those, also over another person's locked session.
- An administrator among them has the computer anyway.

### A hostile device in the tailnet
- Another user's, a shared or a tagged device: refused without an answer, before anybody has signed in too, because Service asks Tailscale and
  reads the block list then as well. If Tailscale can't say, nobody gets in.
- Bad packets meet only Net: LocalService, no privilege, level Low, no file it can write, no way to Tailscale.
- **If somebody takes over Net**, they can ask Screen for what a viewer can: the picture, and keys and mouse, also at the lock screen and at an administrator's question.
  Separating the processes doesn't prevent that. It prevents reading files, other sessions, passwords in LSASS, and staying after a restart; and
  `pkg/inner` has nothing that runs a program. In 0.2.0 a taken worker had the person's files.
- **A stolen Mac or a stolen Tailscale account** of the same user can now try passwords at the lock screen from afar. Windows' own lockout after wrong
  passwords applies, and it also means that they can lock the account for a while. A computer without a password is open to it at once. SECURITY.md has to say this.

### Our own mistakes
- Screen holds the most power and parses Net's messages and the pointer's shape. It stays small, and `pkg/inner` gets the same random and damaged input tests as `pkg/wire`.
- NVIDIA's driver library runs as SYSTEM in Screen. It is loaded from System32 only.

## 7. What was proven

In the virtual machine, December 31, 2026: Windows 11 Enterprise evaluation 10.0.26300.9457, Microsoft Basic Render Driver, 1024x768. The programs were those of the
real setup, unchanged. The viewer was `win/standin`, which has the session and the network of the real one but no window. Pictures were decoded from
what it received, looked at, and compared with what Hyper-V shows from outside. Everything ran over loopback.

| Tried | Result |
|---|---|
| Restart, nobody signed in | The viewer was connected and had a picture about 10 s after Windows started |
| Sign in, lock, unlock, administrator's question answered with Yes, all by the viewer | One session, never lost. The desktop came 0.1 s after Enter, a new picture 0.5 s after it. A wrong password could be tried again |
| Display off when a viewer comes | It goes on, picture after a second |
| Another person signs in | `Locked`, no byte of a picture, and neither the Windows key, a click nor Escape at their administrator's question arrived |
| That person locks | The lock screen is there, and the viewer went from it to its own session that was still open |
| Sign-out, switch of people | New Screen in the new session, the same viewer's session goes on. Windows ends Screen up to three times meanwhile |
| Left Shift held, then: Screen killed, Net killed, Service killed, Service stopped, viewer killed, computer locked | Up again each time: as soon as the end was noticed, and after about 2 s when it was the viewer |
| After those | Screen: a new picture after 0.4 s, same session. Net or Service: the viewer says hello again, picture after about 2 s |
| Rights | Net: LocalService, level 4096, 0 privileges, in the job, and the only one with a socket. Icon: the person, level medium |
| Icon: off, on, quit, open | As in RUNNING.md. Off stays off after an update and a restart |
| Block while connected | Sent away at once, not let in again, let in after unblocking |
| Setup: over the released 0.2.0, from its windows and quietly | Blocked devices and "off" kept, also when a list was left from an earlier installation |
| Setup that can't start its host, over 0.2.0 and over itself | The old files byte for byte, running again after 3 s |
| First installation with the port taken | Failed after 31 s; only `setup.log` and the block list left |
| Removal | No service, task, rule, entry, line or file; the block list stays if anybody is on it |
| The made-up password | In none of our files and logs, no event of Windows, no crash report |

Found by it and mended: capture gave up at a display that says it has a rate of 0/0, and the first key on another person's lock screen was dropped.

Also seen: Windows ignores Win+L from `SendInput` (Start opened and searched for "l"), so a viewer can't lock that way. `apps/host` said `Showing` for some
20 ms at every new stream, before `LockScreen` came again. That is mended for new streams; a viewer that says hello after Net or Service began anew still hears `Showing` for 30 to 80 ms first.

**Again with `r6/app` joined (branch `r6/joined`), the same day, the real setup over a real 0.2.0:**

| Tried | Result |
|---|---|
| Update from the released 0.2.0 | 6 s, blocked devices kept, the old task gone |
| Restart, nobody signed in | Viewer connected 9.6 s and a picture 10 s after Windows started |
| Password with capitals, symbols and digits of the number pad; Caps Lock on beforehand | Signed in at the first try. New picture 7 to 13 s after Enter at a sign-in, 1 s or less at an unlock, same session |
| Screen killed with Shift held, on the desktop, at the administrator's question, the lock screen and the sign-in screen | New picture after 0.2 to 0.3 s, same session |
| Net or Service killed there | Hello again and a picture after 2.1 to 2.2 s. The question stayed open |
| Icon killed on the desktop | There again within a minute, the viewer saw nothing of it |
| Another person signs in from the viewer, locks, and back | `Locked` and no picture for 46 s. At their locking ten came before the lock screen, all black |
| Blocked at the lock screen | Sent away about 2 s after the command, kept out, let in after unblocking |
| Update that fails | The same host program again, running |
| Removal | Only `kept\blocked.txt`, and in `C:\Windows\Temp` setup's own copy (2.3 MB each time), which Windows deletes at the next restart |

**After the review: updates that fail or are interrupted, the same day.** A setup patched to end by itself right before a given step (`win/standin/stopping.ps1`)
stood for a crash. Each time files, firewall rule, tasks, service and running programs were compared with those from before:

| Tried | Result |
|---|---|
| 0.2.0 to 0.3.0, stopped before each of the 38 steps of installing | 0.2.0 whole and running again, 1 to 16 s after the undo task began. Before the note nothing had changed |
| The same, stopped before each step of the end, after the new version had worked | 0.3.0 whole. The icon came within a minute at the latest |
| 0.3.0 over itself, stopped at eight of the steps | The one from before, running |
| Stopped halfway, nobody helps | The task went back by itself after 31 s |
| Stopped halfway, then the machine's power cut | 0.2.0's files, task and rule were back 53 s after Windows started, with nobody signed in |
| Stopped halfway, then another setup | It first went back, then installed. One with a host that can't work left 0.2.0 running |
| Encoder's library gone, with sharing on and off; Tailscale gone during the update | Setup fails with the reason, 0.2.0 runs |
| Update with nobody signed in, at the lock screen, and one that fails, a viewer watching | The viewer comes back by itself, picture after 2.7 to 2.8 s |
| Memory refused to the service, by a patched host | Windows starts it again after about a second |
| Sign in, lock, unlock, administrator's question answered with Yes, by the viewer; Screen, Net and Service killed at each | As above: 0.2 to 0.3 s, and 2.0 to 2.2 s |
| The made-up password, removal | In none of 56 files searched; nothing left |

**The real encoder as SYSTEM** (AI PC, ordinary desktop, 3840x2160 at 60, 40 Mbit/s, nothing installed, no input, no socket): `win/host/speed.ps1`, taking turns with
0.2.0's `hostproof`. It works. Medians of each run in ms, on a computer that was busy with other work (26 to 100% of the processor):

| | 0.2.0, shown to encoded | New, shown to encoded | New, shown to in Net's hands |
|---|---|---|---|
| Desktop, HEVC 4:4:4, 20 s | 13.8, 17.8, 13.7 | 15.2, 15.0, 13.4 | 15.9, 17.7, 14.4 |
| Test pictures, HEVC 4:4:4, 15 s | 14.0, 14.0, 15.5 | 15.1, 13.9, 14.3 | 16.1, 14.6, 15.2 |
| Test pictures, H.264 4:2:0, 12 s | 11.4, 12.0 | 12.4, 10.5 | 13.5, 11.6 |

Encoding is as fast as before. The way from Screen to Net costs 0.6 to 1.1 ms more, 1.7 ms in one run at 100%; its worst single frame was 17 ms. 0.2.0 needed 0.1 ms for that step.
Every new test picture arrived. Raising the priority of the two threads on that way made no difference and was left out.

**Not proven, because neither can show it:**
- **NVENC on the lock screen, the sign-in screen and the administrator's question.** As SYSTEM on the ordinary desktop it works.
- **Tailscale before sign-in.** The machine has no network. The AI PC's Tailscale is set to run unattended (read, not changed); that it answers SYSTEM
  before anybody signs in follows from its design and was not seen. The stand-in can't show whether setup reads the real setting rightly either.
- The Mac's viewer against this host, and a real network.
- A real display or TV that is off or unplugged at the lock screen, more than one card, HDR, a high refresh rate, another keyboard layout at the sign-in screen.
- Windows 10, PIN and face sign-in, BitLocker's question before Windows starts (that one is out of reach for any program).
- A person without administrator's rights who installs with another's password: only the parts of it.
- An attack on the pipes. Their rules were read back from Windows, and no program tried to break them.
- Running for days.

## 8. The test machine

`BloodMoon-Test` on the AI PC, made by `win/host/bench.ps1` there, as an administrator, and deleted after 0.3.0. 4 GB, 4 processors, a disk that may grow to 60 GB, no
network. Accounts `tester` (administrator) and `other`, with a random password that is in `made-up.txt` in the machine's folder and in `C:\proof` in it. Never print it.

    bench.ps1 start | stop | restart
    bench.ps1 shot FILE.png          # what its screen shows, from outside
    bench.ps1 type VK                # a key from outside, as a decimal number
    bench.ps1 put FILE TO            # and get FILE TO
    bench.ps1 do 'POWERSHELL'        # as tester, elevated, in session 0
    bench.ps1 tasks                  # makes the tasks below again
    bench.ps1 remove                 # the machine and its folder. The last step does this

- In its session, as somebody: (`bench.ps1 tasks` made them) `Start-ScheduledTask lock-other`, `ask-other` (administrator's question), `off-other` (sign out), and the same with `-tester`. `tsdiscon N` switches people.
- The sign-in screen lists whoever was there last first, so the two names change places.
- The display goes off after 60 s there, also while unlocked: an earlier trial set that.
- The evaluation says that it has expired, because it has no network to activate. Such a Windows may turn itself off about every hour: `start` it again.
- One builder at a time. Never do any of this on the AI PC itself.

**Stand-ins.** The shipped programs contain none of them and have no switch for them. `win/standin/build.cmd` builds them, a setup whose host can't work, and the real setup into `out\vm`.
- `win/standenc` is a DLL with the name and functions of NVIDIA's, in the machine's System32. It makes H.264 of uncompressed blocks, over 1 MB for a full picture.
- `standin tailscale [FILE]` answers on Tailscale's pipe. FILE holds `Running`, `Stopped` or `NeedsLogin`. It runs as SYSTEM from a task at start. `netsh interface ipv4 add address "Loopback Pseudo-Interface 1" 100.64.0.1 255.255.255.255`,
  and the same with `100.64.0.2`, give the host and the viewer their addresses.
- `standin view FOLDER` is the viewer, and does what is written into `FOLDER\do.txt`. Give its task priority 1: Windows starts tasks with a low one, and then the viewer
  itself falls silent while somebody signs in.

They leave the first two points of "not proven" open.

## 9. Microsoft's pages this rests on

`IDXGIOutput1::DuplicateOutput`, `AcquireNextFrame`, `SetThreadDesktop`, `OpenInputDesktop`, "Desktops", `SendInput`, `SendSAS`, `WTSGetActiveConsoleSessionId`, `WTSINFOEX_LEVEL1_W`,
`HandlerEx`, `StartServiceCtrlDispatcherW`, `SERVICE_FAILURE_ACTIONS`, "LocalService Account", `LogonUserW`, `CreateProcessAsUserW`, `AssignProcessToJobObject`, `CreateNamedPipeW`, "Named Pipe
Security and Access Rights", `DuplicateHandle`, "Kernel object namespaces", "Mandatory Integrity Control", `SetThreadExecutionState`, `WerSetFlags`, `SetErrorMode`, "Interactive logon: Do not require
CTRL+ALT+DEL", all on learn.microsoft.com, read December 31, 2026.
