# Any calls in any order, drawn by lot, also those that make no sense.

start
  resync {}
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"},{"id":"command","name":"Agent command","available":true,"signIn":"agent login"}]}
Workspace/AddProject project=projectId {"folder":"$work"}
  = {"projectId":"$project"}
  workspace.projects = [{"id":"$project","folder":"$work","name":"work","attention":"ATTENTION_NONE","folding":"FOLDING_AUTO"}]
Workspace/HideProject {"projectId":"$project"}
Workspace/MarkSeen {"tabIds":["none"]}
Tabs/Open t2=tabId {"projectId":"$project","newClaude":{},"placement":{"offscreen":{}},"prompt":"hello"}
  = {"tabId":"$t2"}
  $t2 item id 4 = {"id":"id 4","at":"<time>","userText":"hello"}
  $t2 item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $t2 item m1#0 goes on: "Good morning"
  $t2 item worked:id 4 = {"id":"worked:id 4","at":"<time>","workedMs":"<a while>"}
  $t2 notify {"tabId":"$t2","title":"Claude","body":"Claude finished in work"}
  $t2 = {"tabId":"$t2","sessionId":"id 5","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","context":{"usedTokens":"1234","maxTokens":"200000"},"mcpServers":[{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}],"draft":{},"slashCommands":["compact","cost"],"weekShare":0.4}
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].focusedTab = "$t2"
  workspace.projects[$project].tabs = [{"id":"$t2","projectId":"$project","name":"hello","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_UNSEEN","attentionSince":"<time>","sessionId":"id 5","activity":"ACTIVITY_IDLE"}]
Tabs/Open t3=tabId {"projectId":"$project","newClaude":{},"placement":{"beside":{"tabId":"none","edge":"EDGE_RIGHT"}},"permissionMode":"plan"}
  ! not_found: No such tab to split beside
Claude/Send queued=queuedId {"tabId":"$t2","text":"say more","priority":"PRIORITY_NEXT"}
  $t2 item id 6 = {"id":"id 6","at":"<time>","userText":"say more"}
  $t2 item id 6 line 1 = {"id":"id 6 line 1","at":"<time>","notice":"Total cost: $0.50"}
  $t2 item id 6 line 2 = {"id":"id 6 line 2","at":"<time>","notice":"Something to know"}
  $t2 item m24#0 = {"id":"m24#0","at":"<time>","assistantText":"Said."}
  $t2 item worked:id 6 = {"id":"worked:id 6","at":"<time>","workedMs":"<a while>"}
  $t2.slashCommands = ["deploy"]
Tabs/Hide {"tabId":"$t3"}
  ! not_found: No such tab
