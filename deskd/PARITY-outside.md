# Outside: what speaks to other programs

What each file of `backend/src` on this side does, and what the libraries that it uses do for it, where
it lives here, and the test that holds it. `(old)` marks a test that runs with a part of the old
backend. It goes into PARITY.md under "Outside" when both sides stand.

## Differences that are meant

- The sessions of Claude Code are held by a desk-shells too, one of their own (`desk-shells sessions`,
  `sessions.sock`), and go on while deskd is away.
- A second desk-shells on a socket where one answers gives up. The old one removed the socket first,
  and the shells of the first were lost.
- The name of the program in front of a shell is looked up when the process in front changed or
  something went through the terminal, still once in a second at most. On a Mac that takes a program,
  `pgrep`, where node-pty asked the system itself.
- What is typed into a shell that takes none waits for up to 1024 pieces, and then its sender waits.
- `desk-shells stopping` is logged without the name of the signal.
- When desk-shells itself is stopped, a shell that ignores the hang-up is killed after 5 seconds. The
  old one left it behind.

## Files

### shell

| File | Behaviour | Here | Test |
|---|---|---|---|
| `main.ts` | makes the home folder for its owner alone, listens on `shells.sock`, says so | `DeskShells` | tried by hand |
| | ends on SIGTERM and SIGINT, and hangs up its shells | `DeskShells`, `Holder.Shells.run` | tried by hand |
| | looks every minute whether another package is installed, and ends when it holds nothing | `DeskShells._untilNewer` | no test |
| | "desk-shells failed to start: …" and status 1 | `DeskShells._refuse` | tried by hand |
| `holder.ts` | the first call for a tab opens its shell, the next ones find it, and it stays when a call ends | `Holder.Shells` `shell`, `listen` | `Holder.TerminalsTests.aShellOutlivesTheDeskdThatOpenedIt`; the old deskd's own tests against this holder: tried by hand |
| | the first answer is what it has shown, who is in front, and how it ended | `News.Joined` | the same |
| | release ends the shell and the calls that listen to it | `release` | `aClosedTabEndsItsShellAndAnEndedOneKeepsItsStatus` |
| | a call that does not begin with `open` is let go | `Holder.Service._askShell` | no test |
| | messages of up to 64 MiB, a socket that only its account opens | `Holder.Service.serve` | |
| `shells.ts` | asks whether a holder answers, for a second; else starts one and asks every 50 ms for ten seconds | `Holder.Reach.found` | `aShellOutlivesTheDeskdThatOpenedIt` |
| | tabs opened together start one holder | `Holder.Reach.found` | `aClosedTabEndsItsShellAndAnEndedOneKeepsItsStatus` |
| | what is typed before the shell is there arrives, in order | `Holder.Terminals` `attach`, `write` | `aShellOutlivesTheDeskdThatOpenedIt` |
| | letting go ends the call by its input, and cuts it after a second | `_follow` | the same |
| | closing waits for the call and then ends the shell; a failure is logged | `close`, `_release` | `aClosedTabEndsItsShellAndAnEndedOneKeepsItsStatus` |
| | a shell that is lost is logged, and ended with -1; an end is told once | `_follow` | no test yet |
| | tabs that are gone lose their shells, and none is started for that | `held`, and INSIDE closes them | the same |
| | it works with a holder of the old backend | | `aShellOfTheOldHolderDoesToo`, `theOldHolderClosesToo` (old) |
| `tail.ts` | the last 2 MiB | `Border.Tail` | `Border.Tail.theLastPartIsKept` |
| `terminal.ts` | a login shell (`-l`), or `-l -c command` | `Holder.Shells._runs` | |
| | 120 by 32; TERM, COLORTERM, TERM_PROGRAM, and node-pty's PWD | the same | no test |
| | who is in front, once a second, by its name alone, and the shell's own when nobody is | `_watch` | `Lib.Program` in Kelp |
| | whole characters, and `�` for what is no text (node-pty's encoding) | `Holder.Text` | `Holder.TextTests` |
| | the end is told when the output has ended or 200 ms after the program | `_attend` | |
| | a signal's end reads as status 0, a shell that cannot start as 1 | `_runs` | no test |
| | a size without columns or rows is passed over | `resize` | no test |
| | closing sends SIGHUP and no more | `_attend` | `aClosedTabEndsItsShellAndAnEndedOneKeepsItsStatus` |
