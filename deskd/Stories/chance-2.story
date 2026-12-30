# Any calls in any order, drawn by lot, also those that make no sense.

start
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"codex","name":"Codex","signIn":"codex login"},{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"mate","name":"Agent mate","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"},{"id":"command","name":"Agent command","available":true,"signIn":"agent login"}]}
Workspace/AddProject project=projectId {"folder":"$work"}
  = {"projectId":"$project"}
  workspace.projects = [{"id":"$project","folder":"$work","name":"work","attention":"ATTENTION_NONE","folding":"FOLDING_AUTO"}]
Tabs/Hide {"tabId":"none"}
  ! not_found: No such tab
Tabs/SetLabels {"tabId":"none","labels":{"stage":"done"}}
  ! not_found: No such tab
Claude/Send queued=queuedId {"tabId":"none","text":"make a file","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"none","text":"ask another","priority":"PRIORITY_NOW"}
  ! not_found: Not a Claude tab
Tabs/Focus {"tabId":"none"}
  ! not_found: No such tab
Workspace/ReportView {"windowFocused":false,"shownTabIds":["none","none"]}
Tabs/Focus {"tabId":"none"}
  ! not_found: No such tab
Tabs/Hide {"tabId":"none"}
  ! not_found: No such tab
Claude/Send queued=queuedId {"tabId":"none","text":"make it short","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Claude/SetModel {"tabId":"none","model":""}
  ! not_found: Not a Claude tab
Shell/Read {"tabId":"none"}
  ! not_found: No shell is running in that tab
Shell/Read {"tabId":"none"}
  ! not_found: No shell is running in that tab
Tabs/Hide {"tabId":"none"}
  ! not_found: No such tab
Tabs/Open t13=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}},"model":"opus"}
  = {"tabId":"$t13"}
  $t13 = {"tabId":"$t13","turn":"TURN_STATE_IDLE","model":"opus","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$t13"
  workspace.projects[$project].tabs = [{"id":"$t13","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}]
  workspace.window.focusedTab = "$t13"
  workspace.window.root = {"leaf":"$t13"}
Tabs/Hide {"tabId":"none"}
  ! not_found: No such tab
Tabs/SetLabels {"tabId":"$t13","labels":{"stage":""}}
Tabs/SetLabels {"tabId":"$t13","labels":{"stage":""}}
Claude/Answer {"tabId":"$t13","requestId":"$question","deny":{"message":"No"}}
  ! not_found: That request is no longer waiting
Claude/Send queued=queuedId {"tabId":"$t13","text":"on another","priority":"PRIORITY_NEXT"}
  $t13 item id 4 = {"id":"id 4","at":"<time>","userText":"on another"}
  $t13 item m34#0 = {"id":"m34#0","at":"<time>","assistantText":"Another one."}
  $t13 item worked:id 4 = {"id":"worked:id 4","at":"<time>","workedMs":"<a while>"}
  $t13 notify {"tabId":"$t13","title":"Claude","body":"Claude finished in work"}
  $t13.context = {"usedTokens":"1234","maxTokens":"200000"}
  $t13.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $t13.sessionId = "id 5"
  $t13.slashCommands = ["compact","cost"]
  $t13.weekShare = 0.4
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$t13].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$t13].attentionSince = "<time>"
  workspace.projects[$project].tabs[$t13].name = "on another"
  workspace.projects[$project].tabs[$t13].sessionId = "id 5"
Claude/History {"tabId":"none","paged":true}
  ! not_found: Not a Claude tab
Tabs/Zoom {"tabId":"$t13"}
  workspace.window.zoomedTab = "$t13"
Tabs/Open t21=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}},"permissionMode":"plan"}
  = {"tabId":"$t21"}
  $t21 = {"tabId":"$t21","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"plan","draft":{}}
  workspace.projects[$project].focusedTab = "$t21"
  workspace.projects[$project].tabs = ["$t13","$t21"]
  workspace.projects[$project].tabs[$t21] = {"id":"$t21","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$t21"
  workspace.window.root.leaf = "$t21"
  workspace.window.zoomedTab = "$t21"
Claude/Send queued=queuedId {"tabId":"$t21","text":"forget it","priority":"PRIORITY_NEXT"}
  $t21 item id 7 = {"id":"id 7","at":"<time>","userText":"forget it"}
  $t21 item t13 = {"id":"t13","at":"<time>","toolCall":{"toolUseId":"t13","name":"CronDelete","summary":"cron-0","inputJson":"{\n  \"id\": \"cron-0\"\n}"}}
  $t21 item t13.toolCall.done = true
  $t21 item t13.toolCall.result = "Cancelled"
  $t21 item m38#0 = {"id":"m38#0","at":"<time>","assistantText":"Forgotten."}
  $t21 item worked:id 7 = {"id":"worked:id 7","at":"<time>","workedMs":"<a while>"}
  $t21 notify {"tabId":"$t21","title":"Claude","body":"Claude finished in work"}
  $t13.weekShare = 0.2
  $t21.context = {"usedTokens":"1234","maxTokens":"200000"}
  $t21.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $t21.sessionId = "id 8"
  $t21.slashCommands = ["compact","cost"]
  $t21.weekShare = 0.2
  workspace.projects[$project].tabs[$t21].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$t21].attentionSince = "<time>"
  workspace.projects[$project].tabs[$t21].name = "forget it"
  workspace.projects[$project].tabs[$t21].sessionId = "id 8"
Tabs/Zoom {"tabId":"none"}
  ! not_found: No such tab
Tabs/SplitInto {"tabId":"$t21","targetTabId":"$t21","edge":"EDGE_ABOVE"}
  ! invalid_argument: A tab cannot be split beside itself
Workspace/ShowProject {"projectId":"$project"}
Claude/Answer {"tabId":"$t13","requestId":"$question","deny":{"message":"No"}}
  ! not_found: That request is no longer waiting
Workspace/MarkSeen {"tabIds":["$t13"]}
  workspace.projects[$project].tabs[$t13].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$t13].attentionSince is gone
