# Every kind of thing that Claude Code says in a turn.

start
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"codex","name":"Codex","signIn":"codex login"},{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"mate","name":"Agent mate","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"},{"id":"command","name":"Agent command","available":true,"signIn":"agent login"}]}
Workspace/AddProject project=projectId {"folder":"$work"}
  = {"projectId":"$project"}
  workspace.projects = [{"id":"$project","folder":"$work","name":"work","attention":"ATTENTION_NONE","folding":"FOLDING_AUTO"}]
Tabs/Open a=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$a"}
  $a = {"tabId":"$a","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$a"
  workspace.projects[$project].tabs = [{"id":"$a","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}]
  workspace.window.focusedTab = "$a"
  workspace.window.root = {"leaf":"$a"}
Claude/Send until=a:waiting {"tabId":"$a","text":"make a file","priority":"PRIORITY_NEXT"}
  $a item id 4 = {"id":"id 4","at":"<time>","userText":"make a file"}
  $a item t3 = {"id":"t3","at":"<time>","toolCall":{"toolUseId":"t3","name":"Bash","summary":"touch made.txt","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}"}}
  $a item id 6 = {"id":"id 6","at":"<time>","permission":{"requestId":"id 6","toolName":"Bash","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}","summary":"touch made.txt"}}
  $a notify {"tabId":"$a","title":"Claude","body":"Claude needs you in work"}
  $a.context = {"usedTokens":"1234","maxTokens":"200000"}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"Bash","toolSummary":"touch made.txt","runningTools":1,"toolStartedAt":"<time>"}
  $a.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $a.sessionId = "id 5"
  $a.slashCommands = ["compact","cost"]
  $a.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].tabs[$a].sessionId = "id 5"
  workspace.projects[$project].waiting = 1
Claude/Answer until=a:idle {"tabId":"$a","requestId":"$question","deny":{"message":"Not that one"}}
  $a item id 6.permission.answered = true
  $a item t3.toolCall.done = true
  $a item t3.toolCall.isError = true
  $a item t3.toolCall.result = "Not that one"
  $a item worked:id 4 = {"id":"worked:id 4","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"Claude","body":"Claude finished in work"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  $a.weekShare = 0.4
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].name = "make a file"
  workspace.projects[$project].waiting is gone
Claude/Send until=a:idle {"tabId":"$a","text":"never mind","priority":"PRIORITY_NEXT"}
  $a item id 7 = {"id":"id 7","at":"<time>","userText":"never mind"}
  $a item t5 = {"id":"t5","at":"<time>","toolCall":{"toolUseId":"t5","name":"Bash","summary":"make","inputJson":"{\n  \"command\": \"make\"\n}"}}
  $a item id 8 = {"id":"id 8","at":"<time>","permission":{"requestId":"id 8","toolName":"Bash","inputJson":"{\n  \"command\": \"make\"\n}","summary":"make"}}
  $a notify {"tabId":"$a","title":"make a file","body":"Claude needs you in work"}
  $a item id 8.permission.answered = true
  $a item t5.toolCall.done = true
  $a item t5.toolCall.result = "stopped"
  $a item m12#0 = {"id":"m12#0","at":"<time>","assistantText":"Never mind."}
  $a item worked:id 7 = {"id":"worked:id 7","at":"<time>","workedMs":"<a while>"}
Claude/Answer {"tabId":"$a","requestId":"$question","allow":{}}
  ! not_found: That request is no longer waiting
Claude/Send until=a:waiting {"tabId":"$a","text":"make a plan","priority":"PRIORITY_NEXT"}
  $a item id 9 = {"id":"id 9","at":"<time>","userText":"make a plan"}
  $a item t6 = {"id":"t6","at":"<time>","toolCall":{"toolUseId":"t6","name":"ExitPlanMode","summary":"# First","inputJson":"{\n  \"plan\": \"# First\\n\\nThen second\"\n}"}}
  $a item id 10 = {"id":"id 10","at":"<time>","plan":{"requestId":"id 10","plan":"# First\n\nThen second"}}
  $a notify {"tabId":"$a","title":"make a file","body":"Claude needs you in work"}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"ExitPlanMode","toolSummary":"# First","runningTools":1,"toolStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].waiting = 1
Claude/Answer until=a:idle {"tabId":"$a","requestId":"$question","allow":{}}
  $a item id 10.plan.answered = true
  $a item id 10.plan.approved = true
  $a item t6.toolCall.done = true
  $a item t6.toolCall.result = "go on"
  $a item m14#0 = {"id":"m14#0","at":"<time>","assistantText":"I begin."}
  $a item worked:id 9 = {"id":"worked:id 9","at":"<time>","workedMs":"<a while>"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].waiting is gone
Claude/Send until=a:waiting {"tabId":"$a","text":"make a plan","priority":"PRIORITY_NEXT"}
  $a item id 11 = {"id":"id 11","at":"<time>","userText":"make a plan"}
  $a item t6.toolCall.done is gone
  $a item t6.toolCall.result is gone
  $a item id 12 = {"id":"id 12","at":"<time>","plan":{"requestId":"id 12","plan":"# First\n\nThen second"}}
  $a notify {"tabId":"$a","title":"make a file","body":"Claude needs you in work"}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"ExitPlanMode","toolSummary":"# First","runningTools":1,"toolStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].waiting = 1
Claude/Interrupt until=a:idle {"tabId":"$a"}
  $a item id 12.plan.answered = true
  $a item id 13 = {"id":"id 13","at":"<time>","interrupted":"Interrupted by the owner."}
  $a item id 11 line 1 = {"id":"id 11 line 1","at":"<time>","notice":"The turn ended with error during execution."}
  $a item worked:id 11 = {"id":"worked:id 11","at":"<time>","workedMs":"<a while>"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].waiting is gone
Claude/Send until=a:idle {"tabId":"$a","text":"run behind","priority":"PRIORITY_NEXT"}
  $a item id 14 = {"id":"id 14","at":"<time>","userText":"run behind"}
  $a item t7 = {"id":"t7","at":"<time>","toolCall":{"toolUseId":"t7","name":"Bash","summary":"serve --port 1","inputJson":"{\n  \"command\": \"serve --port 1\",\n  \"description\": \"Serves\",\n  \"run_in_background\": true\n}"}}
  $a item t7.toolCall.done = true
  $a item t7.toolCall.result = "Command running in background with ID: b1"
  $a item m16#0 = {"id":"m16#0","at":"<time>","assistantText":"It serves."}
  $a item worked:id 14 = {"id":"worked:id 14","at":"<time>","workedMs":"<a while>"}
  $a.background = [{"id":"b1","kind":"local_bash","description":"Serves"}]
  $a.runs = [{"id":"b1","toolUseId":"t7","kind":"RUN_KIND_SHELL","description":"Serves","command":"serve --port 1","background":true,"status":"RUN_STATUS_RUNNING","startedAt":"<time>","hasOutput":true}]
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
Claude/ReadRunOutput {"tabId":"$a","runId":"b1"}
  = {"text":"serving\non 1\n"}
Tabs/Close {"tabId":"none"}
  ! not_found: No such tab
Claude/StopRun {"tabId":"$a","runId":"b1"}
Claude/Send until=a:idle {"tabId":"$a","text":"it has ended","priority":"PRIORITY_NEXT"}
  $a item id 15 = {"id":"id 15","at":"<time>","userText":"it has ended"}
  $a item id 16 = {"id":"id 16","at":"<time>","claudeNotice":{"summary":"Serves ended"}}
  $a item m17#0 = {"id":"m17#0","at":"<time>","assistantText":"It ended."}
  $a item worked:id 15 = {"id":"worked:id 15","at":"<time>","workedMs":"<a while>"}
  $a.background is gone
  $a.runs[b1].endedAt = "<time>"
  $a.runs[b1].status = "RUN_STATUS_COMPLETED"
  $a.runs[b1].summary = "Serves ended"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].working is gone
