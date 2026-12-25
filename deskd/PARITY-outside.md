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

- Claude Code is not told any more that the Agent SDK asks (`CLAUDE_CODE_ENTRYPOINT`,
  `CLAUDE_AGENT_SDK_VERSION`). It writes `sdk-cli` into its files instead of `sdk-ts`.
- `session ended: …` is logged for a session that ended by itself with status 0 too.
- The records of what data a conversation touched go into its copy as they stand, where the SDK puts
  them together first. Claude Code puts them together when it reads them.
- An agent that has not ended 5 seconds after its SIGTERM is killed with all that it started. The old
  backend sent the SIGTERM and looked no further.
- A line of an agent that is no JSON is answered as the ACP library does, and told to the tab's side
  too (`AgentGarbled`), which writes it into the log. The library answered and said nothing.
- An update of a kind that is known, but without what belongs to it, is told as `OtherUpdate`. The
  library refused it with a word in deskd's own errors.

### Not carried over, and why

- Of `getSessionMessages`: rows of tools that a host ran (`host-row`, `ranByToolUseId`,
  `hostHiddenToolUseIds`) and of voice calls. desk has neither.
- Of `listSessions`: folders whose path is longer than 200 characters are found by the name that the
  SDK gives them, and not by a search for others that begin alike.
- Of the ACP library: its limit of 32 MiB for a line. A longer one is read.

## Files

### shell

