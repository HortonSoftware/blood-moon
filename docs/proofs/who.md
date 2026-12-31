# Proof E: who is calling

**Passed on the AI PC, 2026-12-30, with one stand-in: Tailscale was never stopped.** A worker with few rights sent an
address to the supervisor, which asked the real Tailscale service and answered. All of it is Blood, without C.

| Caller | Verdict |
|---|---|
| The MacBook, by its IPv4 and its IPv6 address | Allowed |
| Two other devices of the same person | Allowed |
| The host itself, by both Tailscale addresses and by loopback | Refused, `ThisComputer` |
| The work Mac, the one device here that belongs to another user | Refused, `OtherUser` |
| An unused Tailscale address, a home-network one, an internet one | Refused, `Unknown` |
| Everybody, with the client pointed at a pipe that isn't there | Refused, `Unknown` (loopback: `ThisComputer`) |

These verdicts were the same asked directly, through the supervisor, and through a supervisor without administrator
rights. The expected owner of each device came from the MacBook's own view of Tailscale.

## Run it

    scripts/check.sh                                                          # on the Mac; pipe tests are skipped
    scripts/to-windows.sh 'call scripts\env.cmd && blood test bloodmoon.who'     # on the AI PC, with the pipe tests
    apps/prove-who/run.sh                                                     # the table above and the numbers below

`run.sh` takes real addresses from `tailscale status` on the Mac and prints labels and verdicts only. It sends nothing to
Tailscale except the two read-only questions `status` and `whois`. It opens no window and removes its temporary files;
`prove-who.exe` stays on the AI PC.

## Numbers

200 verdicts one after another about the MacBook, in microseconds. One verdict is two questions to Tailscale.

| | Median | 95% | Longest |
|---|---|---|---|
| Asked directly | 976 | 1454 | 2263 |
| Through the supervisor, first worker | 995 | 1698 | 6803 |
| Through the supervisor, second worker | 1014 | 1499 | 1812 |
| Through a supervisor without administrator rights | 1003 | 1421 | 2055 |
| No pipe there | 13 | 30 | 270 |

These are single runs, on a computer where other work was running. The table holds one run; the others gave medians from
908 to 1133.

A pretend service that says nothing, or sends one byte every 100 ms, is given up after 1 s (tested to within 300 ms). So a
verdict takes at most about 2 s.

## The rule

`TailscaleDoor` in `pkg/who/who.blood`. It asks each time and remembers nothing.

1. Loopback, or one of this computer's own addresses or its own ID: refused.
2. The answer must be complete JSON in a 200 reply, and be about this very address. A device named only because it routes
   for that address doesn't count.
3. A tag, or a mark that somebody shared the device with us: refused.
4. Another user than this computer's: refused.
5. A stable ID on the blocked list: refused. The list is a file that is read for every question. If it can't be read, or a line
   isn't an ID, everybody is refused as `Unknown`.
6. Otherwise allowed, with the stable ID.

If this computer itself has a tag, everybody is refused. So is everybody when Tailscale is stopped, signed out, too slow, or
says something unexpected. A reply cut short at any byte is refused (tested at every byte).

**Can another program pretend to be Tailscale while it is stopped?** Its pipe lies under a prefix where Windows lets only
administrators make pipes. Tried: refused without administrator rights, while an ordinary pipe name worked. A program that
has administrator rights can do it.

## The supervisor

`supervise` in `pkg/who/supervise.blood` starts one worker with pipes as its standard input and output, answers 17-byte
questions with 66-byte answers, and starts the worker again when it ends. A question of 17 zero bytes asks where to listen: the
answer is this computer's own Tailscale IPv4 address, or that there is none.

- The wait before a new start is 250 ms, then doubles up to 10 s, and is 250 ms again after a run of 30 s. It never gives up.
- A worker that sends anything other than a question is stopped and started again.
- Tried on the AI PC: a worker that ended with an error came back, and so did one that was killed. When the supervisor was
  killed, its worker was gone within a second.
- A worker that asks nothing for a given time is stopped and started again. A worker that is told to stop first sees the end of
  its input, and has 5 seconds.
- The worker must not print to standard output, because that is the pipe. `SupervisorDoor` is its side.

## Limits

- **Tailscale was not stopped.** The missing pipe and the pretend services stand in for it. The states "Stopped" and
  "NeedsLogin" were tested with made-up replies only.
- **No shared or tagged device was there to ask about.** The work Mac shows up as another user's device, without the share
  mark. The rules for shared and tagged devices are tested with made-up replies, written to Tailscale's field names
  `Sharer` and `Tags`. Before relying on them, ask once about a real one of each.
- **The worker's few rights are the proof's, not the product's.** It removed its own privileges and lowered itself to
  Windows' low integrity level; Tailscale then refused it directly (`Denied`). But it did so after it had started, and its
  administrators group stayed switched on when the supervisor had it. Milestone 1b needs a worker that starts with few
  rights. `std.sys.spawn_io` can't do that, so it takes our own call to `CreateProcessAsUserW`.
- **"Without administrator rights" was `runas /trustlevel`,** which switches the administrators group off for the same
  account. A normal start from the desktop was not tried, and neither was a LocalSystem service.
- A worker that hangs is noticed only because it stops asking. A worker whose main loop runs and whose capture hangs is not.
- Windows only. On a Mac, Tailscale's app is asked in another way, which a Mac host would need.
- `whois` proves the device and its owner's account. It doesn't prove which program on the device is calling.