Claude/Send until=a:idle {"tabId":"$a","text":"ask another","priority":"PRIORITY_NEXT"}
  $a item id 17 = {"id":"id 17","at":"<time>","userText":"ask another"}
  $a item t8 = {"id":"t8","at":"<time>","toolCall":{"toolUseId":"t8","name":"Agent","summary":"Counts files","inputJson":"{\n  \"description\": \"Counts files\",\n  \"prompt\": \"Count the files\",\n  \"subagent_type\": \"general-purpose\"\n}"}}
  $a item t9 = {"id":"t9","parentToolUseId":"t8","at":"<time>","toolCall":{"toolUseId":"t9","name":"Bash","summary":"ls | wc -l","inputJson":"{\n  \"command\": \"ls | wc -l\"\n}"}}
  $a item t9.toolCall.done = true
  $a item t9.toolCall.result = "3"
  $a item s2#0 = {"id":"s2#0","parentToolUseId":"t8","at":"<time>","assistantText":"There are 3."}
  $a item id 18 = {"id":"id 18","at":"<time>","claudeNotice":{"summary":"Counts files"}}
  $a item t8.toolCall.agent = {"toolUses":1,"tokens":"1000","durationMs":"9"}
  $a item t8.toolCall.done = true
  $a item t8.toolCall.result = "There are 3."
  $a item m19#0 = {"id":"m19#0","at":"<time>","assistantText":"Three files."}
  $a item worked:id 17 = {"id":"worked:id 17","at":"<time>","workedMs":"<a while>"}
  $a.runs = ["a1"]
  $a.runs[a1] = {"id":"a1","toolUseId":"t8","kind":"RUN_KIND_AGENT","description":"Counts files","agentType":"general-purpose","status":"RUN_STATUS_COMPLETED","startedAt":"<time>","endedAt":"<time>","tokens":"1000","toolUses":1,"lastTool":"Bash","lastSummary":"ls | wc -l","summary":"Counts files"}