Tabs/Open t6=tabId {"projectId":"$project","newClaude":{},"placement":{"offscreen":{}},"permissionMode":"plan"}
  = {"tabId":"$t6"}
  $t6 = {"tabId":"$t6","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"plan","draft":{}}
  workspace.projects[$project].tabs = ["$t2","$t6"]
  workspace.projects[$project].tabs[$t6] = {"id":"$t6","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
Claude/SetEffort {"tabId":"$t3","effort":"odd"}
  ! not_found: Not a Claude tab
Tabs/Close {"tabId":"none","duringTurnConfirmed":false}
  ! not_found: No such tab
Claude/Send queued=queuedId {"tabId":"$t2","text":"tell the others","priority":"PRIORITY_NEXT"}
  $t2 item id 8 = {"id":"id 8","at":"<time>","userText":"tell the others"}
  $t2 item t14 = {"id":"t14","at":"<time>","toolCall":{"toolUseId":"t14","name":"SendMessage","summary":"api-worker","inputJson":"{\n  \"to\": \"api-worker\",\n  \"message\": \"It is done\"\n}"}}
  $t2 item t14.toolCall.done = true
  $t2 item t14.toolCall.result = "Sent"
  $t2 item m40#0 = {"id":"m40#0","at":"<time>","assistantText":"Told."}
  $t2 item worked:id 8 = {"id":"worked:id 8","at":"<time>","workedMs":"<a while>"}
  $t2.slashCommands = ["compact","cost"]
Tabs/SetLabels {"tabId":"$t6","labels":{"hidden":"yes"}}
  workspace.projects[$project].tabs[$t6].labels = {"hidden":"yes"}
mark
Shell/Read {"tabId":"$t3"}
  ! not_found: No shell is running in that tab
Claude/Answer {"tabId":"$t2","requestId":"$question","deny":{"message":"No"}}
  ! not_found: That request is no longer waiting
Tabs/SplitInto {"tabId":"$t6","targetTabId":"$t2","edge":"EDGE_RIGHT"}
  workspace.projects[$project].focusedTab = "$t6"
  workspace.window.focusedTab = "$t6"
  workspace.window.root = {"branch":{"id":"id 9","axis":"AXIS_ROW","ratio":0.5,"first":{"leaf":"$t2"},"second":{"leaf":"$t6"}}}
Claude/History {"tabId":"$t2"}
  = {"items":["id 4 as told","m1#0 as told","worked:id 4 as told","id 6 as told","id 6 line 1 as told","id 6 line 2 as told","m24#0 as told","worked:id 6 as told","id 8 as told","t14 as told","m40#0 as told","worked:id 8 as told"],"state":"as told"}
Claude/Answer {"tabId":"$t6","requestId":"$question","allow":{}}
  ! not_found: That request is no longer waiting
Claude/Send queued=queuedId {"tabId":"$t2","text":"look around","priority":"PRIORITY_NEXT"}
  $t2 item id 10 = {"id":"id 10","at":"<time>","userText":"look around"}
  $t2 item m2#0 = {"id":"m2#0","at":"<time>","assistantText":"I look."}
  $t2 item t1 = {"id":"t1","at":"<time>","toolCall":{"toolUseId":"t1","name":"Read","summary":"/work/a.txt","inputJson":"{\n  \"file_path\": \"/work/a.txt\"\n}"}}
  $t2 item t1.toolCall.done = true
  $t2 item t1.toolCall.result = "1\tfirst line"
  $t2 item t2 = {"id":"t2","at":"<time>","toolCall":{"toolUseId":"t2","name":"TodoWrite","inputJson":"{\n  \"todos\": [\n    {\n      \"content\": \"Read\",\n      \"status\": \"completed\",\n      \"activeForm\": \"Reading\"\n    },\n    {\n      \"content\": \"Write\",\n      \"status\": \"in_progress\",\n      \"activeForm\": \"Writing\"\n    }\n  ]\n}"}}
  $t2 item t2.toolCall.done = true
  $t2 item t2.toolCall.result = "ok"
  $t2 item m4#0 = {"id":"m4#0","at":"<time>","assistantText":"Done looking."}
  $t2 item worked:id 10 = {"id":"worked:id 10","at":"<time>","workedMs":"<a while>"}
  $t2.tasks = [{"content":"Read","status":"TASK_STATUS_COMPLETED","activeForm":"Reading"},{"content":"Write","status":"TASK_STATUS_IN_PROGRESS","activeForm":"Writing"}]
Workspace/ShowNextNeedingYou
  = {"tabId":"$t2"}
  workspace.projects[$project].focusedTab = "$t2"
  workspace.window.focusedTab = "$t2"
Claude/Send queued=queuedId {"tabId":"none","text":"ask me","priority":"PRIORITY_NOW"}
  ! not_found: Not a Claude tab
Tabs/Close {"tabId":"$t6","duringTurnConfirmed":true}
  workspace.projects[$project].tabs = ["$t2"]
  workspace.window.root.branch is gone
  workspace.window.root.leaf = "$t2"
Claude/Send queued=queuedId {"tabId":"$t2","text":"fail this","priority":"PRIORITY_NOW"}
  $t2 item id 11 = {"id":"id 11","at":"<time>","userText":"fail this"}
  $t2 item m25#0 = {"id":"m25#0","at":"<time>","assistantText":"API Error: 500"}
  $t2 item id 11 line 1 = {"id":"id 11 line 1","at":"<time>","notice":"API Error: 500"}
  $t2 item worked:id 11 = {"id":"worked:id 11","at":"<time>","workedMs":"<a while>"}
  $t2.weekShare = 0.39999999999999997
Claude/SaveDraft {"tabId":"none","draft":{"text":""}}
  ! not_found: Not a Claude tab
mark
Claude/Send queued=queuedId {"tabId":"$t2","text":"break now","priority":"PRIORITY_NEXT"}
  $t2 item id 12 = {"id":"id 12","at":"<time>","userText":"break now"}
  $t2 item m21#0 = {"id":"m21#0","at":"<time>","assistantText":"I break."}
  $t2 item id 12 line 1 = {"id":"id 12 line 1","at":"<time>","interrupted":"The session stopped during this turn."}
Tabs/Open t25=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}},"prompt":"hello"}
  = {"tabId":"$t25"}
  $t25 item id 14 = {"id":"id 14","at":"<time>","userText":"hello"}
  $t25 item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $t25 item m1#0 goes on: "Good morning"
  $t25 item worked:id 14 = {"id":"worked:id 14","at":"<time>","workedMs":"<a while>"}
  $t25 notify {"tabId":"$t25","title":"Claude","body":"Claude finished in work"}
  $t2.weekShare = 0.2333333333333333
  $t25 = {"tabId":"$t25","sessionId":"id 15","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","context":{"usedTokens":"1234","maxTokens":"200000"},"mcpServers":[{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}],"draft":{},"slashCommands":["compact","cost"],"weekShare":0.16666666666666669}
  workspace.projects[$project].focusedTab = "$t25"
  workspace.projects[$project].tabs = ["$t2","$t25"]
  workspace.projects[$project].tabs[$t25] = {"id":"$t25","projectId":"$project","name":"hello","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_UNSEEN","attentionSince":"<time>","sessionId":"id 15","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$t25"
  workspace.window.root.leaf = "$t25"
Claude/Send queued=queuedId {"tabId":"$t25","text":"make it short","priority":"PRIORITY_NEXT"}
  $t25 item id 16 = {"id":"id 16","at":"<time>","userText":"make it short"}
  $t25 item id 17 = {"id":"id 17","at":"<time>","compaction":"Compacted (manual, 5000 tokens before)"}
  $t25 item m22#0 = {"id":"m22#0","at":"<time>","assistantText":"Shorter now."}
  $t25 item worked:id 16 = {"id":"worked:id 16","at":"<time>","workedMs":"<a while>"}
Tabs/Unsplit {"tabId":"$t3"}
  ! not_found: No such tab
Claude/DropQueued {"tabId":"$t3","queuedId":"$queued"}
  ! not_found: Not a Claude tab
Tabs/Focus {"tabId":"$t3"}
  ! not_found: No such tab
Tabs/Open t30=tabId {"projectId":"$project","newClaude":{},"placement":{"beside":{"tabId":"$t6","edge":"EDGE_BELOW"}},"labels":{"source":"board","hidden":""}}
  ! not_found: No such tab to split beside
Claude/Answer {"tabId":"none","requestId":"$question","allow":{}}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"$t25","text":"ask me","priority":"PRIORITY_NOW"}
  $t25 item id 18 = {"id":"id 18","at":"<time>","userText":"ask me"}
  $t25 item t4 = {"id":"t4","at":"<time>","toolCall":{"toolUseId":"t4","name":"AskUserQuestion","inputJson":"{\n  \"questions\": [\n    {\n      \"question\": \"Which colour?\",\n      \"header\": \"Colour\",\n      \"multiSelect\": false,\n      \"options\": [\n        {\n          \"label\": \"Red\",\n          \"description\": \"warm\"\n        },\n        {\n          \"label\": \"Blue\",\n          \"description\": \"cold\"\n        }\n      ]\n    }\n  ]\n}"}}
  $t25 item id 19 = {"id":"id 19","at":"<time>","question":{"requestId":"id 19","questions":[{"header":"Colour","question":"Which colour?","options":[{"label":"Red","description":"warm"},{"label":"Blue","description":"cold"}]}]}}
  $t25 notify {"tabId":"$t25","title":"hello","body":"Claude needs you in work"}
  $t25.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"AskUserQuestion","runningTools":1,"toolStartedAt":"<time>"}
  $t25.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$t25].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$t25].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].waiting = 1
