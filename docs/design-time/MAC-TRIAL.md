# One sitting at the Mac

For the owner of the Mac. It answers questions 0.2, 0.3, 0.5 and 0.6 of [MACHOST.md](../MACHOST.md), and is thrown away afterwards. **It ends by itself after 10 minutes at the latest.**

**What it does to your Mac.** A small program without a window looks at your screen in a size of 160 by 100 points, in which nothing can be read. It writes down how many pictures came and whether they were blank, and keeps none. It presses left Shift and right Control, which do nothing
alone, and types the letter x up to three times on the lock screen. Nothing goes over the network. The report says numbers and yes or no, no names.

## Before

1. Save your work. Have this sheet open on your phone or on paper: for a while the Mac is locked.
2. Close programs in which a held Shift could do harm, such as games. Be at the Mac with your hands free.
3. You need your Mac's password or Touch ID.

## The sitting

1. In the Terminal, in the folder of this branch:

       docs/design-time/mac_trial.sh start

   If macOS asks whether **codesign** may use a key in your Keychain: give your password, press **Allow**. Then press Return.
2. **A note that Bloodmoon Trial can run in the background.** Nothing to do. If the Terminal asks for it, switch it on under General, Login Items.
3. **A question about recording the screen, and the settings open.** Switch **Bloodmoon Trial** on. If macOS offers "Quit & Reopen", take it. Look how many lines have this name: you are asked at the end.
4. **The settings for pressing keys open.** Switch **Bloodmoon Trial** on there too, and look at the number of lines. The page is called Accessibility, or Device Control and Data Access. On macOS 27.3 and later it is System & App Protection Override: choose "Bypass System Protections", not "Choose Apps". If it isn't in the list: press +, and take the app that the Finder shows.
   From then on macOS may show a sign that the screen is being recorded.
5. **Hands off for about half a minute.** If macOS asks whether Bloodmoon Trial may go on recording, allow it. The screen goes dark once and comes back by itself. If it stays dark for more than 20 seconds, press the left Shift key.
6. The Terminal says **NOW LOCK THE MAC**. Press **Control+Command+Q**, and take your hands off.
   - Look at the password field: do dots appear by themselves, after about 8 seconds?
   - Then the screen goes dark once more, and comes back.
   - After that, or 40 seconds after locking: empty the password field with Delete, and unlock. If the password isn't taken, press and let go of Control once and try again. Touch ID works too.
7. **The same settings open again.** Switch Bloodmoon Trial **off**. Wait for the Terminal to say so, then switch it **on** again. Shift is held down meanwhile: use the mouse and no shortcuts. If your password isn't taken, press the left Shift key once and try again.
8. Wait about 10 seconds. The Terminal asks **six short questions**. Answer `?` when you don't know.
9. **IT IS OVER** stands in the Terminal, with the answers above it. They are also in `out/mac-trial-log.txt`.
10. `docs/design-time/mac_trial.sh remove` takes everything away again: the program, its permissions, its files. Only the log stays.

**To end it early:** Control+C in the Terminal, or `docs/design-time/mac_trial.sh stop`. Closing the Terminal is no harm either: it ends after its 10 minutes, and `remove` cleans up.
**If Shift or Control seems to be stuck:** press and let go of it once. That is most likely when the permission to press keys stays switched off after step 7.

## What this Mac alone can't answer

| Open | Needs | How to get most of it without |
|---|---|---|
| 0.2, users are switched while a key is down | A second account | `mac_trial.sh start switch`, after a first sitting and `remove`. In step 6 choose **Login Window** in the menu of fast user switching (the settings for the menu bar or Control Center show it). That puts your session in the background without a second account. It types no x, and doesn't make the screen dark. Not answered by it: what happens while somebody else is signed in |
| 0.2, 0.6 on macOS 15 and 26 | A Mac with each of them | A virtual Mac on this one: macOS lets a Mac with Apple silicon run macOS 15 and 26 as guests. The lock, the signs, keys and permissions are the guest's own there. A display that sleeps isn't a real one, so 0.6 stays open. The signature has to be made here, and the app copied with it |
| 0.3 on macOS 27.3 with a fresh permission | 27.3 | The same sitting in a guest with 27.3, or once more after the update, after `remove`. What is found on 27.2 doesn't say how 27.3 asks |
| 0.3, an item in the data protection Keychain | A provisioning profile for our signature | Nothing. Without one the system refuses (-34018), and the log says so. The item in the login Keychain is answered |
| 0.2, what is typed in a foreign account's lock screen | A test account | Not needed for the decision: the lock screen is the same program |

## For whoever builds

`mac_trial.sh selftest` goes through every step with a made-up screen, lock and keyboard, and a job in the real launchd. It shows and presses nothing and asks for nothing. It takes about three minutes.
It also starts the trial's program in the background once.

What only the sitting tries: the permissions, `SMAppService`, the signature, real pictures, real keys, `pmset displaysleepnow`, waking the display, the notifications of the lock, both Keychains, and `remove` with something to remove.