Claude/Send until=a:idle {"tabId":"$a","text":"edit it","priority":"PRIORITY_NEXT"}
  $a item id 19 = {"id":"id 19","at":"<time>","userText":"edit it"}
  $a item t10 = {"id":"t10","at":"<time>","toolCall":{"toolUseId":"t10","name":"Edit","summary":"/work/a.txt","inputJson":"{\n  \"file_path\": \"/work/a.txt\",\n  \"old_string\": \"one\",\n  \"new_string\": \"two\"\n}","diff":"--- /work/a.txt\n+++ /work/a.txt\n@@\n-one\n+two"}}
  $a item t10.toolCall.diff = "--- /work/a.txt\n+++ /work/a.txt\n@@ -1,1 +1,1 @@\n-one\n+two"
  $a item t10.toolCall.done = true
  $a item t10.toolCall.result = "The file was changed."
  $a item t11 = {"id":"t11","at":"<time>","toolCall":{"toolUseId":"t11","name":"Bash","summary":"false","inputJson":"{\n  \"command\": \"false\"\n}"}}
  $a item t11.toolCall.done = true
  $a item t11.toolCall.isError = true
  $a item t11.toolCall.result = "Exit code 1"
  $a item m29#0 = {"id":"m29#0","at":"<time>","assistantText":"Edited."}
  $a item worked:id 19 = {"id":"worked:id 19","at":"<time>","workedMs":"<a while>"}
  $a.runs is gone
Claude/Send until=a:idle {"tabId":"$a","text":"make it short","priority":"PRIORITY_NEXT"}
  $a item id 20 = {"id":"id 20","at":"<time>","userText":"make it short"}
  $a item id 21 = {"id":"id 21","at":"<time>","compaction":"Compacted (manual, 5000 tokens before)"}
  $a item m22#0 = {"id":"m22#0","at":"<time>","assistantText":"Shorter now."}
  $a item worked:id 20 = {"id":"worked:id 20","at":"<time>","workedMs":"<a while>"}
Claude/Send until=a:idle {"tabId":"$a","text":"try again","priority":"PRIORITY_NEXT"}
  $a item id 22 = {"id":"id 22","at":"<time>","userText":"try again"}
  $a item m23#0 = {"id":"m23#0","at":"<time>","thinking":"Hm."}
  $a item m23#1 = {"id":"m23#1","at":"<time>","assistantText":"Now it works."}
  $a item worked:id 22 = {"id":"worked:id 22","at":"<time>","workedMs":"<a while>"}
  $a.suggestion = "and the tests?"
Claude/Send until=a:idle {"tabId":"$a","text":"say more","priority":"PRIORITY_NEXT"}
  $a item id 23 = {"id":"id 23","at":"<time>","userText":"say more"}
  $a item id 23 line 1 = {"id":"id 23 line 1","at":"<time>","notice":"Total cost: $0.50"}
  $a item id 23 line 2 = {"id":"id 23 line 2","at":"<time>","notice":"Something to know"}
  $a item m24#0 = {"id":"m24#0","at":"<time>","assistantText":"Said."}
  $a item worked:id 23 = {"id":"worked:id 23","at":"<time>","workedMs":"<a while>"}
  $a.slashCommands = ["deploy"]
  $a.suggestion is gone
Claude/Send until=a:idle {"tabId":"$a","text":"fail this","priority":"PRIORITY_NEXT"}
  $a item id 24 = {"id":"id 24","at":"<time>","userText":"fail this"}
  $a item m25#0 = {"id":"m25#0","at":"<time>","assistantText":"API Error: 500"}
  $a item id 24 line 1 = {"id":"id 24 line 1","at":"<time>","notice":"API Error: 500"}
  $a item worked:id 24 = {"id":"worked:id 24","at":"<time>","workedMs":"<a while>"}
  $a.slashCommands = ["compact","cost"]
  $a.weekShare = 0.39999999999999997
Claude/Send until=a:idle {"tabId":"$a","text":"too many","priority":"PRIORITY_NEXT"}
  $a item id 25 = {"id":"id 25","at":"<time>","userText":"too many"}
  $a item id 25 line 1 = {"id":"id 25 line 1","at":"<time>","notice":"The turn ended with error max turns: Reached 5 turns"}
  $a item worked:id 25 = {"id":"worked:id 25","at":"<time>","workedMs":"<a while>"}
  $a.weekShare = 0.4
