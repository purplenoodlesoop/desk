# desk 0.1.0

A lean macOS workstation for working with Claude Code. Projects are listed down a
sidebar, each with all its tabs listed under it like a folder's contents. The window
shows projects side by side. A tab is one Claude session, one shell, or one session
of another coding agent spoken to over ACP, and tabs can be split
together to show side by side. Sessions
and shells keep running when the window closes, and come back after a reboot.

`desk` is the working name.

## Settled choices

| Choice | Decision | Why |
|---|---|---|
| Backend language | [Kelp](https://github.com/purplenoodlesoop/kelp) (`deskd`) | Typed, with what each function may do in its signature, so that the rules are pure and tested without the world. One program without a runtime to install. The first backend was in TypeScript, around the Claude Agent SDK. |
| Stored state | SQLite, through Kelp's `Lib.Sqlite` | One process on one host; each change is one transaction, so a crash never leaves half a layout. Claude's own transcripts hold the conversations. |
| Terminal | flterm, on Ghostty's libghostty-vt | Ghostty's terminal engine as a Flutter widget, maintained, on material_ui. |
| Libraries | The latest stable release of each, reachable by ordinary means | See *Libraries*. |
| Name | `desk` | Short; nothing it collides with locally. |
| Repository | Public on GitHub, MIT, CI on GitHub-hosted runners | One flake; anyone can build it. |

The README records these so they are not asked again.

## Hard rules

1. **Claude never on per-use billing.** A Claude session never runs on an
   Anthropic API key or Console billing, so nothing is ever paid per use by
   accident. Claude Code runs on the claude.ai subscription login; if that
   cannot be proven before a session sends anything, the session does not
   start, and the tab says why. There is no fallback. See *The subscription
   gate*. Other providers are separate (an agent tab's own provider, an
   employer's Kiro) and this rule is not about them.
2. **The installed, unmodified Claude Code.** desk runs the `claude` binary already
   on the machine, never a bundled copy. Sessions load what an interactive session
   loads: `~/.claude` settings, hooks, plugins, skills, MCP servers and CLAUDE.md.
3. **Nothing that already exists is rebuilt.** desk shows no board, tickets or
   orchestration. Tools built on Claude Code keep working because desk's sessions are
   ordinary Claude Code sessions: skills, plugins, hooks and messages
   between sessions behave exactly as they do in a terminal. desk's code contains
   nothing about them.
4. **Own machines only.** Sessions and shells run on the machines that have a
   deskd: this Mac, forge and the work Mac (see *Machines*). desk reaches a
   machine other than its own only over the island network, and a deskd
   accepts only island peers in its roster, and of them only devices whose key
   it knows. Nothing is ever reachable publicly.
5. **No Anthropic billing through agent tabs either.** Agent tabs are started
   without any Anthropic credential or endpoint in their environment, and an
   agent that reports an Anthropic-billed model is refused. An agent's own
   provider is its own business. See *Agent tabs*.

## What 0.1.0 does

### Projects

- A project is a folder with a display name (the folder's name unless renamed).
- The sidebar lists projects vertically, in the order the user drags them into.
  A project whose folder lies inside another project's is listed under that one,
  a step in, however deep; folding a project by hand hides those inside it too.
- Each row shows a ▾/▸ disclosure, the name, and how much runs in its tabs
  ("5 running"): main sessions, subagents, shells, monitors and workflows alike.
  Beside each of its tabs stands that tab's part of the number, and hovering it
  says what it is made of ("main session · 3 agents · 1 shell"); a machine's row
  has the sum of its projects. A tab's mark turns only while its main session
  works, so one that is done itself and waits for its agents is told apart.
  On hover the row has one button; its menu, also on a right click, opens a new
  tab of each kind and renames, hides or removes the project.
- Under an unfolded project its tabs are listed as indented rows on a thin guide
  line, ending with a "+ New tab" row. Each project's folding is auto, open or
  closed: auto lists the tabs while the project is shown in a card and folds them
  otherwise. Clicking the disclosure flips what is shown; when the result is what
  auto would show, the project goes back to auto, otherwise it is stored as open or
  closed.
- The sidebar is pinned or unpinned; ⌘B switches. Pinned, it is docked at the
  left and its right edge drags to resize it (160 to 480 points). Unpinned, it
  is hidden and the cards take the whole width (kept clear of the window
  buttons): when the pointer reaches the window's left edge it slides in over
  the cards at the same width, with a shadow, and works fully there; it slides
  away a moment after the pointer leaves it, but stays while a name in it is
  being edited or a menu is open. deskd keeps the width, the mode and each
  folding.
- Selecting a project shows it in the focused project card (see *Layout*). A
  project is shown in at most one area; selecting one already shown focuses it.
  Every project keeps running while it is not shown.
- Removing a project stops its sessions and shells. Claude transcripts stay where
  Claude Code keeps them, so the conversations can still be resumed elsewhere.

### Layout

1. **Window.** One tree of splits (side by side or stacked, with a ratio between
   them) whose leaves are **tabs**, from any project, side by side in any
   arrangement. One tab is focused and framed in the accent colour; one tab can
   be zoomed to fill the window. There are no project cards: each tab's header
   names its project ("falcon · Falcon mobile SDK", the folder on hover).
2. **Project.** The sidebar lists **all** of its tabs under the project's row, in
   the order the user drags them into. Tabs on screen read bright with a thin
   accent bar; the rest are dimmed. **Hide all** on the project's row takes its
   tabs off screen; they keep running.
3. **Tab.** One **Claude tab** (one session), one **shell tab** (one shell) or one
   **agent tab** (one ACP agent session), in the project's folder, marked ✳, `>_`
   or ◆ before its name. A Claude tab's name is its session's name; a shell
   tab's is the command running in it; either can be renamed.
   A double click on a project's or a tab's name, in the sidebar or in the tab's
   header, edits it in place.
4. **Showing a tab.** Choosing a tab that is off screen shows it: a tab of the
   focused tab's project takes the focused tab's place, a tab of another project
   opens to its right, and on an empty screen it fills the window.

- Dragging a tab onto another tab's edge splits it there, across projects.
- A tab's minus (**Hide tab**, ⌘W) takes it off screen and keeps it running; in
  the sidebar an off-screen tab's cross (**Close tab**, ⌘⇧W) ends it.
- Tabs do not move between projects, because a tab belongs to its project's
  folder.
- Dragging any divider resizes; every ratio is saved.
- A tab that waits for the user moves to the top of the sidebar (see
  *Attention*).

### Look

Dark and high contrast: black ground, near-white text, grey only for secondary
text (at least 4.5:1 against the ground). Cards, never a grid: each project is a
parent card headed by its name and folder; the shown
tabs are smaller rounded cards inside it, separated by gaps, with no dividing
lines anywhere. One neon accent, purple `#b36bff`, used sparingly: the focused
project card's edge and, when it shows several tabs, its focused tab's edge (a
dim purple edge marks the focused tab of every other card showing several), the
outline of tabs split together, the focused tab's row, the working state, the
cursor and the wash behind the owner's messages. Outlines are drawn inside their
box, so nothing clips them and they take no room. Amber `#ffb800` means only
"needs you"; red `#ff4d5e` only "refused". Inter for the interface, FiraCode
Nerd Font Mono 14 for shells and code. No light mode in 0.1.0.

What changes by itself is drawn on one beat, about seventeen times a second for
all tabs together (`CalmFrames`), since each frame draws the whole window: words of
replies, spinners, the status line's shimmer, seconds. Nothing waits while the
mouse, the trackpad or the keyboard is in use, nor does anything that is animated.

### Claude tab

- One Claude Code session per tab, in the project's folder.
- **New**: a new session. **Attach**: pick an existing session of this folder from
  Claude Code's sessions on disk, including sessions started in a terminal. The tab then
  continues that same session.
- Streams assistant text as it is generated, rendered as Markdown.
- Each tool call is one collapsed line: tool name and a short summary of its input.
  Expanded, it shows the input and the result. Edits show as a unified diff.
  Subagent messages nest under the call that started them, collapsed. An Agent
  call shows a line under it: while the subagent runs, the tool it is running now,
  its tool uses, tokens and time; when it ends, "Done" or "Failed" with the totals.
- **Status line.** Above the input box while a turn runs: what is happening now
  (Thinking only while the model thinks; Writing; the running tool and its
  summary, such as Running `npm test` or Reading `foo.ts`; Working while the
  request waits for the model; Compacting; Retrying with the error, the attempt
  and the wait), the turn's elapsed time and output tokens, and the latest
  thought headline.
- **Runs.** Subagents, background shells, monitors and workflows inside the
  session are counted under the status line ("2 agents · 1 shell"), also when no
  turn runs. The count opens a list: each run's type, description or command,
  what it does now, tool uses, tokens and time; a running one can be stopped, and
  a shell's output can be opened. Finished runs stay greyed until the next
  message is sent.
- Thinking, when present, is one collapsed line.
- Input box: multi-line, Enter sends, Shift+Enter is a new line. Text starting
  with `/` is sent as typed, so skills and custom commands work. Completion for `/`
  comes from the session's own list of slash commands.
- **Queue and steer.** While a turn runs, Enter queues the message for the next
  turn (priority `next`) and ⌥Enter steers it into the running turn (`now`).
  Queued messages show above the input box in order; each can be edited, moved or
  removed until it is sent.
- **Images and files.** Paste or drag images into the input box; they show as
  thumbnails above it (click to see one whole, × to remove) and are sent as
  image blocks with the message. The owner's messages stand out in the
  transcript as a purple-washed bubble at the right, as wide as their text, their
  images as thumbnails inside it. What a command of Claude Code itself printed
  (`/cost`) is a quiet line, not a message. A dropped file of any other kind inserts its
  absolute path, for Claude to read. Dropped on another machine's tab, it is
  sent there first, however large, and the path inserted is the one it has there
  (under `files/` in that deskd's folder); the input box says how much has gone. A paste of 32 KiB or more is saved as a file
  under `~/Library/Application Support/desk/pastes/` and inserted as its path;
  ⌘⇧V pastes inline instead.
- **Drafts and recall.** Unsent text (and attached images) stays with the tab
  across window closes and restarts. ↑ in an empty input box recalls this tab's
  earlier prompts, newest first.
- Esc interrupts the running turn.
- **Task list and plans.** Claude's task list shows as a checklist at the top of
  the tab card, updated as Claude changes it. In plan mode, the plan Claude
  proposes shows as a card with **Approve** and **Keep planning** (the latter
  sends what the user types as feedback).
- **Context meter.** The header shows how full the session's context is (what
  Claude Code says of it after each turn, each tool result and each compaction).
  A compaction shows as one line in the transcript.
- **Permission requests** appear inline in the tab: tool, input, and Allow / Deny.
  `AskUserQuestion` shows its question and options as buttons. Until answered, the
  session waits, even with the window closed. In a tab a program opened with
  permissions bypassed nobody is there to answer, and Claude Code still asks
  before some commands (deleting by a pattern, say): such a request is refused
  at once, with word to do it another way, and never waits.
- **A tab opens with its last turns**, however long its conversation: the app asks
  for whole turns, newest first, and for the ones before as the view nears the top,
  when a found message lies further back, or all of them while searching in the
  tab. Another machine's answers come compressed and leave out large tool inputs
  and results, which are fetched when that tool line is opened (a search there does
  not look inside those). A tab whose conversation is on its way says so, and one
  that could not be loaded says it is trying again: never an empty tab.
- **Going back.** Under each of the owner's messages in a Claude tab is a way back
  to before it, asked once more before it is done: the tab then ends with Claude's
  last words before that message, as if it and all after it were never sent. The
  next message goes on from there in a conversation of its own, which Claude Code makes
  (`--fork-session --resume-session-at`) with the title of the other; that one stays whole among
  the project's earlier sessions. Until that message the tab keeps the session ID that it had. Files stay as they are. Not while Claude works,
  and not to before a compaction. An agent tab goes back too, as a fork in its own place (*One conversation, several agents*).
- The tab card's header shows the session's name, model, effort, permission mode,
  context meter and state (idle, working, waiting for you, failed). Model, effort
  and permission mode can be switched from the header; models come from
  Claude Code's own list, the same for every Claude tab (asking for it never
  starts a tab's session), then any model typed in by its id
  ("Other model…"), which deskd remembers and offers every tab after: a new
  release works by its id before Claude Code's list names it. The header shows
  the model that actually runs.
- A tab that never chose a model runs on deskd's default, Opus 5.6
  (`claude-opus-5-6`) at high effort, which the host can change
  (`DESK_CLAUDE_MODEL`, `DESK_CLAUDE_EFFORT`); a tab's own choice, and a
  program's (loop), always wins. Every open of the session, a reopen after an
  error or a restart included, starts on the tab's choice; when Claude Code
  reports running another model (a refusal that fell back, a session taken up
  again), deskd puts the choice back and logs it. An alias's own family is no
  mismatch (`fable` runs as `claude-fable-5-2`).
- **MCP servers.** The header lists the session's MCP servers with their status
  (connected, failed, needs sign-in, disabled); one can be reconnected or turned
  off. A server that needs sign-in gets a **Sign in** button that opens a shell
  tab running `claude` in the project folder, where `/mcp` signs in, as Claude
  Code's own sign-in does.
- **One tab, one conversation.** When `/clear` or a compaction gives the session
  a new ID, deskd moves the tab to the new ID and saves it, so a restart resumes
  the conversation the user last saw.

### Shell tab

- The user's login shell in a pseudo-terminal, started in the project's folder.
- Full terminal emulation (colours, cursor, mouse, alternate screen), copy and
  paste, scrollback.
- ⌘F searches the scrollback.
- The shell keeps running when the window closes. Reopening the window redraws its
  recent output (deskd keeps the last 2 MiB of each shell's output in memory).

### Agent tabs

An agent tab runs a coding agent other than Claude Code through the Agent Client
Protocol (ACP), so desk never talks to a model API itself: the agent's own harness
does, with the provider and keys it is configured with. The point is to use other
models (abliteration.ai, through its OpenAI-compatible API) in harnesses built for
them.

- **Agents are configured, not built in.** deskd knows a short list, each with an
  id, a name, the command that starts its ACP server and its own sign-in command:

  | id | name | ACP command | sign-in |
  |---|---|---|---|
  | `codex` | Codex | `codex-acp` | `codex login` |
  | `opencode` | OpenCode | `opencode acp` | `opencode auth login` |
  | `omp` | oh-my-pi | `omp acp` | `omp login` |

  `~/Library/Application Support/desk/agents.json` (`{"agents": [...]}`) adds
  agents or changes these by id: `name`, `command`, `args`, `signIn`, or
  `disabled: true`. An agent is available when its command resolves on deskd's
  PATH: the login shell's PATH, then the directories the home-manager module
  passes in `DESK_AGENT_PATH` (`services.desk.agents.packages`, the profile, and
  `~/.local/bin`). deskd looks again when the owner comes back to desk and when a
  tab opens.
- The new-tab sheet lists the available agents under Claude and the shell. The
  tab is marked ◆ and named after the agent until the agent gives the session a
  title; the header shows the agent and its current model.
- **Protocol.** Per tab, deskd starts the agent in the project folder and
  speaks the Agent Client Protocol with it over its standard input and output. It sends `initialize`
  without the file-system or terminal client capabilities (the agent uses its own
  tools), then `session/new`. The agent runs on when deskd restarts. The ACP session ID is stored with the
  tab; when the agent has ended deskd sends `session/load` when the agent advertises `loadSession`, and
  the agent replays the conversation. Messages go as `session/prompt`,
  with images when the agent's `promptCapabilities.image` is set. Esc sends
  `session/cancel`.
- **deskd keeps the conversation.** An agent can show an earlier conversation
  only by running, so deskd keeps each agent tab's itself, item by item in its
  database, a second behind at most. A kept one opens at once, is searched and is
  loaded ahead like a Claude tab's, and starts nothing; the agent starts when its
  tab is opened. A tab from before deskd kept them is kept from the first time it
  is opened, and is not read ahead until then. It goes when its tab is closed.
- **What shows.** `session/update` notifications fold into the Claude tab's
  pieces: message chunks stream as assistant text, thought chunks as thinking,
  `tool_call` and `tool_call_update` as one collapsed tool line (title, input,
  result, diffs as a unified diff), `plan` as the task list, `usage_update` as the
  context meter, `available_commands_update` as the `/` completions and
  `session_info_update` as the tab's name. The status line, queue, drafts,
  recall, attention, the working and waiting counts and notifications work as in
  a Claude tab. Messages sent during a turn are queued for the next one: ACP has
  no steering. Kiro has it beside ACP (`_session/steer`): there a message sent
  into the turn is read before the agent's next step, and ends no command that
  runs. It stays in the queue until Kiro says that it was read; what is left at the
  end of the turn is taken back (`_session/steer/clear`) and goes as the next one,
  so that nothing is lost or said twice. Pictures wait for the next turn. The model and the effort can be switched from the header when the
  agent reports them as session options (`model`, `thought_level`). The owner's
  Kiro tabs run on its engine that does (`--agent-engine v3`), and a new one
  starts on Opus 5.5 at high; its `auto` takes no effort. A tab a program opened
  (loop) gets both on Kiro's command line, on the engine before; another choice
  there starts Kiro again on the same conversation, after the turn and after any
  command it left running. The header shows what Kiro says it runs at. MCP
  servers and runs are Claude Code's and not shown.
- **Ask or auto.** An agent's tab asks before what its agent asks for. One whose
  agent has a judge (Kiro: Haiku, on the account Kiro is signed in with) can be
  put on auto in the same popup. Then deskd lets through reading and changing an
  ordinary file of the project and reading the agent's own notes (for Kiro the
  `.md` files of `~/.kiro/memory`, `steering` and `skills`), and gives every
  other action to the judge: the whole command or input, the project's folder,
  the owner's last three messages, the newest last, and what was refused just
  before the last of them, between marks the action cannot know. Kiro asks again
  to read the folder a command runs in; for a command just allowed that is not
  judged twice. The judge runs without tools, in an empty folder of deskd's, in a
  session deleted after its answer. Only one line beginning with ALLOW lets an
  action run.
- **A refusal goes to the agent, as in Claude Code's auto mode.** Anything but
  ALLOW, no answer in 20 s and an action over 20,000 characters are refused with
  the reason (Kiro: `_meta.kiro.rejectionReason`), and the agent takes another
  way or says in the chat what it needs. The owner agrees there, and the judge
  reads that. A line in the conversation says what was allowed or refused, and
  why. The third refusal in a row, without a new message of the owner's, is asked
  as in a tab that asks, and so is the first after the owner answered to one. So is, always, what a guard of the machine's asks
  through Kiro (`hook-ask-…`), and what Kiro holds to be unsafe
  (`safety-override-…`).
- **What the judge is told.** `reads` of an agent in `agents.json`
  (`{"jira-read": "Jira tickets, …"}`) names the machine's own commands that only
  read, with what they do. An action that names a file which holds secrets by its
  kind (`.env`, keys, `.ssh`; `agent/secrets.ts`) is marked so, and allowed only
  where the owner plainly asked for it. Asking the owner about each was tried on
  2026-12-24 and dropped: of 8,238 past commands it would have stopped 237, nearly
  all for a word such as `super.key`.
- **Kiro's own judge,** *Approve for me*, was off for the account on 2026-12-24,
  however it was asked for.
  A program's tab keeps the mode it was opened with.
- **Permission requests** (`session/request_permission`) appear inline with
  Allow and Deny, answered with the agent's allow-once or reject-once option.
  Until answered, the turn waits. In a tab a program opened with permissions
  bypassed, each request is allowed at once and never waits; what a guard asks
  there is refused, since nobody is there to decide.
- **Codex** runs through [codex-acp](https://github.com/agentclientprotocol/codex-acp),
  from 2.18 on, which has to be on the agents' path beside `codex` itself for the
  sign-in. A new tab starts on GPT-6.3 Astra at high effort and on auto. It has
  modes of its own, so no judge of desk's reads its actions: ask is its
  *Read-only*, which asks before it changes anything, auto its *Auto review*, which
  asks only about what it finds unsafe, and a tab that a program opened with
  permissions bypassed has *Full access*. The header shows the mode that it says it
  runs in. A message sent into the turn is in it once Codex has answered
  (`_session/steering`), and stays queued for the next when no turn takes it.
- Codex subagents have their own entries under the call that started each one.
  A child shows its task, status, tools, text and any reasoning summaries the
  adapter sends. Stopping one addresses its own session. Questions about choices
  or plain text wait for the owner's reply. Secret fields, unfamiliar forms and
  forms on unattended tabs are cancelled. A suggested prompt from the adapter
  goes in the empty composer and is never sent by itself. No other model call
  is made for a suggestion. A prompt with non-text parts is never suggested in
  part. Tabs opened before child sessions were negotiated show each child's
  latest reported activity and time from the loaded conversation. These events
  cannot say whether the child still runs, so they have no running count or Stop.
- **Codex runs on the owner's ChatGPT plan alone.** It says how it is signed in
  (`_auth/status_update`), and desk says nothing to it before. An API key, a gateway
  or a cloud, each billed per use, refuses the tab, also when that changes while it
  runs, and so does silence for 20 seconds. `OPENAI_API_KEY` and its like never
  reach it.
- **Sign-in.** When the agent answers that it needs authentication, the tab says
  so with a **Sign in** button that opens a shell tab running the agent's own
  sign-in command in the project. Keys stay with the agent; desk never sees or
  stores them.

#### One conversation, several agents

The conversation belongs to the tab, and an agent is who goes on with it.

- **Switching.** The popup with model, effort and mode names the agent first. Another one has the tab as soon as
  nothing runs in it: a running turn and its subagents are never cut, and until they are done the queue waits and the tab says
  who goes on (`next_agent`). A queued message with pictures is not sent to an agent that takes none: it stays in the queue, and a line says so. What is chosen meanwhile is for that one (`next_settings`). Commands and timers that the
  agent leaves running end with the switch, which is asked once more before; what the running turn itself left running ends too, and a
  line names it. The mode goes over, never to more than before: ask, auto, and everything only where a program opened the tab so.
- **Each agent keeps its own session** and has it again when it comes back. deskd knows how much of the conversation each has
  heard, and tells it the rest once, before the next message. When an agent refuses that message before it has said anything, it is told again with the next.
- **What it is told is a record in words**, not a summary, so no model writes it and it works also when a plan is used up. It has
  what the owner and the agents said, each tool with its input and its result, plans, questions and their answers, and the
  owner's last ten pictures. It has no thinking, nothing that subagents said among themselves, and no "allow for this session".
  Claude gets it as a message that asks nothing (`shouldQuery: false`), and any other agent as the first part of the next
  prompt, behind a command of its own if that comes first. Nobody is shown it: a line says who goes on from there.
- **Marks that nothing can forge.** Every part stands between marks with a word that is made for this record, and the record says that only what stands
  between the owner's marks is the owner's. So a page that a tool has read cannot pose as the owner.
- **Its size.** A record has at most 200,000 characters. Results of tools are cut first and then what was said, the oldest first; what
  does not fit even so is left out from the beginning. All of it stands in a file in `records/<tab>` in deskd's folder, whose lines the record names, and
  which goes with the tab. Claude may read that folder unasked, and only read it.
- **Forks.** Under each of the owner's messages, and for the whole conversation, a tab can be forked: a new tab, right after the
  other, has the conversation up to there, a line that says where it came from, and that message in its input box. From the end during a turn it has
  everything up to the last turn that is over. The other goes on as it is. Claude Code forks its session at the first message, an agent with
  `session/fork` does where it has told a place for it (`cursor_update`), and any other is told all of it.
- **Files are not forked.** Both tabs work in the same folder. desk says so, and the agent of a fork from an earlier place is
  told that the files may have changed since. There are no worktrees.
- **Names.** A conversation keeps its first name until it is given a title. An agent that was only told of the beginning names
  nothing, since it would call the conversation after the record. A fork has the name of its source.
- **Project instructions** are read by each agent as it does: Claude Code reads `CLAUDE.md`, and `AGENTS.md` where there is no other; Codex reads
  `AGENTS.md`, and deskd has it read `CLAUDE.md` where there is no other.
- **A program that opened the tab** (loop) finds it under the same ID after a switch. A fork has none of its labels.

#### The subscription rule in agent tabs

What deskd enforces:

1. **Environment.** Agent processes get the cleaned login environment (the
   gate's list, see check 1) with every other `ANTHROPIC_*` and `CLAUDE_CODE_*`
   variable removed too, so no Anthropic key, token or endpoint reaches them
   from the environment.
2. **Reported model.** When the agent reports its model (an ACP session config
   option of category `model`, after `session/new` or `session/load` and on
   every `config_option_update`), a model whose provider is Anthropic or whose
   name is a Claude model refuses the tab before the first prompt, or stops it
   during a turn. A Claude model is never offered in the header's model list.
   An agent's own `anthropic` provider pointed at another vendor's endpoint is
   refused too: give that provider its own id in the agent's config.

What it cannot enforce: desk cannot read an agent's private configuration or
key store. An agent that does not report its model, or reports a model under a
name that hides what it is, or keeps an Anthropic key in its own config files,
is out of desk's sight. The rule then rests on how the agent is configured.

### Attention

A tab waits for the user when its session waits on a permission request or a
question, or when it is done and the user has not looked at it since. It then
stands at the top of the sidebar, above all projects and always in view, with
its project's name, and not under its project: in amber when it asks something,
in the accent colour with a ✓ when it is done. The tabs of every machine
gather there. Once answered or seen, it goes back to its place. A tab whose
subagents or workflows still run is not done, as Claude goes on when they are; a
shell that runs on, such as a server, holds nothing up. A
tab that a program opened (loop) never stands there: the program hears itself how
it ends, and has its own way to ask. If the window is open but
not focused, desk also posts one macOS notification for it.

### Usage

The bottom of the sidebar shows the subscription's limits as Claude Code reports
them for this plan, two side by side, each as a bar and a percentage. One line
under them has the plan, the time at which they reset, and the version of
Claude Code that was checked last (amber when it is not as expected; hovering it
tells of the check). A bar turns amber from 80% and red when Claude
Code reports the limit reached; from then sends stop until it resets (gate check 7). desk draws only the windows Claude Code reports
and never assumes one. The numbers come from Claude Code itself:

- Each turn's `rate_limit_event` (stable): which window, how much of it is used,
  whether it is near or past the limit, and when it resets. deskd keeps the
  latest per window.
- At startup, when a turn has ended and when the owner comes back to desk, but
  not twice in three minutes, deskd asks for the structured `/usage`
  data: through an open session, or with none open, through a short-lived
  session that is checked by the gate and sends no message. That call is not a documented one; if it fails
  or changes shape, the bars keep updating from the turn events alone.

Nothing is estimated by desk: before Claude Code has reported anything, the card
reads "not known yet".

Under it stands a card for each other agent of this Mac that runs on a plan of the
owner's, which is Codex, whichever machine or tab is in front; the phone has it on
each machine's card. codex-acp tells the limits (`quota/status`) with each turn.
When no Codex runs, deskd starts one that says nothing to a model: when it starts
itself, when the owner comes back to desk, not twice in three minutes, and when a
limit resets.

### Keyboard

| Keys | Action |
|---|---|
| ⌘N | Add a project (folder picker) |
| ⌃1 – ⌃9, ⌘[ / ⌘] | Show project N / previous / next in the focused card |
| ⌘⌥D / ⌘⌥⇧D | New project card to the right / below |
| ⌘⌥W | Close the focused project card (the project keeps running) |
| ⌘T / ⌘⇧T | New Claude tab / new shell tab, shown alone |
| ⌘D / ⌘⇧D | New Claude tab split beside the focused tab, right / below |
| ⌘E / ⌘⇧E | New shell tab split beside the focused tab, right / below |
| ⌘⇧F | Fork the conversation of the focused tab, from its end |
| ⌘1 – ⌘9, ⌘⇧[ / ⌘⇧] | Show tab N / previous / next of the focused project |
| ⌘B | Pin the sidebar, or unpin it to slide in at the left edge |
| ⌃⇥ / ⌃⇧⇥ | Focus the next / previous tab of the split, its input box or shell ready to type in |
| ⌘/ | All shortcuts in one sheet |
| ⌘⌥ + arrow | Focus the neighbouring shown tab, across project cards too |
| ⌘↩ / ⌘⇧↩ | Zoom the tab in its split / the project card in the window, or unzoom |
| ⌘W | Close the focused tab |
| ⌘K | Palette: jump to any project, tab or attachable session, or run any action |
| ⌘F | Find in the focused tab: the transcript or the shell's scrollback |
| Enter / ⌥Enter (Claude tab, during a turn) | Queue for the next turn / steer into this one |
| ↑ (empty input box) | Recall this tab's earlier prompts |
| ⌘⇧V | Paste inline, even 32 KiB or more |
| Esc (Claude tab) | Interrupt the turn |

The palette runs every command, and the sheet lists every shortcut. Only what
is used by hand has a control, and hovering it shows its short name and its keys
(in neon purple) after half a second: a project row has its menu, a tab row Hide
or Close tab, a tab's header Zoom tab and Hide tab; a Claude tab's input has Send
and, during a turn, Interrupt. The sidebar's top has no buttons. Rows and panes
are clicked to move between projects, tabs and splits, and their hover names the
shortcuts that do the same. Menus and the palette show each entry's keys.

Closing a Claude tab during a turn asks for ⌘W a second time. Closing stops the
session's process; the session can be attached again later.

### Sign-in

If Claude Code is not signed in with a subscription, every Claude tab shows the
reason and a **Sign in** button. The button opens a shell tab running
`claude auth login`.

## What survives what

| Event | Layout | Claude sessions | Shells |
|---|---|---|---|
| Window closed or app quit | kept | keep running; reopened as they are | keep running; output redrawn |
| deskd restarted (upgrade, crash) | kept | keep running, with their turns | keep running, with what they wrote meanwhile |
| Logout or reboot | kept | the process stops; resumed by ID on the next message | restarted in their folders |
| Claude Code updated | kept | running sessions keep the binary they started with; new ones use the new binary | unaffected |

A turn that was running when its process stopped is shown as interrupted. The
next message continues the conversation.

Shells are held by **desk-shells**, a small process of its own beside deskd,
which deskd asks for them over a Unix socket (`shells.sock`,
`proto/desk/v1/holder.proto`). deskd starts it the first time it needs one and
finds it again after a restart; closing a tab ends its shell. A newer version
takes its place once it holds no shell, so that contract only grows. On NixOS it
is the unit `<deskd's unit>-shells`, since stopping deskd's unit ends everything
deskd started; it runs confined exactly as its deskd does.

## Architecture

```
desk.app (Flutter, macOS)
   │  gRPC over a Unix socket
deskd (Kelp, launchd user agent)   ── owns truth: projects, layout, tabs,
   │                                  the subscription gate
   │  gRPC over Unix sockets
desk-shells            desk-shells sessions   ── hold what outlives a deskd
   │ pseudo-terminals     │ stream-json over pipes
   ▼                      ▼
login shells           installed `claude` processes,
                       at most one per open Claude tab
```

- **desk.app** renders and collects input, nothing else. It holds no rules and no
  state beyond what is on screen. Quitting it changes nothing for sessions or
  shells.
- **deskd** is the server. It starts at login (launchd `RunAtLoad`, `KeepAlive`)
  and serves the app on `~/Library/Application Support/desk/deskd.sock` (mode
  0600).
- **Claude sessions** are processes of the installed Claude Code, with which deskd
  speaks the stream-json that the Agent SDK speaks too: messages, permission
  questions, interrupts and account facts as lines of JSON. `deskd/Claude/` only
  translates; the rules (the gate, attention, layout) are pure modules of their
  own. History is read from Claude Code's own files.
- **Shells** are pseudo-terminals that desk-shells opens.

### Contract (`proto/desk.proto`)

The one source of truth for both languages. Services:

- `Workspace`: list, add, rename, reorder and remove projects; split, close,
  resize, zoom and focus the window's project cards.
- `Tabs`: open (a new Claude session, an existing one, a shell, or an agent), fork, reorder,
  rename and close tabs; split tabs together, unsplit, resize and zoom.
- `Claude`: send a message (now or queued, with images), edit, reorder or drop a
  queued message, interrupt, answer a permission request, question or plan, set
  the permission mode, model and effort, have another agent go on, list supported models, read the context
  usage, list, reconnect or turn off MCP servers, save the draft, read the history
  and earlier prompts, read an image a message carried, list attachable sessions.
  An image is sent whole once, when it is pasted or dropped: deskd keeps it on
  disk under its SHA-256 and from then on the draft, the queue and the tab state
  name it by that key; the app reads the bytes once to show it.
- `Shell`: write input, resize, read buffered output.
- `Events`: one server stream the app subscribes to on connect. It carries layout
  changes, Claude events (text deltas, tool calls and results, turn state,
  permission requests), shell output, attention changes and gate failures. Each
  event has a sequence number, so a reconnecting app catches up from the last one
  it saw.

## Claude sessions

Per Claude tab, one process of Claude Code that reads and writes stream-json
(`deskd/Claude/Launch.kelp`), as the Agent SDK would start it with these options:

- `pathToClaudeCodeExecutable`: the absolute path of `claude` from the user's
  login shell, resolved at session start. No other `claude` is
  installed or used.
- `cwd`: the project folder. `resume`: the session ID when attaching or
  resuming.
- `settingSources`: user, project and local, which is the CLI default, stated
  explicitly so a change of the default cannot turn it off.
- `settings`: `{ "forceLoginMethod": "claudeai" }`.
- `includePartialMessages: true`, for streamed text.
- `canUseTool`: raises a permission request in the tab and waits for its answer.
- `permissionMode`: the tab's mode. The initial mode comes from the user's
  settings.
- `env`: the cleaned environment (see the gate), plus
  `CLAUDE_AGENT_SDK_CLIENT_APP=desk/0.1.0`.

Other calls: `accountInfo()`, `interrupt()`, `setPermissionMode()`,
`setModel()` and the effort setting, `supportedModels()`, `getContextUsage()`,
`mcpServerStatus()`, `reconnectMcpServer()`, `toggleMcpServer()`, by the names
of the Agent SDK. Each
streamed user message carries its priority (`now` or `next`).

## The subscription gate

deskd owns the gate as a pure module that decides from what Claude Code reports;
the module that talks to it only reports. Every check fails closed: an unknown or missing value
refuses.

1. **Environment.** deskd reads the user's login-shell environment once at
   startup, so hooks and MCP servers see the variables they see in a terminal. It
   then removes every variable that can switch Claude Code off the subscription,
   API keys and auth
   tokens, base URLs, every `CLAUDE_CODE_USE_*` provider switch, and the Bedrock,
   Vertex, Foundry and AWS credentials. `CLAUDE_CODE_OAUTH_TOKEN` is removed too,
   since desk uses the user's own `claude auth login`. The list is a constant in
   deskd's gate module. It is what makes check 6 trustworthy: `claude auth status` reports an
   `ANTHROPIC_AUTH_TOKEN` as the same `oauth_token` a subscription token is.
2. **Login method pinned.** Each session is started with
   `forceLoginMethod: "claudeai"`.
3. **Before the first message.** deskd asks for `accountInfo()` and allows the
   session only when `apiProvider` is `firstParty`, `subscriptionType` is present,
   and `apiKeySource` is absent or `none`. Until then deskd holds the first
   message. On refusal the process is stopped and nothing has been sent.
4. **On the first turn.** The `system/init` message must report
   `apiKeySource: "none"`. Anything else stops the process at once and fails the
   tab.
5. **Authentication errors** during a session (`authentication_failed` and the
   other sign-in categories of `api_retry`) fail the tab and show Sign in. desk
   never retries with other credentials.
6. **Ahead of expiry.** At startup, when the owner comes back to desk after ten minutes
   or more, and before it refuses a session the sign-in, deskd reads
   `claude auth status --json` in the cleaned environment. Unless it is signed
   in, `authMethod` is `claude.ai`, `apiProvider` is `firstParty` and there is no
   `apiKeySource`, new sessions are refused. Within three days of `loginExpiresAt`, the sidebar shows a sign-in
   reminder.
7. **No extra usage.** Past the plan's limit desk stops; it never runs on extra
   usage billed beyond the subscription. When a `rate_limit_event` reports
   `isUsingOverage` or `overageInUse`, or a status of `rejected`, deskd interrupts
   the turn at once and refuses every send in every tab until the reported
   `resetsAt`. Nothing tells of a limit that is reset ahead of its time, so deskd
   finds that out only when it asks for `/usage` the next time. The tab and the usage card read "Limit reached, resets <time>".
   Any status other than `allowed` or `allowed_warning`, known or not, stops
   sends the same way.

Checked on 2026-12-13: `claude auth status` reports
`authMethod: claude.ai` with a subscription; the stream's `system/init`
reports `apiKeySource: none`; and Claude Code's initialize answer carries the
account (subscription type, `apiProvider: firstParty`) before any turn.

**Out of desk's sight:** which pool Anthropic bills headless and SDK usage to.
Anthropic's help article says it draws on subscription limits when signed in with
a plan (updated 2026-10-30, after a planned change was paused on 2026-06-15). If
that changes, the README must say so; desk cannot detect it.

## State

- `~/Library/Application Support/desk/desk.sqlite`, opened by deskd alone,
  with the tables that the first backend's migrations left (`deskd/State/Rows.kelp`).
  Tables: projects (folder, name,
  order), the window's split tree of project cards, tabs (project, order, name,
  kind and binding: Claude session ID, model, effort and permission mode; agent
  id, ACP session ID, model, effort and permission mode; or shell command), each project's splits of tabs with their ratios, each Claude tab's
  draft and its queued messages. Each change the app asks for is
  one transaction.
- A conversation that Claude has alone lives only in Claude Code's own transcripts, read from its files. That of another agent, and
  what stands before a switch or a fork, is kept item by item (`conversation`). The part that others have in it is in
  `shared_conversations`: how far each has heard, with which session, and the tab that it was forked from. Where agents' sessions can be
  forked is in `fork_points`. An older deskd leaves these tables alone; it shows what Claude was told as a message of the owner's.
- What is kept of a conversation is never put over: a new item comes behind all that are there, also at a switch. Only going back
  takes items out. They are laid aside (`cut_conversation`) until the next message has come to the agent, and up to then an
  empty message in `Claude/Rewind` brings all of them back; `can_bring_back` says when it would.
- `/clear` in a tab that other agents had a part in deletes what desk keeps of the conversation, and nothing brings that back. What
  Claude had of it stays among the project's earlier sessions.
- A conversation of which a part cannot be read is not switched, forked or gone back in; the refusal says why.
- Shell output buffers are memory only.
- Logs: deskd writes plain lines to `~/Library/Logs/deskd.log` (launchd routes its output there); never a secret.

## Repository

```
proto/              desk.proto
deskd/              deskd (Kelp), with its tests beside the modules
deskd/Stories/      what is asked of a whole deskd, and what it answers and tells
deskd/recorded/     what the first backend and the Agent SDK did in the same case
app/                desk.app (Flutter, macOS only): the flutter skill's conventions
nix/                one file per concern; the macos-app task builds desk.app, publish-update
                    signs what it updates itself with
nix/home.nix        home-manager module: deskd, the launchd agent
flake.nix
README.md
SPEC.md
```

`app/` rather than `mobile/` because the product is macOS only.

- One flake, one `nix flake check`, run by the existing CI.
- deskd is built by Nix and installed by the home-manager module in nixos-config.
- flterm's libghostty-vt is compiled by Nix from the Ghostty revision the
  libghostty package pins (`GHOSTTY_SRC`, zig from nixpkgs), never downloaded at
  build time.
- desk.app needs Xcode, so it is built on a Mac by `nix run .#macos-app`, and notarized by
  `nix run .#macos-release`.
  `nix run .#macos-install` puts it into `~/Applications` the first time; after
  that it updates itself.

### Libraries

The latest stable release of each, as reachable by ordinary means (pub.dev,
nixpkgs), checked on 2026-12-14. At build start each is moved to whatever is
latest then; a package is never held back to avoid a migration.

- **deskd:** Kelp at the revision of the flake, whose libraries bring gRPC, SQLite,
  HTTP and programs over Go's (`deskd/go.mod`).
- **desk.app:** Flutter 3.47, `material_ui` 1.13 (never
  `package:flutter/material.dart`), `auto_route` 11.2 for the screens (the
  window, Sign in, later Settings), `caffeine` 6, `freezed` 4,
  `fast_immutable_collections` 12, `grpc` 5.2 and `protobuf` 6.1 over the Unix
  socket, `flterm` for shell tabs, `gpt_markdown` 1.4 for streamed Markdown,
  `flutter_local_notifications` 23. No drift: deskd owns all state. No split-view
  package: cards are drawn from deskd's split trees with Flutter's own rows,
  columns and a draggable divider, so the tree has one copy.
- The app is not sandboxed, so it can reach deskd's socket.
- Code generated from `proto/` is not committed.

## Tests

One test per behaviour that would cost something if it broke:

- **Gate (property):** for any account info, environment and init message, a
  session is allowed exactly when the rules above hold, and for any rate-limit
  event, sends are refused exactly when extra usage is in use or the status is not
  `allowed` or `allowed_warning`. The environment filter
  removes every listed variable whatever else is set.
- **Queue (property):** any sequence of queue, edit, reorder, drop and turn
  ends sends the queued messages exactly once each, in the order shown.
- **Layout (property):** one split tree type serves the window and every split of
  tabs. Any sequence of open, split, unsplit, close, resize and zoom leaves valid
  trees with exactly one focused leaf; every tab is listed exactly once and
  in at most one split; no project is shown in two cards; a tab never leaves its
  project.
- **State (property):** any workspace saved and loaded again is unchanged, on a
  fresh database and after the migrations run.
- **Session options:** every session is started with the arguments and variables that
  the Agent SDK 0.3.346 gave for the options above.
- **Stories:** a whole deskd, with stand-ins for Claude Code and for agents, is
  asked what a story of `deskd/Stories` says, over restarts and updates too, and has
  to answer and tell what is written there. `nix run .#deskd-stories -- <name>`
  writes it anew when it is right that it changed.

The acceptance checks below are run by hand on the Mac, since they need a signed-in
subscription.

## Acceptance for 0.1.0

1. Add two projects and show them side by side. In one, split three tabs
   together (two Claude tabs and a shell) and keep two more tabs single. Quit the
   app and reopen it: the same cards, sidebar, split and ratios, the shells still
   running with their output, both Claude tabs with full history.
2. Reboot: the same layout. A message in either Claude tab continues the same
   session, and `claude --resume <id>` in a terminal finds that session too.
   Shells are fresh, in the right folders.
3. With `ANTHROPIC_API_KEY` exported in the login shell, sessions still run, and
   their `system/init` reports `apiKeySource: none`. Signed out, or signed in with
   a Console account, a new Claude tab refuses before sending anything and names
   the reason.
4. A `UserPromptSubmit` hook from `~/.claude/settings.json` runs on each prompt.
   The installed plugins' skills appear in the session's skill list. `kb` works
   from inside a session.
5. Permission requests and `AskUserQuestion` appear inline and are answered from
   the tab, including a request that arrived while the window was closed.
6. During a long turn, a queued message runs as the next turn and a steered one
   is read in the running turn. A pasted screenshot reaches Claude, which
   describes it. A draft typed before quitting is there after reopening.
7. Switching the model and effort from the header applies to the next turn. After
   `/clear`, quitting and reopening shows the cleared conversation, not the old
   one.
8. Each tab that waits for the user stands at the top of the sidebar; ⌘K finds a
   tab by name; ⌘F finds a word in a transcript and in a shell's scrollback.
9. Esc stops a running turn within one second.
10. With the window unfocused, a session that needs the user posts one
   notification and sets the dots.
11. Speed: the app opens to an interactive window in under one second. Typing in a
   shell tab echoes at p95 under 30 ms. A streamed text delta is on screen within
   50 ms of deskd receiving it.

## Not in 0.1.0

- Multiple windows, a settings screen.
- A view of the files a turn changed (edits show inline as diffs), a git worktree
  per tab, quoting a selection into the input box.
- File tree, editor, git UI, worktrees.
- Any board, ticket or orchestration view.
- An agent tab attaching to an agent's earlier session from a list.
- Any API-key, Console, cloud-provider or gateway path, ever.

## Updating deskd

The agents deskd runs are kept current too: once a day, the first time at
start, at a moment the same rule allows (none of the owner's work would be
touched), deskd runs `claude update` for Claude Code and each agent's own
update (Kiro's `kiro-cli update`; an agent's entry names it as `update`). That moment
is when nothing has been at work for a minute. New
sessions start on the new version; running ones are untouched. The versions
before and after are logged; a failed update is tried again the next day. A
binary in the Nix store, or one deskd cannot write, is left to its host and the
log says so.

### Claude Code after its updates

desk depends on what Claude Code says and writes, and none of that is promised. So deskd **checks each
new version once** on each machine, also one that the host installed: a few minutes after its own start, and
when the owner comes back to desk.
The check is a session of deskd's own in `check` in its home: admitted by the gate as any other, with one short
message to the cheapest model, and allowed no tool. The message asks for a word that the session was told just before, as an
agent is told what others have done. It is said behind the second of four messages of a small
conversation that is written for it, so that it shows all that matters most: the sign-in, the first
answer, a turn with its pieces, its end and its cost, the hook that tells of timers and tasks, going back to an earlier
message, the conversation's file with its title, and taking it up again by ID.

- **All as expected:** a line in the log, and on the card of the limits: "Claude Code 2.1.0
  checked 14:03: as expected". Before the first check the card says that there was none.
- **Something is otherwise:** each device tells it once as a notification of the system, and in a line at
  the top of the Mac's window and of the phone's home, with the machine, the version and what is different.
  Dismissed on one device it is dismissed on all. It is gone by itself when a later check is good; a newer deskd
  checks a version again that was found wanting. Sessions go on.
- **It could not run** (no network, a limit, not signed in): that is no finding. It is tried again after an
  hour, and later each time that Claude was asked in vain. When no new version could be checked for a
  day, the line at the top says so, with the reason.
- "Show a trial finding" in the menu of that line on the card shows how one looks, marked as a trial.

What is known of the checks is in `claude-checks.json`. A trial of deskd's own sets `DESK_CHECK_AFTER`, the
seconds after its start.

### deskd itself

On a Mac, the app carries deskd and desk-shells under its signature. At launch it checks
the bundle against the running app's signing requirement before asking the bundled deskd
to install itself. Home Manager uses the same installer and still owns the launch agent,
the machines and the agents' PATH. Only Home Manager sets up a new installation.

The launch agent always runs through the link `~/.local/share/desk/deskd`. The installer
takes over that link even when it leads into the Nix store. It keeps private copies beside
it in `deskds/current` and `deskds/before`. The newer commit time wins. A package without
a stamp counts as the oldest. An equal build that still awaits its health check is checked again.
When a running deskd changes, the replacement has a minute to answer with its build and
keep a subscription open for ten seconds. On failure the link goes back, a hung replacement
is stopped and the app reports the failure. The failed build stays refused.

On NixOS the host alone selects the package. After the link moves, the installer tells
the running deskd (`deskd installed`). It sees where the link leads and restarts itself.
The
two desk-shells look when deskd asks them something, as a newer one does at its start, and give way once
they hold nothing. The
processes of Claude Code, of other agents and of shells are not deskd's and go on,
with their turns, questions and commands.

A turn that deskd's stop cut short carries on: when deskd starts again,
before it answers anyone, each Claude or agent tab whose turn was running is
sent one message saying its turn was cut by a restart and to carry on from
where it stopped, which takes its session up again by ID. That holds for the
owner's own tabs as much as for a program's: an update never cuts a turn, but a
restart they allowed (a switch, a stop) does, and nothing of it
is left for them to take up by hand. A session asked for while deskd is still
reading the sign-in and the agents waits for them; it is never refused for that.

A deskd from before 26 December 2026 does not know that agents are held, and would start others beside
them. So before the way back to one deskd ends them itself and says so in its log, and the older one tells
those whose turns this cut to carry on.

A session of Claude Code's or of another agent belongs to a process of its own, `desk-shells
sessions` on `sessions.sock`, as the shells do to theirs. deskd starts it when it needs
it; on NixOS it is the unit `<deskd's unit>-sessions`, confined exactly as its deskd, and
deskd starts none itself but waits ten seconds for it.

- **A turn goes on while deskd is away**, and a question that waits is there again after the
  restart, once and by the same ID, and takes its answer. Claude Code says which questions wait; one that
  does not say has all of them open that it asked and that nothing has settled, so that none is lost, and
  one that was answered while its tool still runs may be asked again. A turn is told to carry on only when its session ended too, by a logout or a
  fault. While deskd stops it tells nobody that a turn has ended, since none has.
- **What a session says again counts once.** The next deskd is told again all that the session
  said since deskd let go of it. That takes the place of the same part of the conversation
  in Claude Code's file, however much of it the file has, and of what follows from it only what
  still counts is told: the last cost, the last of each limit, one end of a turn.
- **What the file has is let go**, so that the process that holds a session stays small: at the end of
  each turn, and in a long one up to a message that is 20 seconds old. What no file has deskd keeps in
  `ties.json` before: what runs behind, the agents of the turn, since when it runs and what it told at
  its beginning. What those agents have said the next deskd reads from their own files. While
  a question waits nothing from there on is let go. The pieces of a reply that is being written may go
  too, once 32 MiB wait.
- **Another agent is not asked where it is**, since its protocol has no such question. So deskd remembers
  in its database what it cannot hear again: the session, the models, the number of the prompt that runs
  and the lines whose questions have an answer. The next deskd reads that, and hears again all lines since
  the last turn that is over. An item has its ID by the line that made it, so what is told again falls on
  the same item, and the end of a prompt is the answer with its number. An agent that was still starting
  is started again, and a judge reads its question again. After a hard kill, a message of which it is not
  known that it went to the agent is shown as not sent, and a question may be asked again.
- **When a line is lost** or cannot be read, the tab says so and the turn goes on; it is over when the
  session says that it is idle or begins another.
- A message of the owner's has one ID everywhere: in the app, in what Claude Code repeats and in its
  file. That is how one goes back to it.
- Events are numbered from the clock (milliseconds × 1000), so the numbers grow over a restart. deskd keeps
  the last 20,000 or 32 MiB; an app that missed more is told to read everything again.
- The marks of the tabs outlive a restart too: "finished, not seen", and "needs you" where the session is
  there still and says that its question waits. They are kept in the database (`tab_marks`), so a question
  that waits is not told a second time.
- A notification is told once and stands in no state. So an app that comes back says which event it had
  last, and hears the notifications since then too, once: that of a turn that ended while deskd was
  restarting, or while the link was down. After more than ten minutes it asks for none.
- At the start, kept images that no draft, queued message or kept conversation shows are deleted.
- An account that Claude Code does not tell of in full, a new way of signing in or a missing fact, is
  refused: nothing is said to a session before the gate has admitted it, also to one that was held.

### Sessions at rest

A session of the owner's that has had nothing to do for **an hour** gives up its process (about
130 MB). Nothing in the app says so, since nothing is lost: the conversation stays, and the next message,
or looking at the tab, starts it again as it was.

It keeps its process as long as anything but the owner may call it:

- a turn, a queued message or a question that waits;
- a command, a subagent or any other task in the background;
- a timer that it has set itself (a wake-up, a scheduled prompt, a loop), or a goal: they fire only while
  the process runs, and what comes due meanwhile is not made up for;
- another session: one that has once written to another session or heard from one stays, since its
  inbox ends with its process. The same holds for messages of a service.

Claude Code tells of timers and tasks when it finishes a turn, to the hook by which desk also learns the
effort. **What it does not tell keeps the session awake**: after a turn that was interrupted or failed until
one has ended by itself, and in a conversation that somebody else went on with, in a terminal, until it has
had a turn here. deskd remembers what it was told in `ties.json`, with the last message of the conversation
at that time, so that a restart forgets nothing. A session that only knows of others is not among these: who
writes to one at rest for the first time does not find it in their list.

A program's session rests after ten minutes, or at once when it is hidden, as *Labeled sessions* says. An
agent of another maker does not say whether anything may call it, so the owner's tabs of these never rest.

desk.app replaces itself with a newer signed release the same way (molt). It holds
one connection to a push service, which tells it of a release at once and learns no more than
which address listens. When
nothing on the Mac was touched for ten minutes it installs the release and
relaunches, in front if it was in front, behind the other apps if not, and in
full screen if it was. It does not while a message is written and not sent on any
machine, a name is half typed, an app listens to the microphone, or a button of
the mouse is held; and a full-screen desk behind another app waits, since opening
it would take the screen. Until then the sidebar offers "Relaunch to update".
After a tap desk waits at most two minutes for a drag or an unsaved field,
and shows which one. Microphone activity and recent keys only hold automatic updates. An unsent message is no hindrance then: deskd keeps it. All
of this is asked again when the release has been downloaded.

On Android a tap on "A newer desk is out" installs it.

## Search and spend

- The palette finds text in every tab's conversation, the owner's messages and
  the replies, newest first, a few per tab. Choosing one shows the tab and
  brings the message into view.
- deskd knows each Claude tab's share of the weekly limit used this week: it adds
  up the cost Claude Code reports per turn for every tab and splits the limit's
  use so far between them by that cost, so use from outside desk on the same
  account counts toward desk's tabs. The app does not show it.

## Machines

*Settled with the owner on 2026-12-21; being built.*

- **A machine is a deskd.** desk.app connects to every deskd in its list: this
  Mac's over its Unix socket, every other one over island. Once there is more
  than one, the sidebar is one tree, machine → project → tab: each machine a
  folder that folds like a project does (this Mac's deskd remembers which are
  folded), and under it its projects and tabs, which work exactly as on this
  Mac. A machine's row adds a project there (hover "+", or its menu). The
  palette and search span every machine; each machine's usage card shows its
  own account.
- **Transport.** gRPC over HTTP/2 on the machine's island address only. deskd
  serves a connection only from an island peer in its roster, and answers a
  call only with the key of a device that it knows. island says which machine
  calls and nobody on the way reads or changes it; it does not say which program
  or account there, and a machine may run many.
  Nothing listens on any other interface.
- **A key for each device.** A device makes one secret of 32 random bytes
  (`device.key` in desk's own folder, for its account alone; on the phone in the
  app's storage) and never shows it. Its key for a deskd is the HMAC-SHA256 of
  `desk device key 1`, a line break and that deskd's `host:port`, so a deskd that
  is broken into has learnt nothing that another one takes. It comes as
  hexadecimal digits in the header `desk-key` of every call, and a call without a
  known one is refused as `Unauthenticated`. deskd keeps only fingerprints, the
  SHA-256 of a key, by the names of the devices (`services.desk.devices`, in
  DESK_DEVICES): they are no secret. On the device `deskd fingerprint
  <host:port>` prints it, the phone copies it from its Machines screen, and
  `deskd key <host:port>` prints the key for a program without desk's code. A
  device that is let in can do all that desk can, since a shell can. Taking its
  line away shuts it out. The local sockets need no key: the system lets only
  the own account in. While a machine has no list, deskd goes by addresses alone.
- **A machine that cannot be reached** shows "offline since <time>" with its
  tabs as they last were, read only, and desk reconnects by itself; its
  sessions keep running there meanwhile.
- **forge** runs a deskd as a NixOS service, the host that keeps working with
  the laptop shut. With no one at its screen to sign in, it signs in with a
  long-lived subscription token from `claude setup-token`, read from a file and
  never put in a process's arguments; the gate still admits only a first-party
  subscription.
- **The work Mac** runs a deskd for work. Its Claude tabs run on the claude.ai
  subscription until the employer's Kiro seat arrives; then its work runs in
  Kiro agent tabs. Kiro is one of deskd's agents (`kiro-cli acp`, signed in
  with `kiro-cli login`), offered wherever `kiro-cli` is installed.
- **Each machine updates its own deskd** as *Updating deskd* says.
- **One window, this Mac's.** Its split, zoom and focus stay in this Mac's
  deskd, and it holds tabs of any machine side by side: another machine's tab
  sits in it as a leaf `@machine/project/tab`, which deskd keeps without
  knowing anything else about it. Choosing a tab of any machine shows it there
  as a tab of this Mac would show; a tab dragged from any machine splits beside
  a tab of any other; ⌃⇥, ⌘⌥ and the arrows move the focus across them. Each
  machine draws its own tabs, knows which of them are seen and tells its own
  deskd. A pane whose machine cannot be reached says so and keeps its place,
  and the tab comes back by itself; a tab closed on its machine leaves the
  window a few seconds after that machine answers without it.
- **The machine list** is `services.desk.machines` in the home-manager module
  (name → island `host:port`), written to `~/.config/desk/machines.json`; this
  Mac comes first as "This Mac". The active machine is the one whose tab the
  window focuses: new tabs, the tab shortcuts, the palette and the usage card
  are its. A new tab of another machine opens off its own screen there and
  then comes into this Mac's window where it was asked for. The sidebar
  itself, pinned or not and its width, is this Mac's.
- **Who may connect.** forge and this Mac open connections to the work Mac,
  never the reverse: island already forwards a limited device's replies and
  drops anything it starts. Each deskd also keeps its own list of the island
  addresses it serves (`DESK_PEERS`) and refuses any other, besides the keys.
- **Several deskd on one machine.** One machine can run a deskd per person or
  program (NixOS `services.desk.instances.<name>`, beside the machine's own
  `services.desk`): each is the unit `deskd-<name>`, runs as its own account,
  keeps its state and sockets (`deskd.sock`, `deskd-http.sock`) under its own
  home, listens on its own island port and serves only its own peers. Each
  updates itself as any deskd does. On forge the owner's wife has one (`cuca`,
  as cuca's loop account, for her Mac only), so her desk shows her sessions and
  cuca's loop's, and never the owner's; the owner's deskd serves only the owner's Mac.

## Labeled sessions

- **Any program on a machine can open a tab through deskd's API**, with an
  opening message, instructions appended to Claude's system prompt, a model,
  an effort, a permission mode (bypassing permissions included), a working
  folder other than the project's, and **labels**: a small map of text keys and
  values the program chooses.
- **An agent tab opened this way** gets the same. ACP has no system prompt, so
  the instructions lead the first prompt of each new session as a block of
  their own. An agent that takes them on its command line is started with the
  model, the effort and, when permissions are bypassed, its own
  trust-every-tool arguments: Kiro as `kiro-cli acp --model <m> --effort <e>
  --trust-all-tools`, its default agent (an employer's guard, say) left as it
  is. An agent's entry in `agents.json` may name these as `modelFlag`,
  `effortFlag` and `trustArgs`. Kiro reports its model as a session's `models`;
  deskd shows it. Programs in other languages use the API's Connect JSON form
  over HTTP, which deskd's server already speaks beside gRPC.
- desk reads five labels and ignores the rest: `source` (which program opened
  it), `ticket` and `role` (the tab is named "#ticket · role" when it has both),
  `link` (a web address the tab's title opens, a ticket on the board for
  instance) and `hidden` (the tab leaves the sidebar; search still finds it
  and choosing it shows it; ⌘1–9 and the next and previous tab skip it).
- A program's session that has been idle for ten minutes, or at once when it is
  labelled `hidden`, has its process stopped: no turn, no queued message and no
  command of it runs. The conversation stays, and its next message or opening
  its tab starts it again. The owner's own rest later and with more care
  (*Sessions at rest*).
- The program sends to, interrupts, relabels and closes its tabs, and follows
  their turns, through the same API the app uses. desk knows nothing of any
  program that opens tabs: loop is one such program (its own spec says how it
  uses this), and eved or a script could be another.

## Phone (Android)

desk on the owner's Android phone: the same Flutter app, built for Android,
with every machine remote over island. Settled with the owner on 2026-12-21
in place of the iOS build once planned.

A phone's connection often dies without a word: Android sleeps, the network
changes, and the event stream neither ends nor fails. So a link to another
machine is checked while it is up, every 15 seconds with desk in front and
every minute behind, and at once when desk comes back to the front. A check
unanswered for 5 seconds drops the whole connection and dials a new one. After
a reconnect the open tab's conversation is loaded first. The Mac app checks its
links to other machines the same way.

- **What was asked is never lost in silence.** Messages, drafts and all other
  calls wait only for their own kind, so a message goes while a draft has no
  answer. A call that takes longer than 2 seconds has the link checked. A
  message that did not go through is back in the input box. A tab on the phone
  says above the conversation that something failed, takes long, or that its
  machine cannot be reached.
- **No machine of its own.** The phone runs no deskd: this Mac, forge and the
  work Mac are all remote, reached as the Mac reaches forge (HTTP/2 gRPC to
  `host:port` on island). Their list is the phone's own, kept in the app's
  storage and edited in its Machines screen; until changed it is this Mac
  (10.66.0.22:7740), forge (10.66.0.2:7740) and the work Mac
  (10.66.0.41:7740). Each deskd admits the phone's island address in its
  `peers`, and this Mac's deskd listens on island for it.
- **One tab at a time.** The home screen is every tab that needs the owner,
  or is done and not seen yet, one tap from
  opening, then each machine as a card: its projects are folders
  that close and open (which are closed is kept on the phone), and each tab
  inside is an outlined card with the sidebar's marks (working, how much
  runs), hidden tabs left out. A tab opens full screen, edge to edge with
  no frame: a Claude or agent tab's conversation with its questions, queue,
  composer, interrupt, model and effort; a shell with the on-screen keyboard.
  The keyboard pushes the screen up, so the focused field stays above it. No
  splits; back returns to the tree.
- **Apple's emoji.** The phone draws emoji as the Mac does, from the Mac's
  own Apple Color Emoji, which never ships in the app: a Mac's deskd makes a
  copy of the system font (one face, its 96 px bitmaps, a fifth of the file)
  on the first ask and serves it at `/emoji/apple.ttf` on its HTTP/1.1 port to
  its peers alone. The phone fetches it once from the first machine that
  serves it, in the background and carrying on a cut download, keeps it in
  its own files and loads it; until then the system's emoji are shown.
- **New projects and tabs from the phone.** + on a machine's card adds a
  project there by its folder path on that machine; + on a project folder
  opens a new tab in it (Claude, any agent that machine's deskd offers, or a
  shell), off the Mac's screen, and shows it full screen once the machine
  lists it.
- **Limits on each machine's card:** the same windows the Mac's sidebar card
  shows (the weekly limit with its percent and reset, and any model's own),
  read from that machine's deskd. Machines on one Claude account show the
  same numbers; a machine whose agent reports no limits (the work Mac on
  Kiro) shows none, never 0%.
- **No keyboard hints.** The phone has no shortcuts, so it shows no ⌘, ⌥, ⌃
  or Esc anywhere: tooltips name the action alone, the composer says
  "Message" beside its send and stop buttons, and a queued message offers
  "Steer now". One switch, set where the form is chosen, says so.
- **Read is read.** A tab open on the phone, with desk in front, is seen: a turn
  that finished in it stops showing as unseen on every device. The phone moves
  no machine's window and says nothing else about what is on screen.
- **The keyboard comes up for the input box alone.** A tap on the conversation
  leaves it down. Claude Code's suggested next prompt is taken with the ✓ beside
  the input box, there being no Tab key.
- **Notifications.** A foreground service watches the machines, whether the window
  is open, behind or closed. It runs Dart of its own (`watch` in `main.dart`),
  which holds a connection to each machine's deskd and nothing else of it, and it
  alone notifies; the window never does. A tab that starts needing the owner
  notifies once, and a tap opens it. What already waited when the owner opened
  desk stays quiet. A finding about Claude Code on any machine is told too, also
  when it stood already, once for each phone. The service starts when desk is
  opened, and starts again by itself after an update and after a restart of the
  phone. Which tabs were told of is kept in a file, so that one that began to wait
  meanwhile is told then; the alerts that the owner had not looked at, which Android
  takes away with an update, stand there again without a sound. Stop in the
  service's quiet notification turns it off until desk is opened again; ended in
  Android's list of running apps it is back when the phone has restarted. No push
  service, so a phone that has stopped desk hears nothing until then.
- **Updates.** CI builds the APK in Nix, without a key, and whenever the
  app changed signs it with the release key from the repository's secrets and
  replaces the GitHub release `android` with it (`nix run .#android`). Its build
  number is the commit time. `nix run .#publish-update`, on the Mac that has the
  keys, signs that APK and the Mac app as updates, puts them into the release
  `updates`, apart from `android`, where the CI removes what is not its own, and
  tells the push service. The window and the service listen there, and they
  install nothing that both keys did not sign (molt). From Android 12 on nobody is
  asked: the release is downloaded at once and goes in when desk is not in front and
  nothing in its window would be cut off, which is a message that is not sent, a
  name half typed, the photo picker, and whatever is on its way to a machine. The
  window says so to the service, since either may be the one that installs. Android
  asks once whether desk may install apps, and before 12 each time.
  A desk from before the push service looks into the release every half hour, so the
  signed documents go on being put there.
- **Terminal engine.** On the Mac libghostty is compiled from Ghostty's
  source; the Android build takes libghostty's own release binary for arm64,
  which its build hook checks against the SHA-256 the package pins.
