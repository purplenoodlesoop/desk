# The backend in Kelp beside the one in TypeScript

What each file of `backend/src` does, where it lives here, and the test that holds it. A test is named
by its module and its name; `(old)` marks one that compares with what the old backend itself did in the
same case, printed by a script of `backend/parity` at build time. `no test` is a gap that is known.

"Border" is what `deskd/Border` asks of the code that speaks to other programs, which has a part of its
own below, "Outside".

## Differences that are meant

- Lengths (a text cut at 160 characters, at 256 KiB, a page's size) count characters here and UTF-16
  units there. They differ for emoji only.
- The ids of items that both make at random are other ones. Of what a session says they are made of the
  message that opened the turn and the place in what it said, so that hearing it twice adds nothing.
- The times of items have nanoseconds.
- A session of Claude's that was held while deskd was away goes on, where the old one cut its turn and
  told it to carry on. What it says again is not told to the owner twice.
- When a line of Claude Code's is lost or cannot be read in a turn, the tab says so, and the turn goes
  on. If its end was lost, the turn is over when the session says that it is idle or begins another. The
  Agent SDK has no such case.
- The owner's sessions of Claude rest after an hour when nothing may call them (SPEC.md, *Sessions at
  rest*); the old ones never do.
- A question waits no longer when the tool that it was about has its result.
- A message of `agents.json` that is wrong is named in other words in the log.
- A database that is older than migration 0007 is refused with a line that says what is missing.

## Files

### layout

| File | Behaviour | Here | Test |
|---|---|---|---|
| `tree.ts` | a tree of leaves and branches with an axis and a ratio | `Layout.Tree` `Tree`, `Split` | |
| | a tab comes beside a leaf on one of four edges, at half each | `insert` | `Layout.ParityTests.theScreenIsWhatItWas` (old) |
| | another tab in a leaf's place | `replace` | the same |
| | a leaf leaves, and its neighbour takes the whole place | `without` | the same |
| | only known leaves, each once, in its first place | `only` | `Layout.WorkspaceTests.whatDoesNotFitIsMended` |
| | a ratio stays between 0.05 and 0.95, and is 0.5 when it is no number | `resize` | `Layout.WorkspaceTests.aRatioKeepsBothSidesInSight` |
| | the neighbour that gets the focus | `neighbour` | `Layout.ParityTests` (old) |
| `remote.ts` | `@machine/project/tab` names another machine's tab, whose machine may have `/` in its name | `Layout.Tree.remoteProject`, `isRemote` | `Layout.WorkspaceTests.aTabOfAnotherMachineSitsBesideThoseOfThisOne` |
| | `remoteLeaf` writes such a name | not carried over: nobody calls it | |
| `workspace.ts` | every change of the workspace, and why one is refused, in its words | `Layout.Workspace` | `Layout.ParityTests.theScreenIsWhatItWas` (old): 150 stories, each step, with the refusals |
| | a tab of the focused tab's project takes its place, another opens at its right | `_reveal` | `Layout.WorkspaceTests.aTabTakesThePlaceOfOneOfItsProjectAndOpensBesideAnyOther` |
| | hiding, closing, removing: the focus goes to a neighbour, the zoom ends with its tab | `_takeOff`, `closeTab` | `Layout.ParityTests` (old), `whatIsHiddenStaysInItsProject` |
| | zoom and back | `zoomTab` | `aZoomedTabFillsTheWindowUntilItIsZoomedAgain` |
| | an order has to name all, once each | `reorderProjects`, `reorderTabs` | `Layout.ParityTests` (old) for tabs; projects: no test |
| | the sidebar is 160 to 480 wide, folds a machine once and none without a name | `setSidebar` | `Layout.ParityTests` (old) |
| | labels are set one by one, and an empty one goes | `setLabels` | `labelsAreSetOneByOneAndGoWhenTheyAreEmpty` |
| | after each change everything fits together (`normalize`) | holds by construction | `anySequenceOfChangesLeavesAWholeWorkspace`, `aWholeWorkspaceNeedsNoMending` |
| | a workspace from before the window held tabs comes over with its screen | `State.Before` | `State.StoreTests.aFileOfTheOldBackendIsTakenOverWhole` (old) |

### state

| File | Behaviour | Here | Test |
|---|---|---|---|
| `schema.ts` | the tables and their columns, unchanged | `State.Rows` | `State.StoreTests.aFileOfTheOldBackendIsTakenOverWhole` (old) |
| `store.ts` | the file with WAL and foreign keys | `Lib.Sqlite` | |
| | migrations | done by the old one; a new file gets the same tables and the rows of drizzle's own table | that the old one opens it: tried by hand at the end, no test yet |
| | loads projects, tabs, the split, drafts, queues, spends; parts that lack something are left out | `State.Store.load` | the same (old), `whateverIsSavedIsLoadedAgain` |
| | a save replaces everything in one transaction; empty drafts and queues are not kept | `save`, which writes only rows that differ | `whateverIsSavedIsLoadedAgain` |
| | agents' conversations: tabs that have one, read in order, written item by item, the pictures they show, only those of tabs that are there | `conversations`, `conversation`, `keep`, `pictures`, `keepOnly` | `anAgentsConversationIsKeptItemByItemUntilItsTabGoes`, `aConversationOfTheOldBackendIsRead` (old) |

### gate