Claude/Send until=a:idle {"tabId":"$a","text":"on another","priority":"PRIORITY_NEXT"}
  $a item id 26 = {"id":"id 26","at":"<time>","userText":"on another"}
  $a item m34#0 = {"id":"m34#0","at":"<time>","assistantText":"Another one."}
  $a item worked:id 26 = {"id":"worked:id 26","at":"<time>","workedMs":"<a while>"}
  $a.weekShare = 0.39999999999999997

# A session that ends, and an app that comes back.
mark
Claude/Send until=a:idle {"tabId":"$a","text":"end now","priority":"PRIORITY_NEXT"}
  $a item id 27 = {"id":"id 27","at":"<time>","userText":"end now"}
  $a item m20#0 = {"id":"m20#0","at":"<time>","assistantText":"I go."}
  $a item id 27 line 1 = {"id":"id 27 line 1","at":"<time>","interrupted":"The session stopped during this turn."}
Claude/Send until=a:idle {"tabId":"$a","text":"hello","priority":"PRIORITY_NEXT"}
  $a item id 28 = {"id":"id 28","at":"<time>","userText":"hello"}
  $a item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $a item m1#0 goes on: "Good morning"
  $a item worked:id 28 = {"id":"worked:id 28","at":"<time>","workedMs":"<a while>"}
Claude/Send until=a:idle {"tabId":"$a","text":"break now","priority":"PRIORITY_NEXT"}
  $a item id 29 = {"id":"id 29","at":"<time>","userText":"break now"}
  $a item m21#0 = {"id":"m21#0","at":"<time>","assistantText":"I break."}
  $a item id 29 line 1 = {"id":"id 29 line 1","at":"<time>","interrupted":"The session stopped during this turn."}
catch-up
  all since the mark, as it was told
forget
  resync
Claude/Send until=a:idle {"tabId":"$a","text":"hello","priority":"PRIORITY_NEXT"}
  $a item id 30 = {"id":"id 30","at":"<time>","userText":"hello"}
  $a item m1#0.assistantText = ""
  $a item m1#0 goes on: "Good morning"
  $a item m1#1 = {"id":"m1#1","at":"<time>","assistantText":"Good morning"}
  $a item worked:id 30 = {"id":"worked:id 30","at":"<time>","workedMs":"<a while>"}
Claude/Send until=a:failed {"tabId":"$a","text":"not signed in","priority":"PRIORITY_NEXT"}
  $a item id 31 = {"id":"id 31","at":"<time>","userText":"not signed in"}
  $a item id 31 line 1 = {"id":"id 31 line 1","at":"<time>","interrupted":"The session stopped during this turn."}
  $a.failure = "Claude Code could not sign in (authentication_failed). Sign in again."
  $a.turn = "TURN_STATE_FAILED"
Claude/Send until=a:idle {"tabId":"$a","text":"hello","priority":"PRIORITY_NEXT"}
  $a item id 32 = {"id":"id 32","at":"<time>","userText":"hello"}
  $a item m1#0.assistantText = ""
  $a item m1#0 goes on: "Good morning"
  $a item m1#2 = {"id":"m1#2","at":"<time>","assistantText":"Good morning"}
  $a item worked:id 32 = {"id":"worked:id 32","at":"<time>","workedMs":"<a while>"}
  $a.failure is gone
  $a.turn = "TURN_STATE_IDLE"
Claude/SetModel {"tabId":"$a","model":"opus"}
  $a.model = "opus"
Claude/Send until=a:working {"tabId":"$a","text":"take long","priority":"PRIORITY_NEXT"}
  $a item id 33 = {"id":"id 33","at":"<time>","userText":"take long"}
  $a item m9#0 = {"id":"m9#0","at":"<time>","assistantText":"This takes a while."}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $a.model = "claude-opus-5-6"
  $a.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
Claude/SetModel {"tabId":"$a","model":"sonnet"}
  $a.model = "sonnet"
Claude/SetPermissionMode {"tabId":"$a","mode":"acceptEdits"}
  $a.permissionMode = "acceptEdits"
Claude/SetEffort {"tabId":"$a","effort":"max"}
  $a.effort = "max"
Claude/Send {"tabId":"$a","text":"at once","priority":"PRIORITY_NOW"}
  $a item id 34 = {"id":"id 34","at":"<time>","userText":"at once"}
Claude/Rewind {"tabId":"$a","itemId":"none"}
  ! failed_precondition: Claude is working: stop it first, then go back
Tabs/Close {"tabId":"$a","duringTurnConfirmed":true}
  $a item id 35 = {"id":"id 35","at":"<time>","interrupted":"The tab was closed during this turn."}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_NONE"
  workspace.projects[$project].focusedTab is gone
  workspace.projects[$project].tabs is gone
  workspace.projects[$project].working is gone
  workspace.window.focusedTab is gone
  workspace.window.root is gone
