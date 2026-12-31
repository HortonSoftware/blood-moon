# The release files of 0.1.0, tried as a person gets them

December 31, 2026. `scripts/release.sh` built both from commit `07737eb`. Later commits change texts only.

| File | Bytes | SHA-256 |
|---|---|---|
| `Blood-Moon-Mac.dmg` | 1,462,959 | `b5ad1dfa17fe0093bcca8bf3da464e0ee2dbd542bffc01d55afe11879af99082` |
| `Blood-Moon-Windows-Setup.exe` | 2,256,896 | `e9aa3d4ce2925880699a620f6dac40bf704aac5e6c6fb0af013a58c4244262fd` |

Building again gives other sums, because signatures carry the time.

The real installation, the sessions and the numbers below come from the files built before these, from `94a3201`. Since then one thing in the
programs changed: administrators may tell the host to stop, whoever started it. These files went through the checks of `scripts/release.sh`:
Gatekeeper, a start of the app from the disk, and setup's trial in a folder of its own.

Afterwards the files above were tried together too. Setup updated the running older host on the AI PC with `install --quiet` and ended with 0.
Then the app from the disk looked at it for 32 s, going through High, Medium, Low and High: each came as chosen, with 0 decode errors, 6 of
16,046 packets lost, and 21 ms in the middle from shown there to decoded here (45 ms for 95 of 100). No key or pointer was sent.

**The Mac's disk:** Gatekeeper says "Notarized Developer ID" for the disk and for the app on it, both tickets are stapled, the app has the hardened
runtime. Below, the app always ran from the mounted disk, with `check`: its window is never shown, and it sends no key and no pointer.

## Installed for real

`Blood-Moon-Windows-Setup.exe install --quiet` on the AI PC, over ssh as the person who is signed in there.

| | |
|---|---|
| Files | Host, setup, licence, notices, log, in `Program Files\Blood Moon`. Only administrators may write there. The setup in it is the file that was run |
| Task | At this person's sign-in and every minute, ordinary rights, no time limit |
| Firewall | One rule: in, this program, UDP 24870, 100.64.0.0/10 on both sides, no edge traversal. No other rule names our programs |
| Installed apps | Name, version, maker, icon, both ways to remove it |
| After installing | Supervisor, worker, icon, and the port open at the Tailscale address only |
| Task switched on again, nothing started by hand | Windows brought the host up after 25 s |
| Removed while it ran | Ended with 0. Compared with a list of all rules, tasks, apps, services, start entries and program folders from before, only what is meant to stay was left: `%LOCALAPPDATA%\bloodmoon` with the log, and setup's own file in `Windows\Temp`, which Windows deletes at its next start |
| Installed again, and once more over the running one | Ended with 0, new processes within a second, still one rule |

Sunshine on the same PC kept its processes and settings files.

## The settings, in one session with the installed host and the real desktop

72 s, a new choice every 9 s, made with the same steps as a person's clicks. Every answer came within 0.5 s.

| Chosen | Came: picture, codec | Frames a second |
|---|---|---|
| High | 3840x2160, HEVC 4:4:4 | 59.5 |
| Medium | 3840x2160, HEVC 4:2:0 | 59.4 |
| Low | 1920x1080, HEVC 4:2:0 | 59.8 |
| 15 Mbit/s | 3840x2160, HEVC 4:2:0 | 57.3 |
| and 30 fps | the same | 27.0 |
| and 1440p | 2560x1440 | 27.3 |
| 720p, 60 fps, H.264 | 1280x720, H.264 | 34.8 |
| 60 Mbit/s, full size, HEVC 4:4:4 | 3840x2160 | 43.2 |

3,075 frames, 0 decode errors, 0 of 18,490 packets lost. The desktop changes as often as it likes, so fewer than 60 is no fault. It needed 4 Mbit/s at most,
which says nothing about the bitrate's limit. That was measured with `share` and a picture that is hard to encode (`shuffle@60`, 4K, 10 s each):

| Limit | 8 | 20 | 40 | 80 Mbit/s |
|---|---|---|---|---|
| Came | 7.7 | 18.8 | 38.8 | 78.4 |

60 a second each, 11 of 157,512 packets lost and sent again, 0 decode errors. The presets with scrolling text, 10 s each: Low 6.6, Medium 12.2, High 19.0 Mbit/s, 60 a second.

## 150 seconds

The scrolling test picture from `share`, the app's own choice (High), Mac at load 5 to 14: 8,958 frames, 59.99 a second, 0 decode errors, 0 of 286,709 packets
lost. From shown there to decoded here 29 ms in the middle, 47 ms for 95 of 100, worst 161 ms. The longest gap between two pictures was 90 ms.

## The worker ends

The installed worker was ended while the app watched. The supervisor started another one, and the app went on in the same session. Between two pictures lay 4.6 s;
3.6 s of that passed before Windows told the supervisor that the worker was gone.

## Not tried with these files

- A real installation, also over the older host or with another account's password.
- Any key or pointer. The installed host has never pressed one.
- The setup by double-click: its question, SmartScreen's warning, Windows' question for an administrator, and the last dialog.
- A real sign-out and sign-in, and a restart of the PC.
- The app dragged to Applications and opened with a window. Its double click on the top and its settings with a real mouse.
- Another Mac, another PC, another NVIDIA card, macOS older than 27, a PC without developer tools.