Tabs/Hide {"tabId":"$t21"}
  workspace.window.focusedTab is gone
  workspace.window.root is gone
  workspace.window.zoomedTab is gone
Claude/Send queued=queuedId {"tabId":"none","text":"try again","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Workspace/ShowProject {"projectId":"$project"}
  workspace.window.focusedTab = "$t21"
  workspace.window.root = {"leaf":"$t21"}
Claude/Answer {"tabId":"$t13","requestId":"$question","deny":{"message":"No"}}
  ! not_found: That request is no longer waiting
Workspace/HideProject {"projectId":"$project"}
  workspace.window.focusedTab is gone
  workspace.window.root is gone
Tabs/Open t33=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}},"prompt":"hello"}
  = {"tabId":"$t33"}
  $t33 item id 10 = {"id":"id 10","at":"<time>","userText":"hello"}
  $t33 item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $t33 item m1#0 goes on: "Good morning"
  $t33 item worked:id 10 = {"id":"worked:id 10","at":"<time>","workedMs":"<a while>"}
  $t33 notify {"tabId":"$t33","title":"Claude","body":"Claude finished in work"}
  $t13.weekShare = 0.13333333333333333
  $t21.weekShare = 0.13333333333333333
  $t33 = {"tabId":"$t33","sessionId":"id 11","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","context":{"usedTokens":"1234","maxTokens":"200000"},"mcpServers":[{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}],"draft":{},"slashCommands":["compact","cost"],"weekShare":0.13333333333333333}
  workspace.projects[$project].focusedTab = "$t33"
  workspace.projects[$project].tabs = ["$t13","$t21","$t33"]
  workspace.projects[$project].tabs[$t33] = {"id":"$t33","projectId":"$project","name":"hello","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_UNSEEN","attentionSince":"<time>","sessionId":"id 11","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$t33"
  workspace.window.root = {"leaf":"$t33"}
Claude/Send queued=queuedId {"tabId":"$t21","text":"make a file","priority":"PRIORITY_NEXT"}
  $t21 item id 12 = {"id":"id 12","at":"<time>","userText":"make a file"}
  $t21 item t3 = {"id":"t3","at":"<time>","toolCall":{"toolUseId":"t3","name":"Bash","summary":"touch made.txt","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}"}}
  $t21 item id 13 = {"id":"id 13","at":"<time>","permission":{"requestId":"id 13","toolName":"Bash","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}","summary":"touch made.txt"}}
  $t21 notify {"tabId":"$t21","title":"forget it","body":"Claude needs you in work"}
  $t21.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"Bash","toolSummary":"touch made.txt","runningTools":1,"toolStartedAt":"<time>"}
  $t21.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$t21].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$t21].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].waiting = 1