| File | Behaviour | Here | Test |
|---|---|---|---|
| `main.ts` | makes the home folder for its owner alone, listens on `shells.sock`, says so | `DeskShells` | tried by hand |
| | ends on SIGTERM and SIGINT, and hangs up its shells | `DeskShells`, `Holder.Shells.run` | tried by hand |
| | looks every minute whether another package is installed, and ends when it holds nothing | `Holder.Newer` | `Holder.NewerTests.itStaysWhileItHoldsSomethingOrIsTheNewest` |
| | "desk-shells failed to start: …" and status 1 | `DeskShells._refuse` | tried by hand |
| `holder.ts` | the first call for a tab opens its shell, the next ones find it, and it stays when a call ends | `Holder.Shells` `shell`, `listen` | `Holder.TerminalsTests.aShellOutlivesTheDeskdThatOpenedIt`; the old deskd's own tests against this holder: tried by hand |
| | the first answer is what it has shown, who is in front, and how it ended | `News.Joined` | the same |
| | release ends the shell and the calls that listen to it | `release` | `aClosedTabEndsItsShellAndAnEndedOneKeepsItsStatus` |
| | a call that does not begin with `open` is let go | `Holder.Service._askShell` | `Holder.EndsTests.aCallThatDoesNotBeginWithItsShellIsLetGo` |
| | messages of up to 64 MiB, a socket that only its account opens | `Holder.Service.serve` | |
| `shells.ts` | asks whether a holder answers, for a second; else starts one and asks every 50 ms for ten seconds | `Holder.Reach.found` | `aShellOutlivesTheDeskdThatOpenedIt` |
| | tabs opened together start one holder | `Holder.Reach.found` | `aClosedTabEndsItsShellAndAnEndedOneKeepsItsStatus` |
| | what is typed before the shell is there arrives, in order | `Holder.Terminals` `attach`, `write` | `aShellOutlivesTheDeskdThatOpenedIt` |
| | letting go ends the call by its input, and cuts it after a second | `_follow` | the same |
| | closing waits for the call and then ends the shell; a failure is logged | `close`, `_release` | `aClosedTabEndsItsShellAndAnEndedOneKeepsItsStatus` |
| | a shell that is lost is logged, and ended with -1; an end is told once | `_follow` | `Holder.TerminalsTests.aShellThatIsLostHasEndedAndTheLogSaysSo` |
| | tabs that are gone lose their shells, and none is started for that | `held`, and INSIDE closes them | the same |
| | it works with a holder of the old backend | | `aShellOfTheOldHolderDoesToo`, `theOldHolderClosesToo` (old) |
| `tail.ts` | the last 2 MiB | `Border.Tail` | `Border.Tail.theLastPartIsKept` |
| `terminal.ts` | a login shell (`-l`), or `-l -c command` | `Holder.Shells._runs` | |
| | 120 by 32; TERM, COLORTERM, TERM_PROGRAM, and node-pty's PWD | the same | `Holder.EndsTests.aShellHasItsTerminalAndItsVariables` |
| | who is in front, once a second, by its name alone, and the shell's own when nobody is | `_watch` | `Lib.Program` in Kelp |
| | whole characters, and `�` for what is no text (node-pty's encoding) | `Holder.Text` | `Holder.TextTests` |
| | the end is told when the output has ended or 200 ms after the program | `_attend` | |
| | a signal's end reads as status 0, a shell that cannot start as 1 | `_runs` | `Holder.EndsTests.aShellThatASignalEndedHasStatusZeroAndOneThatCannotStartOne` |
| | a size without columns or rows is passed over | `resize` | `Holder.EndsTests.aSizeWithoutColumnsOrRowsIsPassedOver` |
| | closing sends SIGHUP and no more | `_attend` | `aClosedTabEndsItsShellAndAnEndedOneKeepsItsStatus` |

### claude, status

| File | Behaviour | Here | Test |
|---|---|---|---|
| `sdk.ts` | the calls of the SDK that desk makes | `Border.Claude`, `Border.Conversations` | |
| `options.ts` | the options of a session, as arguments, variables and the first request | `Claude.Launch` | `Claude.LaunchTests`: what the SDK itself gave a stand-in for `claude` |
| | the effort is told by a hook at the end of a turn | `Claude.Lines` `TellsEffort` | `Claude.SessionsTests.theHookIsAnsweredAndTellsTheEffort` |
| `channel.ts` | what is said to a session waits in a queue | `Holder.Talk` | |
| `messages.ts` | the owner's message with its uuid, priority and pictures | `Claude.Lines.message` | `Claude.LinesTests.aMessageHasItsPicturesFirst` |
| `blocks.ts` | the blocks of a message, and the text of a result | `Claude.Messages` | `Claude.LinesTests.aReplyHasItsBlocksInTheirPlaces`, `whatAToolGaveBackIsText` |
| `requests.ts` | a question is asked, answered once, and withdrawn | `Claude.Sessions` | `aQuestionIsAnsweredOnce`, `aWithdrawnQuestionTakesNoAnswer`; who is asked and in which words is INSIDE's |
| `session.ts` | what is read of each message | `Claude.Lines` | `Claude.LinesTests` |
| | interrupt, model, mode, effort, context, servers, tasks, limits | `Claude.Sessions.run` | `everyRequestHasTheFormOfTheSdk` |
| `probe.ts` | a session that leaves no conversation | `Border.Claude.Probe` | `Claude.LaunchTests.aProbeLeavesNoConversation` |

### What the Agent SDK does itself

| What | Here | Test |
|---|---|---|
| waits for the first answer, 660 s at most, and refuses a session that does not confirm its settings | `Claude.Sessions._open` | `aSessionWithoutItsSettingsIsEnded`, `aSessionThatNeverAnswersIsEndedAfterElevenMinutes` |
| closes the input, asks after 2 s, kills after 5 more | `Holder.Programs._end` | `Holder.EndsTests`: the two of a released program |
| passes over a line that is no JSON | `Claude.Lines.read` | `aLineThatCannotBeReadIsPassedOver` |
| answers requests that desk has no part in | `Claude.Lines` `AsksInVain` | `whatDeskHasNoPartInIsAnsweredAsTheSdkDoes` |
| frees who waits when the process ends | `Claude.Sessions._take` | `theEndIsHeardAndFreesWhoWaits` |
| `getSessionMessages`: branches, tools at once, compaction, messages sent into a turn | `Claude.Thread`, `Queued`, `Spoken` | `Claude.ParityTests.theMessagesOfAConversationAreThoseOfTheSdk` (old): 1500 random conversations |
| `forkSession` | `Claude.Fork`, `Provenance` | `aCopyIsThatOfTheSdk` (old): the same 1500 |
| `listSessions`, `getSessionInfo` | `Claude.Listing`, `Files` | `theListIsThatOfTheSdk`, `aConversationIsCalledAsTheSdkCallsIt` (old) |
| the other worktrees of a repository | `Claude.Files` | `Claude.FilesTests.aConversationOfAnotherWorktreeIsFoundToo` |
| the name of a project's folder, and the one folder for all that the owner may name | `Files.projectName`, `sharedFolder` | `aProjectIsCalledByItsPath`, `allProjectsMayHaveOneFolder` |

### agent

| File | Behaviour | Here | Test |
|---|---|---|---|
| `connection.ts` | the agent runs in its folder with the variables it is given and no others | `Acp.Agents` `_runs` | `Acp.AgentsTests.anAgentHasTheVariablesItIsGivenAlone` |
| | what it says of its session, and what Kiro says beside the protocol | `Acp.Lines.read` | `aTurnIsHeardInItsOrder`, `whatAnAgentTellsBesideTheProtocolIsHeard` |
| | its questions, and their answers with what stands beside them | `_hear`, `_reply` | `aQuestionTakesTheAnswerWithWhatIsBesideIt` |
| | its errors, trimmed, 500 characters of each piece | `_attend` | `whatAnAgentComplainsOfIsCut` |
| | why it ended, told once: its status, its signal, or that it closed the connection | `_attend` | `anAgentThatEndsFreesWhoWaits` |
| | one that cannot start says why | `_start` | `anAgentThatCannotStartSaysWhy` |
| | one that is stopped gets a SIGTERM and is not heard any more | `_end`, `_attend` | `anAgentThatIsStoppedIsNotHeard`, `anAgentThatDoesNotEndIsKilledWithAllThatItStarted` |
| `session.ts`, `judge.ts` | the requests that they send, and 60 s for the first two | `Acp.Agents.run` | `aTurnIsCancelled`, `anEarlierSessionIsLoadedOrSaidToBeLost`, `aChoiceChangesWhatElseMayBeChosen`, `anAgentHasAMinuteToStartAndAMinuteToOpen` |
| | an agent that needs a sign-in (-32000) | `_hear` | `anAgentThatNeedsASignInSaysSo` |
| | a session that is not there counts as deleted (-32002) | `Acp.Agents.run` | `aSessionThatIsNotThereIsDeleted` |
| the ACP library | answers what is no JSON, a batch, no request, and a method that desk does not have | `Acp.Lines.read` | `Acp.LinesTests.whatCannotBeUnderstoodIsAnsweredAsJsonRpcSays` |
| | an answer is a result or an error | `Acp.Lines` `_answer` | `anAnswerIsAResultOrAnErrorAndNotBoth` |
| | a question that the agent takes back is answered as cancelled | `_hear` | `aQuestionThatTheAgentTakesBackIsNamedAsItAsked`, `Acp.AgentsTests.aQuestionThatIsTakenBackIsAnsweredAsCancelled` |

## Tests of `backend/test`

| File | Old test | Here |
|---|---|---|
| `shells.test.ts` | a shell outlives the deskd that opened it: ... | `Holder.TerminalsTests.aShellOutlivesTheDeskdThatOpenedIt`. The old test itself passed against the new desk-shells: by hand |
| `shells.test.ts` | closing a tab ends its shell, a tab gone meanwhile loses its own, and an ended command keeps its exit code | `Holder.TerminalsTests.aClosedTabEndsItsShellAndAnEndedOneKeepsItsStatus`. The old one: the same, by hand |
| `transcript.test.ts` | a user message's images come back as the keys of the bytes it carried, in order | INSIDE's; that the message carries them first: `Claude.LinesTests.aMessageHasItsPicturesFirst` |
| `session.test.ts` | every session is opened with the installed claude, ... | the program, its arguments and variables: `Claude.LaunchTests`, `Claude.SessionsTests.everyRequestHasTheFormOfTheSdk` |
| `session.test.ts` | the other five | INSIDE's; what they hear and ask: `Claude.SessionsTests`, `Claude.LinesTests` |
| `voice.test.ts` | live: ... the stamp on the owner's words | `Claude.LinesTests` |
| `agent.test.ts` | agent processes never see an Anthropic or Claude credential or endpoint | that the process gets what it is given and nothing else: `Acp.AgentsTests.anAgentHasTheVariablesItIsGivenAlone` |
| `agent.test.ts` | the other tests with `fake-agent.ts` | INSIDE's, against a stand-in for `Border.Agents`; what goes over the wire: `Acp.AgentsTests` with the old `fake-agent.ts` itself |
