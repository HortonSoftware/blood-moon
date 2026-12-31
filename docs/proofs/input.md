# Input into Windows, and the real keyboard and mouse in the Mac window

December 30, 2026, branch `r2/input`. **No key, button or movement was given to Windows, and no window was opened on either computer.**
Everything below went to a stand-in, or was looked up without pressing anything.

## How it works

    InputEvent, Motion ─► WinHands (what to tell Windows) ─► Injector ─┬─ RealInjector: SendInput, only with an explicit switch
                                                                      └─ NotedInjector: writes it down

| Input | What Windows is told |
|---|---|
| A key | Its place: scan code, with the extended flag for arrows, right Ctrl and so on |
| Number-pad digit or point | Its meaning: `VK_NUMPAD0` to `VK_NUMPAD9`, `VK_DECIMAL`, no scan code. Num Lock isn't read or changed |
| The same with Shift down | Shift up, the digit, Shift down. With Ctrl, Alt or Windows too it is a shortcut and goes as it is |
| Command with A C F S V X Z | Ctrl. `bloodmoon.keys` decides that on the Mac |
| Caps Lock | One press, only when Windows has it the other way |
| Button | A move to the click's own place, then the button. Exchanged back if Windows exchanges left and right |
| Movement | The middle of the pixel, as a part of all screens together |
| Scrolling | The difference of the totals, 120 a notch. At most 100 notches in one step |
| Text | UTF-16 units, for the phone later |

- **Place:** the thread asks for real pixels, so the desktop's scale doesn't matter. The screen is the one that is captured (first
  output of the first card), looked up again when the desktop's size or place changes and when a session begins or ends.
- **Letting go:** at a lost connection, takeover, view only, leaving and the end of the program, in reverse order. What Windows
  refuses, for example behind the lock screen, is kept and tried again in every round.
- **Off by default:** `share` needs `--inject`, `run.ps1` needs `-Inject`, and only `try.sh control` passes it. It is refused for test
  pictures. With real input the report has counts only. Without it, names of keys are written only with `--name-keys`, which `try.sh`
  gives for the test keys that `view` makes up.

## What was run

| Check | Where | Result |
|---|---|---|
| 40-byte `INPUT` records equal to ones made by Microsoft's compiler, word for word | both | passed |
| Keys, number pad, Shift, Command shortcuts, buttons, Caps Lock, text, scrolling | both | passed |
| Every pixel hit on one screen and beside, left of and above others | both | passed, by the usual rule `place * size / 65536` |
| Real sessions: silence, takeover, view only, leaving, end of the program | both | passed, nothing left down |
| Releases that Windows refuses come later, first and in order | both | passed |
| `ToUnicodeEx`: our number-pad keys type 0 to 9, with Num Lock off and on | AI PC | passed |
| `MapVirtualKeyW`: 18 scan codes are the keys we mean, sides of modifiers included | AI PC | passed |
| `run.ps1` without `-Type`, in the signed-in session: size and place of the screen | AI PC | 3840 x 2160 at 0, 0, as captured |
| `share.exe` and `typeproof.exe` build and link with `SendInput` | AI PC | passed |
| `try.sh offscreen desktop 12`: test keys over the real network to `WinHands`, ending at the stand-in | Mac to AI PC | 11 events and 79 moves arrived. Windows would be told `+vk103 -vk103 +scan42 +scan30 -scan30 -scan42 +left -left +scan77e -scan77e +scan48`, and `-scan48` at the end |

At the last one the Mac's load was 197 before and 159 after.

**Found on the way:** with Shift down Windows types nothing for `VK_NUMPAD0` to `VK_NUMPAD9`. Hence the short lift of Shift.

## The Mac window

`mac/view/try.sh control desktop 300` opens the window and sends what the keyboard, mouse and trackpad do in it. It is
**compile-checked, not run**. New with it: when the connection comes or goes, the session's thread tells the window's. Then Caps Lock is
sent again, and a modifier that a finger is still on is pressed again with the next key. That part is tested with made-up events.

## The number pad in Notepad: ready, NOT RUN

For a time that the person at the AI PC agrees to. It opens Notepad, switches Num Lock off, types, saves, puts Num Lock back and
closes the window. The keyboard must be left alone for about ten seconds.

```sh
scripts/to-windows.sh 'call scripts\env.cmd && blood build bloodmoon.win.typeproof.main -o out\typeproof.exe'
scripts/to-windows.sh 'powershell -NoProfile -ExecutionPolicy Bypass -File win\typeproof\run.ps1 -Type'
```

Good is `PASSED: Notepad saved 0123456789` and `off while typing: true`. It compares the saved file, so Ctrl+S is proven too. It
refuses to start while a Notepad is open, and stops before any key when Notepad with its own file isn't in front. If Windows
doesn't bring Notepad to the front, click on it within a minute.

## Untested, and limits

- `SendInput` itself, with everything that depends on it: Notepad, real clicks, the wheel, Caps Lock's state after a press, and what
  Windows returns behind the lock screen.
- The desktop's scale: the AI PC showed the same 3840 to a program that knows nothing of scaling, so this run says nothing about
  a scaled desktop.
- The rule by which Windows turns a place into a pixel is the usual one. It wasn't measured. More than one screen was only calculated.
- The real keyboard, mouse and trackpad of the Mac.
- **A program that is killed or crashes can't let go.** A key that was down then stays down until somebody presses it. The supervisor
  should start something that lets go when a worker dies.
- Windows that run as administrator don't take our input, because the host has ordinary rights.
- Command alone opens the Start menu, Command-L does nothing. Only absolute places: games that catch the mouse need relative ones.

## Numbers

`win/input/numbers.blood` and the additions in `win/capture/numbers.blood` come from `docs/design-time/win_numbers.cmd`, run on the AI PC.
The encoder's file came out unchanged.