Claude/Answer {"tabId":"$t2","requestId":"$question","allow":{}}
  ! not_found: That request is no longer waiting
Claude/Answer {"tabId":"$t3","requestId":"$question","answers":{"answers":{"Which colour?":"Red"}}}
  ! not_found: Not a Claude tab
Workspace/ShowNextNeedingYou
  = {"tabId":"$t25"}
Claude/Interrupt {"tabId":"none"}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"$t6","text":"it has ended","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Workspace/ReportView {"windowFocused":true,"shownTabIds":["$t2","$t2"]}
  workspace.projects[$project].tabs[$t2].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$t2].attentionSince is gone
Workspace/ShowNextNeedingYou
  = {"tabId":"$t25"}
Claude/DropQueued {"tabId":"$t3","queuedId":"$queued"}
  ! not_found: Not a Claude tab
Claude/SetPermissionMode {"tabId":"$t3","mode":"plan"}
  ! not_found: Not a Claude tab
Workspace/ShowNextNeedingYou
  = {"tabId":"$t25"}
Claude/Answer {"tabId":"none","requestId":"$question","allow":{}}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"$t3","text":"it has ended","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"none","text":"hello","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"none","text":"take long","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Claude/Answer {"tabId":"$t30","requestId":"$question","deny":{"message":"No"}}
  ! not_found: Not a Claude tab
Claude/Answer {"tabId":"$t30","requestId":"$question","allow":{}}
  ! not_found: Not a Claude tab
Claude/Answer {"tabId":"none","requestId":"$question","deny":{"message":"No"}}
  ! not_found: Not a Claude tab
mark
mark
Claude/Answer {"tabId":"$t25","requestId":"$question","deny":{"message":"No"}}
  $t25 item id 19.question.answered = true
  $t25 item t4.toolCall.done = true
  $t25 item t4.toolCall.isError = true
  $t25 item t4.toolCall.result = "No"
  $t25 item worked:id 18 = {"id":"worked:id 18","at":"<time>","workedMs":"<a while>"}
  $t25.liveness is gone
  $t25.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$t25].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$t25].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].waiting is gone
Claude/SetEffort {"tabId":"$t6","effort":"odd"}
  ! not_found: Not a Claude tab
mark
catch-up
  all since the mark, as it was told
Claude/History {"tabId":"none"}
  ! not_found: Not a Claude tab
Tabs/Rename {"tabId":"none","name":""}
  ! not_found: No such tab
Claude/Search {"query":"Good"}
  = {"hits":[{"tabId":"$t25","itemId":"m1#0","snippet":"Good morning","at":"<time>"},{"tabId":"$t2","itemId":"m1#0","snippet":"Good morning","at":"<time>"}]}
Tabs/Zoom {"tabId":"$t6"}
  ! not_found: No such tab