Tabs/Focus {"tabId":"$t33"}
Tabs/Rename {"tabId":"$t33","name":"Mine"}
  workspace.projects[$project].tabs[$t33].name = "Mine"
Tabs/SetLabels {"tabId":"$t21","labels":{"hidden":"yes"}}
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$t21].labels = {"hidden":"yes"}
  workspace.projects[$project].waiting is gone
Claude/Send queued=queuedId {"tabId":"$t13","text":"make it short","priority":"PRIORITY_NOW"}
  $t13 item id 14 = {"id":"id 14","at":"<time>","userText":"make it short"}
  $t13 item id 15 = {"id":"id 15","at":"<time>","compaction":"Compacted (manual, 5000 tokens before)"}
  $t13 item m22#0 = {"id":"m22#0","at":"<time>","assistantText":"Shorter now."}
  $t13 item worked:id 14 = {"id":"worked:id 14","at":"<time>","workedMs":"<a while>"}
  $t13 notify {"tabId":"$t13","title":"on another","body":"Claude finished in work"}
  $t13.model = "claude-opus-5-6"
  workspace.projects[$project].tabs[$t13].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$t13].attentionSince = "<time>"
Workspace/ReportView {"windowFocused":false,"shownTabIds":["none","$t13"]}
Claude/Send queued=queuedId {"tabId":"none","text":"run behind","priority":"PRIORITY_NOW"}
  ! not_found: Not a Claude tab
Claude/SetEffort {"tabId":"$t33","effort":"low"}
  $t33.effort = "low"
Tabs/Close {"tabId":"none","duringTurnConfirmed":false}
  ! not_found: No such tab
Tabs/Open t43=tabId {"projectId":"$project","newClaude":{},"placement":{"beside":{"tabId":"$t21","edge":"EDGE_RIGHT"}},"labels":{"source":"board","hidden":""}}
  = {"tabId":"$t43"}
  $t43 = {"tabId":"$t43","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$t43"
  workspace.projects[$project].tabs = ["$t13","$t21","$t33","$t43"]
  workspace.projects[$project].tabs[$t43] = {"id":"$t43","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE","labels":{"source":"board"}}
  workspace.window.focusedTab = "$t43"
  workspace.window.root.leaf = "$t43"
Tabs/SetLabels {"tabId":"$t33","labels":{"hidden":"yes"}}
  workspace.projects[$project].tabs[$t33].labels = {"hidden":"yes"}
Tabs/SetLabels {"tabId":"$t43","labels":{"stage":"done"}}
  workspace.projects[$project].tabs[$t43].labels.stage = "done"
Shell/Read {"tabId":"$t33"}
  ! failed_precondition: No shell is running in that tab
catch-up
  resync
Claude/Send queued=queuedId {"tabId":"$t21","text":"run behind","priority":"PRIORITY_NEXT"}
  = {"queuedId":"$queued"}
  $t21.queue = [{"id":"$queued","text":"run behind"}]
Shell/Read {"tabId":"$t33"}
  ! failed_precondition: No shell is running in that tab
Tabs/Open t50=tabId {"projectId":"$project","newClaude":{},"placement":{"beside":{"tabId":"$t33","edge":"EDGE_RIGHT"}},"prompt":"hello"}
  = {"tabId":"$t50"}
  $t50 item id 19 = {"id":"id 19","at":"<time>","userText":"hello"}
  $t50 item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $t50 item m1#0 goes on: "Good morning"
  $t50 item worked:id 19 = {"id":"worked:id 19","at":"<time>","workedMs":"<a while>"}
  $t50 notify {"tabId":"$t50","title":"Claude","body":"Claude finished in work"}
  $t13.weekShare = 0.1
  $t21.weekShare = 0.1
  $t33.weekShare = 0.1
  $t50 = {"tabId":"$t50","sessionId":"id 20","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","context":{"usedTokens":"1234","maxTokens":"200000"},"mcpServers":[{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}],"draft":{},"slashCommands":["compact","cost"],"weekShare":0.1}
  workspace.projects[$project].focusedTab = "$t50"
  workspace.projects[$project].tabs = ["$t13","$t21","$t33","$t43","$t50"]
  workspace.projects[$project].tabs[$t50] = {"id":"$t50","projectId":"$project","name":"hello","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_UNSEEN","attentionSince":"<time>","sessionId":"id 20","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$t50"
  workspace.window.root.leaf = "$t50"
Tabs/Focus {"tabId":"$t13"}
  workspace.projects[$project].focusedTab = "$t13"
  workspace.window.focusedTab = "$t13"
  workspace.window.root.leaf = "$t13"
Claude/SaveDraft {"tabId":"$t43","draft":{"text":""}}
  = {"draft":{}}
Claude/Answer {"tabId":"$t21","requestId":"$question","deny":{"message":"No"}}
  $t21 item id 13.permission.answered = true
  $t21 item t3.toolCall.done = true
  $t21 item t3.toolCall.isError = true
  $t21 item t3.toolCall.result = "No"
  $t21 item worked:id 12 = {"id":"worked:id 12","at":"<time>","workedMs":"<a while>"}
  $t21 item $queued = {"id":"$queued","at":"<time>","userText":"run behind"}
  $t21 item t7 = {"id":"t7","at":"<time>","toolCall":{"toolUseId":"t7","name":"Bash","summary":"serve --port 1","inputJson":"{\n  \"command\": \"serve --port 1\",\n  \"description\": \"Serves\",\n  \"run_in_background\": true\n}"}}
  $t21 item t7.toolCall.done = true
  $t21 item t7.toolCall.result = "Command running in background with ID: b1"
  $t21 item m16#0 = {"id":"m16#0","at":"<time>","assistantText":"It serves."}
  $t21 item worked:$queued = {"id":"worked:$queued","at":"<time>","workedMs":"<a while>"}
  $t21.background = [{"id":"b1","kind":"local_bash","description":"Serves"}]
  $t21.liveness is gone
  $t21.queue is gone
  $t21.runs = [{"id":"b1","toolUseId":"t7","kind":"RUN_KIND_SHELL","description":"Serves","command":"serve --port 1","background":true,"status":"RUN_STATUS_RUNNING","startedAt":"<time>","hasOutput":true}]
  $t21.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$t21].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].tabs[$t21].attention = "ATTENTION_UNSEEN"