| File | Behaviour | Here | Test |
|---|---|---|---|
| `environment.ts` | the listed variables and every `CLAUDE_CODE_USE_*` go, everything else stays | `Gate.Environment.clean` | `Gate.GateTests.theEnvironmentLosesWhatIsListedAndNothingElse` |
| | `LANG` is `en_US.UTF-8` where no locale is set | `clean` | `everyChildHasAUtf8Locale` |
| | other agents get nothing of `ANTHROPIC_*` and `CLAUDE_CODE_*`; their PATH has the given folders behind it, each once | `forAgents` | `anotherAgentGetsNothingOfAnthropics` |
| `account.ts` | first party, a plan (or deskd's own token), no key: anything else, or nothing told, is a no with its words | `Gate.Account.judge` | `aSessionIsAdmittedOnlyOnASubscriptionAndWithoutAKey`, `anAccountThatNobodyToldIsRefused` |
| | the first turn has to tell the key source `none` | `judgeKey` | the same |
| | the six errors that are about the sign-in | `isSignInError` | `Tabs.ClaudeTabTests.aSignInErrorFailsTheTab` (one of them) |
| `limit.ts` | extra usage or any status but two stops sends, until the reset, or that of the extra usage | `Gate.Limit.judge` | `nothingIsSentPastALimitOrForMoney` |
| | times in seconds or milliseconds | Border: times are read there | |
| `sign-in.ts` | the status is found also among other words, null is absent, and it counts when the program fails too | `Gate.SignIn.judge` | `aStatusIsFoundAmongOtherWords`, `aStatusCountsAlsoWhenClaudeCodeFails` |
| | who is admitted, with the words of each refusal | `_judged` | `aSignInIsAdmittedOnlyByClaudeAiAndWithoutAKey`, `aTokenIsAdmittedOnlyWhenDeskdGaveIt` |
| | what cannot be read says why, in 120 characters | `_unread` | `aStatusThatCannotBeReadSaysWhy` |
| | the end of the sign-in, and whether it is within three days | `isEnding` | `aSignInIsAdmittedOnlyByClaudeAiAndWithoutAKey` |
| | dates in other forms than RFC 3339 are read by JavaScript | not here: they count as no date | |
| | the plan's name, `ultra` for the 20 times Max | `_planOf` | `thePlanHasTheNameItIsSoldBy` |
| `verdict.ts` | admitted, or refused with a reason | `Gate.Verdict` | |

### status

| File | Behaviour | Here | Test |
|---|---|---|---|
| `usage.ts` | the names of the limits | `Status.Usage` `_labelOf` | `Status.UsageTests.everyLimitHasAName` |
| | a turn's report: what it leaves out stands, never past the reset | `tell` | `Status.UsageTests.whatIsLeftOutStandsUntilTheReset` |
| | the full report: the five known limits and those of models, reached at 100% | `report` | `aReportOfTheNextWeekForgetsTheLast` |
| | a limit that is reset early opens sends; one not reported on ends when all are free | `report` | `aLimitThatIsResetEarlyOpensSendsAgain`, `aStopWithoutANameEndsWhenAllLimitsHaveSomeLeft` |
| | whether sends are stopped, until the last end | `stopped` | the same |
| | what has ended goes, and when the next ends | `settled`, `nextReset` | `aLimitEndsWithItsReset` |
| `spend.ts` | a tab's part of the week by what its turns cost | `Status.Spend.record`, `share` | `Status.SpendTests`, all |
| | the week is named by the exact time of its reset | `Stamp.of` | `Stamp.aMomentHasItsMilliseconds` |
| | closed tabs go, the total stays | `keep` | `aTabsShareIsItsPartOfWhatDeskSpent` |
| `probe.ts` | a session that asks and says nothing | `Engine.ForClaude` | the story `day` |

### claude

| File | Behaviour | Here | Test |
|---|---|---|---|
| `blocks.ts` | the blocks that are known; others are dropped and take no number | Border reads them, `Conversation.Transcript` drops the rest | `Conversation.TranscriptTests.aBlockOfAnUnknownKindTakesNoPlace` |
| | the text of a result, the patch of an edit, a text of an input | Border, `Conversation.Describe.done`, `Conversation.Fields` | `anEditShowsWhatItChanged` |
| `channel.ts` | a queue of values to the SDK | not needed: Border takes one message at a time | |
| `describe.ts` | a line for the use of a tool, by the field that says most, 160 characters | `Conversation.Describe.summary` | `Tabs.ClaudeTurnTests.theLineAboveTheInputFollowsTheTurn` for `command`; `Conversation.DescribeTests.aToolIsToldInOneLineByWhatSaysMost` |
| | diffs of Edit and Write, and of the patch that a tool gives back | `asked`, `done` | `anEditShowsWhatItChanged` |
| `liveness.ts` | the phases and when each begins | `Conversation.Liveness` | `Tabs.ClaudeTurnTests.theLineAboveTheInputFollowsTheTurn` |
| | tokens: as told, or a fourth of the characters and the thoughts | `tokens` | the same, only that there are some |
| | the last line of the thoughts, without marks, 160 characters | `thought` | the same |
| `mcp.ts` | the states of MCP servers | `Tabs.Snapshot.server` | `Conversation.DescribeTests.everyStateOfAServerIsKnown` |
| `messages.ts` | what a message to Claude is made of | Border | |
| | the four types of pictures | `Conversation.Queue.isPicture` | `Conversation.DescribeTests.fourTypesOfPicturesAreTaken` |
| `options.ts` | what a session is started with | the tab's choices: `Tabs.ClaudeTab`; the rest: Border | `Tabs.ClaudeTabTests.everySessionIsOpenedWithTheChoicesOfItsTab` |
| | the known modes and efforts | `Border.Claude` `Mode`, `Effort` | `aChoiceIsKeptAndShown` |
| `pages.ts` | whole turns, 60 items or 256 KiB | `Conversation.Pages.page` | `Conversation.PagesTests.thePagesOfAConversationAreAllOfItInWholeTurns` |
| | a brief page leaves out inputs and results over 1 KiB | `briefly` | `aBriefPageLeavesOutWhatIsFoldedShutAndLarge` |
| `questions.ts` | the questions of AskUserQuestion, or none when they cannot be read | `Tabs.Questions` | `Conversation.DescribeTests.theOwnersChoicesAreShownAsClaudeAsksThem` |
| `queue.ts` | add, edit, drop, reorder, take the first | `Conversation.Queue`, `Tabs.ClaudeTab._sendNext` | `Tabs.ClaudeTabTests.queuedMessagesAreSentInTheirOrder` |
| `requests.ts` | a question becomes an item under the tool's parent, and waits | `Tabs.ClaudeTab._isAskedBy`, `Tabs.Questions.shown` | `aQuestionWaitsForTheOwnerUnlessNobodyIsThere` |
| | in a program's tab without permissions it is refused at once, with a way on | `Tabs.Questions.nobodyHere` | the same |
| | allow, deny with words or the usual ones, answers put into the input | `_settle` | `theOwnersAnswerReachesClaude` |
| | withdrawn, or the session gone: it waits no more | `_settled`, `_isGone` | `aQuestionThatIsWithdrawnWaitsNoMore` |
| `results.ts` | what a subagent used, as data or at the end of its text; a command that runs on | `Conversation.Outcome` | `whatASubagentUsedIsReadFromTheEndOfItsText`, `Tabs.ClaudeTurnTests` |
| `runs.ts` | one run for each task however it is told of; progress, changes, ends; what is no longer in the background has ended | `Conversation.Runs` | `Conversation.RunsTests`, `Tabs.ClaudeTurnTests` |
| | listed are subagents and what is in the background | `listed` | `aCommandThatASubagentWaitsForIsNoRunOfItsOwn` |
| | finished ones go with the next message; all stop with the session | `Tabs.ClaudeTab._push`, `Runs.stopped` | `aCommandInTheBackgroundRunsPastTheTurn` |
| `sdk.ts` | the calls of the SDK | Border | |
| `search.ts` | words of the owner and of the replies, 5 of a tab, 24 in all, the newest first, with 60 characters around | `Conversation.Search` | `Conversation.PagesTests`, the last three |
| `session.ts` | the turn's states, and the state that the app gets | `Tabs.ClaudeTab.state` | all of `Tabs.ClaudeTabTests` |
| | what changes often is told together, 150 ms later | `_tellSoon` | `Tabs.ClaudeTurnTests.whatChangesOftenIsToldTogetherALittleLater` |
| | a start: the history, the sign-in, `claude`, the account, and only then the first message | `_start` to `_admitted` | `nothingIsSaidBeforeTheAccountIsAdmitted`, `aSessionThatDoesNotStartIsRefused` |
| | MCP servers and the context are asked at the start, after each turn, servers also 15 s after the start | `_admitted`, `_turnEnded` | `Tabs.ClaudeTurnTests.aSessionIsAskedForItsServersOnceMoreAfterItsStart` |
| | the usual model, effort and mode | `Defaults`, `new` | `everySessionIsOpenedWithTheChoicesOfItsTab` |
| | another model than the chosen is put back, also after each turn; aliases and `[1m]` | `_holdModel`, `isModel` | `anotherModelThanTheChosenIsPutBack`, `aModelIsKnownByItsIdOrItsFamily` |
| | a sign-in error in a reply, a retry or by itself fails the tab | `_replied`, `_hear` | `aSignInErrorFailsTheTab` |
| | past the limit nothing is sent, with the time of the end | `_limited` | `nothingIsSentPastTheLimit` |
| | a message now, next or queued; after an interrupt the queue waits for the owner | `_send`, `_sendNext` | `aMessageMayGoIntoTheTurn`, `afterAnInterruptTheQueueWaitsForTheOwner` |
| | going back: refused at work and before a compaction, a copy cut before the message, the old one whole | `_goBack`, `_wentBack` | `goingBackEndsAtClaudesLastWordsBeforeTheMessage` |
| | the title of the copy, the search for the message | `Engine.ForClaude` | the story `lives` |
| | the end of a turn: errors, an answer that is an error, its cost, how long it took, turns behind it | `_turnEnded` | `aTurnThatEndsWithAnErrorSaysWhy`, `eachTurnTellsWhatTheSessionHasCost`, `aTurnWithOthersBehindItIsNotTheLast` |
| | the session has a new id; the conversation is cleared | `_bind`, `Cleared` | `aClearedConversationIsAnother` |
| | the process ends in a turn, or the tab rests | `_ended`, `_rest` | `aSessionThatEndsLeavesTheTurnInterrupted`, `aSessionAtRestIsStartedAgainByTheNextMessage` |
| | a turn that cannot run is not left marked as running | `_refuse`, `_fail` | `aRefusedTurnIsNotLeftRunning` |
| | the end of a run's output, 64 KiB | `Host.Machine` | the story `kinds`; a longer one: no test |
| | the session's name | `NameFound` | `Tabs.ClaudeTurnTests.aTabHasTheNameOfItsSession` |
| `state.ts` | the state as the contract has it | `Tabs.Snapshot` | through the tabs' tests |
| `tasks.ts` | the list of tasks by TodoWrite, TaskCreate and TaskUpdate | `Conversation.Tasks` | `Conversation.TranscriptTests.theListOfTasksFollowsTheTools` |
| `transcript.ts` | the items of a conversation, live and from the file, each with its first time | `Conversation.Transcript` | `Conversation.TranscriptTests`, all |
| | a turn in the file lasted from what opened it to its last reply | `withHistory` | `inAHistoryOnlyTheOwnersWordsAreTheOwners` |
| | texts are cut at 256 KiB | `_clipped` | `Conversation.DescribeTests.aLongResultIsCut` |
| | the pictures of a message are kept under their SHA-256 | `pictures`; writing them: `Host.Pictures` | `thePicturesOfAMessageAreKnownByTheirBytes` |
| `voice.ts` | who speaks: the owner, news, a summary, or only for Claude | `Conversation.Voice` | `inAHistoryOnlyTheOwnersWordsAreTheOwners`, `Tabs.ClaudeTurnTests.newsOfClaudeCodeAreNotTheOwnersWords` |

### agent

| File | Behaviour | Here | Test |
|---|---|---|---|
| `commands.ts` | the commands under an agent's process by `ps`, how long each runs, what ends with it | `Agents.Commands` | `theCommandsOfAnAgentAreFoundUnderIt` |
| `connection.ts` | the process and its lines | Border | |
| `judge.ts` | the rules, the question between marks, the commands that only read, a file with secrets, what was refused | `Agents.Judge.question` | `Agents.JudgeTests.theActionStandsBetweenMarksThatItCannotKnow`, `theOwnersWordsStandInTheirOrderAroundWhatWasRefused` |
| | only one line with ALLOW is a yes | `read` | `onlyOneLineWithAllowIsAYes` |
| | too long, empty, unread, gone, not finished: a no; an unread answer or a lost process is tried once more | `_decided`, `_twice` | `whateverGoesWrongIsANoAndTheNextIsJudgedAgain` |
| | a model that is listed late is asked for again, three times, 0.7 s apart | `_offered` | `aModelThatIsListedLateIsAskedForAgain` |
| | 20 s for an answer; the process ends after five minutes without a question; the session is deleted | `_decided`, `_restAfter`, `_forget` | the deletion: `theModelsWordIsTheVerdict`; the times: no test |
| `permissions.ts` | reading and changing an ordinary file of the project, and the agent's notes, need no judge | `Agents.Consent.isInProject`, `isInNotes` | `Agents.JudgeTests`, the last two; `Tabs.AgentTabTests.anOrdinaryFileOfTheProjectNeedsNoWord` |
| | the folder of a command that was just allowed | `Tabs.AgentTab._judgeIt` | `theFolderOfACommandJustAllowedIsNotJudgedAgain` |
| | what a guard asks is for a person, and is refused where nobody is there | `Consent.isForAPerson` | `whatAGuardAsksIsForAPerson` |
| | allowed and refused with a line of why; the reason goes to the agent | `_isJudged` | `whatTheJudgeAllowsRunsWithALineOfWhy`, `whatItDoesNotAllowIsRefusedWithItsReason` |
| | the owner is asked at the third refusal, or at one after they answered to one | `_isJudged` | `theThirdRefusalInARowComesToTheOwner`, `whatItDoesNotAllowIsRefusedWithItsReason` |
| | the judge reads the last three messages | `_judgeIt` | `theJudgeReadsTheOwnersLastThreeMessages` |
| | allow once before always; without such an option it is cancelled | `Consent.option` | `theOwnersAnswerReachesTheAgent`; the order: no test |
| `provider.ts` | the model by a session's choices or the older way, efforts of each model, the provider | `Agents.Reported` | `Tabs.AgentTabTests.anAgentThatChangesWhileItRunsStartsWithoutFlags`, `aTabWithoutAnEffortHasTheAgentsUsualOne` |
| | a model that Anthropic bills is refused | `isAnthropics`, `refusal` | `Agents.RegistryTests.onlyWhatAnthropicItselfBillsIsAnthropics`, `Tabs.AgentTabTests.aModelOfAnthropicsIsRefusedBeforeAnythingIsSent` |
| | what Kiro tells of its effort and of a request | `reasoning`, `Agents.Consent.parse` | `anotherChoiceStartsTheAgentAgainOnTheSameConversation` |
| `registry.ts` | the known agents; agents.json adds, changes and takes away | `Agents.Registry` | `Agents.RegistryTests.theHostsFileAddsAgentsAndChangesThem` |
| | the arguments for a tab, the sign-in at the agent's path | `arguments`, `signIn` | the first two of `Agents.RegistryTests` |
| | where the command is found | `Host.Machine` | the story `agents` |
| `secrets.ts` | files that hold secrets by their names, also in a command with quotes | `Agents.Secrets` | both of `Agents.Secrets` |
| `session.ts` | the start: the agent is known and here, the session loaded or a new one, the choices, and then the first message | `Tabs.AgentTab._start` to `_opened`, `Agents.Starting` | `aSessionThatCannotBeLoadedGivesWayToANewOne`, `anAgentThatIsNotHereSaysSo` |
| | the instructions lead the first prompt of a new session | `_push` | `theInstructionsLeadTheFirstPromptOnly` |
| | the model first and then the effort; a late list is waited for, 3 s | `_choose` | `theEffortHoldsThroughOtherModels`, `anAgentThatChangesWhileItRunsStartsWithoutFlags` |
| | with flags another choice starts it again: when idle, when no command runs, or after the turn | `_admitWaiting`, `_isDue` | `anotherChoiceStartsTheAgentAgainOnTheSameConversation`, `aChoiceDuringATurnWaitsForItsEnd`; with a command left running: `aCommandThatRunsOnIsListedAndCanBeEnded` |
| | which effort is shown | `_effortShown` | the same |
| | it needs a sign-in, at the start or in a turn | `_fail` | `anAgentThatNeedsASignInSaysHow` |
| | the ends of a turn in words | `_turnIsOver` | `aFailedTurnSaysWhy`, `theEndOfATurnIsToldInWords` |
| | the conversation is kept a second later, whole or not at all, and read without the agent | `_keep`, `_recall`, `read` | `aKeptConversationIsReadWithoutTheAgent` |
| | what an earlier session says again is dropped when it was kept | `skipsReplay` | the same |
| | the commands under it, looked for every 2 s; stopping one ends all below it | `_processesAre`, `_stopRun` | `aCommandThatRunsOnIsListedAndCanBeEnded`; every 2 s: no test |
| | ask or auto, only with a judge | `_setMode` | `anAgentWithoutAJudgeAlwaysAsks` |
| | what only Claude has is refused | `_notHere` | `whatOnlyClaudeHasIsRefused` |
| `tools.ts` | the use of a tool with its news, results and diffs | `Tabs.AgentTools` | `aTurnBecomesTheItemsOfAConversation`, `aToolShowsItsKindItsResultAndWhatItChanged` |
| `updates.ts` | parts of a text follow each other in one item; tools, plans, context, commands, titles, notices | `Tabs.AgentTab._update` | `aTurnBecomesTheItemsOfAConversation`, `whatTheAgentTellsBesideItsWordsIsShown` |

### The desk, the host and the API

A story is one of `backend/sides`, lived by both backends and compared: `day`, `kinds`, `lives`, `cut`, `rest`,
`handing`, `agents` and random ones, in the check `deskd-sides`.

| File | Behaviour | Here | Test |
|---|---|---|---|
| `attention.ts` | what needs the owner, what they have not seen, when they are told | `Engine.Attention` | the stories; the one that waits longest: `day` |
| `refused.ts`, `rpc/errors.ts` | refusals and their codes; a fault is logged by the name of the method | `Refusal`, `Services.Refusals` | `day` |
| `desk.ts` | all that is known, one decision at a time | `Engine.Desk` | the stories |
| | the news of a tab: events, activity, what is stored, names | `Engine.Telling` | the stories |
| | Claude tabs, the limits, the week, the sign-in, the models | `Engine.Claudes`, `Engine.ForClaude` | the stories, `Engine.ClaudesTests.whatWaitsIsSentWhenTheLastLimitHasReset`; polls at their times: no test |
| | agents' tabs and the agents of the machine | `Engine.AgentTabs`, `Engine.ForAgent` | `agents` |
| | shells: known, shown, ended once | `Engine.Shells`, `Tabs.ShellTab` | `day`, `handing` |
| | projects, opening and closing, labels, search, sessions | `Engine.Asks` | `day`, `kinds`, `lives`, random |
| | the start: pictures nobody shows go, tabs are taken up, cut turns carry on before anybody is served | `Engine.Life` | `lives`, `cut` |
| | shells of tabs that are gone end at the start | `Engine.Life` | no test |
| | the stop: nobody hears that a turn has ended | `Engine.Life` | `cut` |
| `rpc/*.ts` | the six services | `Services` | the stories |
| `rpc/convert.ts` | the workspace, the names of tabs, the marks of a project | `Engine.Shown` | `aProgramsTabIsNamedByItsTicket`, `aHiddenTabAddsNothingToItsProject`, the stories |
| `server.ts`, `host/listen.ts` | two sockets for the account alone, and the island's address with its port and the next one | `Main` | the sockets: the stories, over HTTP/1.1; the island: the next line |
| | only listed peers; the address is tried every 15 s until it is there | `Host.Given.admits`, `Services.Listening` | `Services.ListeningTests.theAddressIsTriedUntilItIsThereAndServesWhomItKnows`, `Host.Given.onlyTheMachinesThatAreNamedAreServed`; `Lib.Rpc.Server` writes an address one way |
| `events/bus.ts` | numbers from the clock, 20,000 events or 32 MiB, resync | `Events.Ring`, `Events.Bus` | `Events.BusTests`, `kinds` |
| `status/probe.ts` | asks a session of its own for the limits and the models, admitted as any other | `Engine.ForClaude` | `day` |
| `host/auth-status.ts`, `run.ts` | other programs, with their time and their output limited | `Host.Machine`, `Host.Programs` | `Host.Programs`, `day` |
| `host/login-env.ts`, `session-env.ts` | the login shell's variables, and the host's | `Host.Login`, `Host.Given` | `Host.Login`, `Host.Given` |
| `host/models.ts` | what is offered, the last 20 that were typed, one probe for all who ask | `Status.Models`, `Engine.ForClaude` | `aTabIsOfferedEachModelOnce`, `theLastTwentyModelsThatWereTypedAreRemembered`, `day`; that many who ask share one probe: no test |
| `host/rest.ts`, `update.ts` | which sessions rest, when deskd may stop, a newer one | `Engine.Rest`, `Tabs.Ties`, `Main` | `Engine.Rest`, `Tabs.LivesTests.noSessionRestsThatSomethingMayCall`, `rest`, `handing` |
| `host/agent-updates.ts` | the daily updates | `Host.Updates` | `Host.Updates`; what a tool says to its standard error is not read for its version |
| `host/images.ts` | pictures by their SHA-256 | `Host.Pictures` | `Host.Pictures`, `day`, `lives` |
| `host/files.ts` | files that are sent, pasted texts | `Host.Files` | `Host.Files` |
| `host/emoji.ts` | the Mac's emoji, whole or in part | `Host.Emoji` | the ranges: `aRangeIsReadAsTheBytesThatItAsksFor`; made and served: no test |
| `host/log.ts`, `paths.ts` | the log and the places | `Journal`, `Paths` | |
| `main.ts` | the parts together, the stop, the newer one | `Main` | the stories, `handing` |

## Tests of `backend/test`

| File | Old test | Here |
|---|---|---|
| `agent-commands.test.ts` | the commands an agent left running are found under its process, outermost shell only, with how long they ... | `Agents.Commands.theCommandsOfAnAgentAreFoundUnderIt` |
| `agent.test.ts` | a turn folds a thought, a tool call and its update, a plan and a streamed answer into the transcript | `Tabs.AgentTabTests.aTurnBecomesTheItemsOfAConversation` |
| `agent.test.ts` | a permission request waits in the tab and the owner's allow or deny reaches the agent as its option | `Tabs.AgentTabTests.theOwnersAnswerReachesTheAgent` |
| `agent.test.ts` | Esc cancels the running turn: the agent gets session/cancel and the turn ends | `Tabs.AgentTabTests.theOwnerEndsATurn` |
| `agent.test.ts` | an agent set to an Anthropic model is refused before anything is sent | `Tabs.AgentTabTests.aModelOfAnthropicsIsRefusedBeforeAnythingIsSent` |
| `agent.test.ts` | an agent that needs authentication offers its own sign-in command | `Tabs.AgentTabTests.anAgentThatNeedsASignInSaysHow` |
| `agent.test.ts` | agent processes never see an Anthropic or Claude credential or endpoint | `Gate.GateTests.anotherAgentGetsNothingOfAnthropics`; that the process gets this and nothing else: Border |
| `agent.test.ts` | an agent's sign-in runs the agent where deskd found it, so a shell tab without it on PATH still signs in | `Agents.RegistryTests.theSignInRunsTheAgentWhereItWasFound` |
| `agent.test.ts` | a Claude model another provider serves is the agent's own business; only Anthropic's per-use billing is ... | `Agents.RegistryTests.onlyWhatAnthropicItselfBillsIsAnthropics` |
| `agent.test.ts` | an agent's command line carries the tab's model, effort and trust exactly where the agent takes them | `Agents.RegistryTests.aTabsChoicesAreOnTheCommandLineWhereTheAgentTakesThem` |
| `agent.test.ts` | an agent tab opened with a model, effort and trust starts its agent with them | `Tabs.AgentTabTests.aProgramsTabIsStartedWithTheFlags` |
| `agent.test.ts` | in a tab whose tools run unasked, an agent's permission request is allowed at once, never left waiting | `Tabs.AgentTabTests.whatAGuardAsksIsForAPerson` |
| `agent.test.ts` | on auto the judge reads what the agent wants to do, and what it allows runs with a line that says why | `Tabs.AgentTabTests.whatTheJudgeAllowsRunsWithALineOfWhy` |
| `agent.test.ts` | what the judge does not allow is refused with its reason, and nobody is waited for | `Tabs.AgentTabTests.whatItDoesNotAllowIsRefusedWithItsReason` |
| `agent.test.ts` | the third refusal in a row comes to the owner | `Tabs.AgentTabTests.theThirdRefusalInARowComesToTheOwner` |
| `agent.test.ts` | in a tab that asks nothing is judged | `Tabs.AgentTabTests.inATabThatAsksNothingIsJudged` |
| `agent.test.ts` | on auto an ordinary file of the project is read unasked, and the judge is told of one that may hold secrets | `Tabs.AgentTabTests.anOrdinaryFileOfTheProjectNeedsNoWord` |
| `agent.test.ts` | the judge reads the owner's last three messages, the newest last | `Tabs.AgentTabTests.theJudgeReadsTheOwnersLastThreeMessages` |
| `agent.test.ts` | the folder of a command just allowed is not judged again, another's is | `Tabs.AgentTabTests.theFolderOfACommandJustAllowedIsNotJudgedAgain` |
| `agent.test.ts` | what a guard asks is the owner's to answer on auto too, and is refused where nobody is there | `Tabs.AgentTabTests.whatAGuardAsksIsForAPerson` |
| `agent.test.ts` | the tab of an agent without a judge always asks | `Tabs.AgentTabTests.anAgentWithoutAJudgeAlwaysAsks` |
| `agent.test.ts` | a tab's instructions lead the first prompt of its session, and only that one | `Tabs.AgentTabTests.theInstructionsLeadTheFirstPromptOnly` |
| `agent.test.ts` | a tab given no effort starts its agent at the agent's usual one, and shows what the agent says it runs at | `Tabs.AgentTabTests.aTabWithoutAnEffortHasTheAgentsUsualOne` |
| `agent.test.ts` | another effort or model starts the agent again on the same conversation | `Tabs.AgentTabTests.anotherChoiceStartsTheAgentAgainOnTheSameConversation` |
| `agent.test.ts` | an effort chosen during a turn waits for its end, and the queued message runs at it | `Tabs.AgentTabTests.aChoiceDuringATurnWaitsForItsEnd` |
| `agent.test.ts` | the owner's tab of an agent that switches while it runs starts without flags, on the agent's usual model ... | `Tabs.AgentTabTests.anAgentThatChangesWhileItRunsStartsWithoutFlags` |
| `agent.test.ts` | a new tab waits for the models that its agent lists a moment after it opened | `Tabs.AgentTabTests.anAgentThatChangesWhileItRunsStartsWithoutFlags` |
| `agent.test.ts` | it switches while it runs, and the effort holds through another model and one that takes none | `Tabs.AgentTabTests.theEffortHoldsThroughOtherModels` |
| `agent.test.ts` | a reloaded tab without a choice of its own keeps the model its session has | `Tabs.AgentTabTests.aReloadedTabKeepsTheModelOfItsSession` |
| `agent.test.ts` | a program's tab of such an agent is started with the flags | `Tabs.AgentTabTests.aProgramsTabIsStartedWithTheFlags` |
| `agent.test.ts` | a session whose process was stopped at rest goes on with the next message | `Tabs.AgentTabTests.aTabAtRestGoesOnWithTheNextMessage` |
| `agent.test.ts` | a session that cannot be reloaded gives way to a new one, whose agent still has its flags | `Tabs.AgentTabTests.aSessionThatCannotBeLoadedGivesWayToANewOne`; that its flags are spent again: no test |
| `agent.test.ts` | an agent that reports its model the older way shows that model | `Tabs.AgentTabTests.aTabWithoutAnEffortHasTheAgentsUsualOne` |
| `agent.test.ts` | a kept conversation is read without starting the agent, and a whole one is what deskd is given to keep | `Tabs.AgentTabTests.aKeptConversationIsReadWithoutTheAgent` |
| `emoji.test.ts` | a Range header is read as the bytes it asks for, or refused when it asks past the end | `Host.Emoji.aRangeIsReadAsTheBytesThatItAsksFor` |
| `emoji.test.ts` | the emoji copy is made once, then served whole or from where a download stopped | no test |
| `files.test.ts` | a file from another machine arrives whole under its own name, always inside deskd's folder, and one cut ... | `Host.Files.aFileIsKeptAsItComesAndOneThatIsCutLeavesNothing`, `Host.Files.aFileKeepsItsOwnNameAndStaysInItsFolder` |
| `gate.test.ts` | a session is admitted exactly when Claude Code reports a first-party subscription, or deskd's own token, ... | `Gate.GateTests.aSessionIsAdmittedOnlyOnASubscriptionAndWithoutAKey` |
| `gate.test.ts` | claude auth status admits new sessions exactly for a claude.ai sign-in without an API key | `Gate.GateTests.aSignInIsAdmittedOnlyByClaudeAiAndWithoutAKey` |
| `gate.test.ts` | a sign-in status is read around other output and with any date form, and a failure says why | `Gate.GateTests.aStatusIsFoundAmongOtherWords`, `Gate.GateTests.aStatusThatCannotBeReadSaysWhy`; RFC 3339 only |
| `gate.test.ts` | children run in a UTF-8 locale unless one is already set | `Gate.GateTests.everyChildHasAUtf8Locale` |
| `gate.test.ts` | the plan is named as claude.ai sells it: the 20× Max tier is Ultra | `Gate.GateTests.thePlanHasTheNameItIsSoldBy` |
| `gate.test.ts` | sends stop exactly when extra usage is in use or the status is anything but allowed | `Gate.GateTests.nothingIsSentPastALimitOrForMoney` |
| `gate.test.ts` | the environment filter removes every listed variable and keeps everything else | `Gate.GateTests.theEnvironmentLosesWhatIsListedAndNothingElse` |
| `images.test.ts` | a pasted draft image rides in tab state as its key alone, and a restarted deskd serves it from disk | the story `lives` |
| `images.test.ts` | a draft naming an image deskd no longer keeps is refused, not saved without it | the story `day` for a message; a draft: no test |
| `judge.test.ts` | the judge lets through what its model allows, and says why | `Agents.JudgeTests.theModelsWordIsTheVerdict` |
| `judge.test.ts` | whatever goes wrong with the judge is a no, and the next action is judged again | `Agents.JudgeTests.whateverGoesWrongIsANoAndTheNextIsJudgedAgain`; `Agents.JudgeTests.aJudgeThatNeverAnswersIsANoInTime` |
| `judge.test.ts` | a judge whose model is not listed yet is asked again | `Agents.JudgeTests.aModelThatIsListedLateIsAskedForAgain` |
| `judge.test.ts` | only one line that starts with ALLOW is a yes | `Agents.JudgeTests.onlyOneLineWithAllowIsAYes` |
| `judge.test.ts` | the action stands between marks it cannot know | `Agents.JudgeTests.theActionStandsBetweenMarksThatItCannotKnow` |
| `judge.test.ts` | only an ordinary file of the project goes through unjudged | `Agents.JudgeTests.onlyAnOrdinaryFileOfTheProjectNeedsNoJudge` |
| `judge.test.ts` | only a note in the agent's own folders is read unjudged | `Agents.JudgeTests.onlyANoteInTheAgentsOwnFoldersIsReadWithoutTheJudge` |
| `layout.test.ts` | any sequence of layout changes leaves valid trees, one focus, and tabs in their projects | `Layout.WorkspaceTests.anySequenceOfChangesLeavesAWholeWorkspace` |
| `layout.test.ts` | a program's labels are set and removed key by key, never left empty, and name the tab #ticket · role ... | `Layout.WorkspaceTests.labelsAreSetOneByOneAndGoWhenTheyAreEmpty`; `Engine.Shown.aProgramsTabIsNamedByItsTicket` |
| `layout.test.ts` | a tab of another machine sits in a split beside this machine's: it replaces a tab of its own project and ... | `Layout.WorkspaceTests.aTabOfAnotherMachineSitsBesideThoseOfThisOne` |
| `layout.test.ts` | a hidden tab adds nothing to its project's marks: a finished ticket's session neither spins nor dots the ... | `Engine.Shown.aHiddenTabAddsNothingToItsProject` |
| `listen.test.ts` | the API is served to the app over HTTP/2 and to programs over HTTP/1.1 | HTTP/1.1: the stories; HTTP/2: `Lib.Rpc.Server` in Kelp |
| `listen.test.ts` | only listed peers are served, however the address is written | `Host.Given.onlyTheMachinesThatAreNamedAreServed` |
| `listen.test.ts` | a subscription token is accepted only when deskd put it there from its own file | `Gate.GateTests.aTokenIsAdmittedOnlyWhenDeskdGaveIt` |
| `liveness.test.ts` | the phase follows thinking, then the tool that runs, then the wait for the model, then writing, and a ... | `Tabs.ClaudeTurnTests.theLineAboveTheInputFollowsTheTurn` |
| `liveness.test.ts` | a subagent shows its type, what it runs now, its tool count and tokens, and its usage stays on the Agent ... | `Tabs.ClaudeTurnTests.aSubagentShowsWhatItDoesAndWhatItUsed` |
| `liveness.test.ts` | a background shell is listed with its command and output while it runs past the turn, ends on its notice, ... | `Tabs.ClaudeTurnTests.aCommandInTheBackgroundRunsPastTheTurn`; reading its output: the story `kinds` |
| `liveness.test.ts` | an ambient task never shows as a run | `Tabs.ClaudeTurnTests.whatIsAmbientIsNoRun` |
| `model-choice.test.ts` | a tab reopened after an error starts on its own model and effort, not the one the last process fell back to | `Tabs.ClaudeTabTests.aTabStartsAgainOnItsOwnModel` |
| `model-choice.test.ts` | when Claude Code reports another model than the tab's choice, deskd puts the choice back; the alias's own ... | `Tabs.ClaudeTabTests.anotherModelThanTheChosenIsPutBack` |
| `model-choice.test.ts` | the model match is exact for ids and by family for aliases | `Tabs.ClaudeTabTests.aModelIsKnownByItsIdOrItsFamily` |
| `model-choice.test.ts` | Opus 5.6 at high effort is the default only for a tab without its own choice | `Tabs.ClaudeTabTests.everySessionIsOpenedWithTheChoicesOfItsTab`; `Host.Given.aHostMayNameAnotherModelOrNone` |
| `model-choice.test.ts` | a tab is offered Claude Code's models, then the default and ids typed before that it does not list, once each | `Status.Models.aTabIsOfferedEachModelOnce` |
| `model-choice.test.ts` | asking a closed tab for its models starts no Claude Code; an open one answers from its own | `Tabs.ClaudeTabTests.aClosedTabStartsNothingToTellItsModels` |
| `model-choice.test.ts` | every tab asking at once shares one probe, a running session's list replaces it, and a failed one is asked ... | no test |
| `model-choice.test.ts` | the daily update runs once a day, the first time at start, and only when deskd may be busy with nothing of ... | `Host.Updates.theDailyUpdateRunsOnceADayWhenNothingIsAtWork` |
| `model-choice.test.ts` | Claude Code and every agent that says how it updates are kept current; one without an update or not found ... | `Host.Updates.whatSaysHowItUpdatesIsKeptCurrent` |
| `model-choice.test.ts` | an agent in the Nix store or not writable is skipped; one that updates logs its versions before and after | `Host.Updates.anUpdateTellsTheVersionsBeforeAndAfter` |
| `pages.test.ts` | the pages of a conversation, newest first, are the whole of it in whole turns, whatever its length | `Conversation.PagesTests.thePagesOfAConversationAreAllOfItInWholeTurns` |
| `pages.test.ts` | a brief page leaves out only what is folded shut and large, and says so | `Conversation.PagesTests.aBriefPageLeavesOutWhatIsFoldedShutAndLarge` |
| `queue.test.ts` | queued messages are sent exactly once each, in the order shown, as turns end | `Tabs.ClaudeTabTests.queuedMessagesAreSentInTheirOrder` |
| `rest.test.ts` | a program's idle session keeps its process for a while, and a hidden one's stops at once | `Engine.Rest.aProgramsIdleSessionRestsAfterAWhileAndAHiddenOneAtOnce` |
| `rest.test.ts` | a session that worked in between starts its rest anew | `Engine.Rest.oneThatWorkedInBetweenBeginsItsRestAnew` |
| `rest.test.ts` | neither the owner's session nor one at work is ever stopped | one at work: `Engine.Rest.noneThatIsAtWorkRestsAndNoneOfTheOwnersThatMayBeCalled`; the owner's rest now |
| `restart.test.ts` | a turn cut by deskd's stop carries on at the next start, a Claude tab's and an agent's, though the sign-in ... | `Tabs.ClaudeTabTests.aCutTurnIsToldToCarryOn`, `Tabs.AgentTabTests.aTurnThatWasCutCarriesOn`; the whole of deskd: the story `cut`, for Claude |
| `runs.test.ts` | a subagent is one run whatever order its reports arrive in | `Conversation.RunsTests.aSubagentIsOneRunInWhateverOrderItIsToldOf` |
| `runs.test.ts` | a subagent's foreground command is its current tool, not a run of its own | `Conversation.RunsTests.aCommandThatASubagentWaitsForIsNoRunOfItsOwn` |
| `search.test.ts` | search finds the owner's words and the replies in every tab, newest first, never a tool's or a subagent's | `Conversation.PagesTests.aWordIsFoundWhereItWasSaidTheNewestFirst` |
| `search.test.ts` | a long conversation gives a few hits, so other tabs still show | `Conversation.PagesTests.aLongConversationLeavesRoomForOthers` |
| `search.test.ts` | a snippet is the match with its surroundings on one line, cut marks where cut | `Conversation.PagesTests.aSnippetIsOneLineAroundTheWord` |
| `secrets.test.ts` | a file that holds secrets by its kind is one, and code that speaks of them is not | `Agents.Secrets.theKindOfAFileSaysWhetherItHoldsSecrets` |
| `secrets.test.ts` | a command that names such a file is found, however it is written | `Agents.Secrets.aCommandThatNamesSuchAFileIsFoundHoweverItIsWritten` |
| `session-env.test.ts` | the host's session variables and secrets reach sessions; a provider key never does, either way | `Host.Given.theHostsVariablesReachSessionsAndNoKeyDoes` |
| `session.test.ts` | every session is opened with the installed claude, every setting source, the claude.ai login, the cleaned ... | `Tabs.ClaudeTabTests.everySessionIsOpenedWithTheChoicesOfItsTab`; the options of the program: Border |
| `session.test.ts` | a tab that has not run a turn yet shows its model and context once it opens | `Tabs.ClaudeTabTests.aNewTabKnowsItsModelOnceItIsOpen` |
| `session.test.ts` | nothing is sent unless the account is a first-party subscription, and a later init with an API key stops ... | `Tabs.ClaudeTabTests.nothingIsSaidBeforeTheAccountIsAdmitted`, `Tabs.ClaudeTabTests.aSessionThatTellsOfAKeyIsStopped` |
| `session.test.ts` | Claude Code's guess at the next prompt shows after a turn and clears once the owner sends | `Tabs.ClaudeTabTests.theGuessOfTheNextPromptGoesWithTheNextMessage` |
| `session.test.ts` | in a program's tab with permissions bypassed a request is refused at once with a way on; in the owner's, ... | `Tabs.ClaudeTabTests.aQuestionWaitsForTheOwnerUnlessNobodyIsThere` |
| `session.test.ts` | going back leaves the tab at Claude's last words before the message, in a copy that the next message goes ... | `Tabs.ClaudeTabTests.goingBackEndsAtClaudesLastWordsBeforeTheMessage` |
| `shells.test.ts` | a shell outlives the deskd that opened it: the next one finds the same shell, what it showed, and what ran ... | Border |
| `shells.test.ts` | closing a tab ends its shell, a tab gone meanwhile loses its own, and an ended command keeps its exit code | "Outside"; shells of tabs that are gone: no test |
| `spend.test.ts` | a tab's spend is what each turn added to its session's cost, from nothing every week, and desk's total is ... | `Status.SpendTests.aTabHasSpentWhatItsTurnsAddedThisWeek` |
| `spend.test.ts` | a resumed session's earlier cost is not this week's; a new conversation's total counts whole | `Status.SpendTests.whatASessionCostBeforeIsNotOfThisWeek` |
| `spend.test.ts` | each tab's share of the limit is its part of desk's spend this week; closing a tab keeps desk's total | `Status.SpendTests.aTabsShareIsItsPartOfWhatDeskSpent` |
| `spend.test.ts` | a newer deskd takes over only when installed and ready | `Engine.Rest.anUpdateWaitsForAllThatItWouldCut`, the story `handing` |
| `spend.test.ts` | deskd may update exactly when no tab waits on the owner and nothing runs, but what a finished session left | `Engine.Rest.anUpdateWaitsForAllThatItWouldCut` |
| `spend.test.ts` | after a stop, exactly the sessions whose turn was running are told to carry on, the owner's and programs' ... | `Engine.Rest.whatAStopCutCarriesOnButNoFinishedTicket` |
| `spend.test.ts` | live: each turn's end reports the session's cost so far, saying whether the conversation was taken up from ... | `Tabs.ClaudeTurnTests.eachTurnTellsWhatTheSessionHasCost` |
| `spend.test.ts` | a session refused before its turn could run is not left marked running, so a restart does not try to carry ... | `Tabs.ClaudeTabTests.aRefusedTurnIsNotLeftRunning` |
| `state.test.ts` | any workspace saved and loaded again is unchanged, on a fresh database after the migrations run | `State.StoreTests.whateverIsSavedIsLoadedAgain`, `State.StoreTests.aFileOfTheOldBackendIsTakenOverWhole` (old) |
| `state.test.ts` | an agent's conversation is kept item by item, survives every save of the workspace, and goes when its tab does | `State.StoreTests.anAgentsConversationIsKeptItemByItemUntilItsTabGoes` |
| `transcript.test.ts` | a user message's images come back as the keys of the bytes it carried, in order | `Conversation.TranscriptTests.thePicturesOfAMessageAreKnownByTheirBytes` |
| `usage.test.ts` | a percentage left out keeps the last one known, but never past the window's reset | `Status.UsageTests.whatIsLeftOutStandsUntilTheReset`, `Status.UsageTests.aLimitEndsWithItsReset` |
| `usage.test.ts` | a usage report on the next week does not keep the last week's reached limit | `Status.UsageTests.aReportOfTheNextWeekForgetsTheLast` |
| `usage.test.ts` | a limit reset ahead of its time opens sends again; one still full, or not reported on, does not | `Status.UsageTests.aLimitThatIsResetEarlyOpensSendsAgain`, `Status.UsageTests.aStopWithoutANameEndsWhenAllLimitsHaveSomeLeft`, `Status.UsageTests.aTurnThatIsAllowedEndsTheStop` |
| `voice.test.ts` | history: only the owner's own prompts are the owner's; Claude Code's notices are summarized, injected ... | `Conversation.TranscriptTests.inAHistoryOnlyTheOwnersWordsAreTheOwners` |
| `voice.test.ts` | live: a task's notice and a peer's hand-back arrive as notices, never as the owner's words, the owner's ... | `Tabs.ClaudeTurnTests.newsOfClaudeCodeAreNotTheOwnersWords`; the stamp on the owner's words: Border |
| `voice.test.ts` | live: a turn that ends with an error says why | `Tabs.ClaudeTurnTests.aTurnThatEndsWithAnErrorSaysWhy` |
| `zoom.test.ts` | the screen is one split of tabs from any project: a tab of another project opens beside, a tab of the same ... | `Layout.WorkspaceTests.aTabTakesThePlaceOfOneOfItsProjectAndOpensBesideAnyOther` |
| `zoom.test.ts` | zooming a tab fills the window with it, and again brings the split back | `Layout.WorkspaceTests.aZoomedTabFillsTheWindowUntilItIsZoomedAgain` |
| `zoom.test.ts` | hiding takes tabs off the screen and keeps them: one tab, or every tab of a project | `Layout.WorkspaceTests.whatIsHiddenStaysInItsProject` |
| `zoom.test.ts` | an old workspace comes over with its screen as it was: each project card becomes the tabs it showed | `State.StoreTests.aFileOfTheOldBackendIsTakenOverWhole` (old) |

## Outside

What each file of `backend/src` on this side does, and what the libraries that it uses do for it, where
it lives here, and the test that holds it. `(old)` marks a test that runs with a part of the old
backend.

### Differences that are meant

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

#### Not carried over, and why

- Of `getSessionMessages`: rows of tools that a host ran (`host-row`, `ranByToolUseId`,
  `hostHiddenToolUseIds`) and of voice calls. desk has neither.
- Of `listSessions`: folders whose path is longer than 200 characters are found by the name that the
  SDK gives them, and not by a search for others that begin alike.
- Of the ACP library: its limit of 32 MiB for a line. A longer one is read.

### Files

#### shell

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

#### claude, status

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

#### What the Agent SDK does itself

| What | Here | Test |
|---|---|---|
| waits for the first answer, 660 s at most, and refuses a session that does not confirm its settings | `Claude.Sessions._open` | `aSessionWithoutItsSettingsIsEnded`, `aSessionThatNeverAnswersIsEndedAfterElevenMinutes` |
| closes the input, asks after 2 s, kills after 5 more | `Holder.Programs._end` | `Holder.EndsTests`: the two of a released program |
| passes over a line that is no JSON | `Claude.Lines.read` | `aLineThatCannotBeReadIsPassedOver` |
| answers requests that desk has no part in | `Claude.Lines` `AsksInVain` | `whatDeskHasNoPartInIsAnsweredAsTheSdkDoes` |
| frees who waits when the process ends | `Claude.Sessions._take` | `theEndIsHeardAndFreesWhoWaits` |
| `getSessionMessages`: branches, tools at once, compaction, messages sent into a turn | `Claude.Thread`, `Queued`, `Spoken` | `Claude.ParityTests.theMessagesOfAConversationAreThoseOfTheSdk` (old): 1500 random conversations |
| of a file of more than 5 MB only what is still needed: its end, from 2 MB up to 64 MB of it, or all behind the last compaction that kept nothing | `Claude.Latest` | `Claude.ParityTests.ofALargeFileWhatIsStillNeededIsReadAsTheSdkDoes` (old): the same 1500, by an SDK that takes 2500 bytes for much |
| `forkSession` | `Claude.Fork`, `Provenance` | `aCopyIsThatOfTheSdk` (old): the same 1500 |
| `listSessions`, `getSessionInfo` | `Claude.Listing`, `Files` | `theListIsThatOfTheSdk`, `aConversationIsCalledAsTheSdkCallsIt` (old) |
| the other worktrees of a repository | `Claude.Files` | `Claude.FilesTests.aConversationOfAnotherWorktreeIsFoundToo` |
| the name of a project's folder, and the one folder for all that the owner may name | `Files.projectName`, `sharedFolder` | `aProjectIsCalledByItsPath`, `allProjectsMayHaveOneFolder` |

#### agent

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

### Tests of `backend/test`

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