Claude/Send queued=queuedId {"tabId":"none","text":"run behind","priority":"PRIORITY_NOW"}
  ! not_found: Not a Claude tab
Tabs/Close {"tabId":"$t50","duringTurnConfirmed":true}
  workspace.projects[$project].tabs = ["$t13","$t21","$t33","$t43"]
Claude/Send queued=queuedId {"tabId":"$t21","text":"end now","priority":"PRIORITY_NEXT"}
  $t21 item id 21 = {"id":"id 21","at":"<time>","userText":"end now"}
  $t21 item m20#0 = {"id":"m20#0","at":"<time>","assistantText":"I go."}
  $t21 item id 21 line 1 = {"id":"id 21 line 1","at":"<time>","interrupted":"The session stopped during this turn."}
  $t21.runs[b1].endedAt = "<time>"
  $t21.runs[b1].status = "RUN_STATUS_STOPPED"
Workspace/HideProject {"projectId":"$project"}
  workspace.window.focusedTab is gone
  workspace.window.root is gone
Claude/Send queued=queuedId {"tabId":"$t21","text":"make a file","priority":"PRIORITY_NEXT"}
  $t21 item id 22 = {"id":"id 22","at":"<time>","userText":"make a file"}
  $t21 item t3.toolCall.done is gone
  $t21 item t3.toolCall.isError is gone
  $t21 item t3.toolCall.result is gone
  $t21 item id 23 = {"id":"id 23","at":"<time>","permission":{"requestId":"id 23","toolName":"Bash","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}","summary":"touch made.txt"}}
  $t21 notify {"tabId":"$t21","title":"forget it","body":"Claude needs you in work"}
  $t21.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"Bash","toolSummary":"touch made.txt","runningTools":1,"toolStartedAt":"<time>"}
  $t21.runs is gone
  $t21.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].tabs[$t21].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$t21].attention = "ATTENTION_NEEDS_YOU"
