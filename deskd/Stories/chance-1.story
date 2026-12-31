# Any calls in any order, drawn by lot, also those that make no sense.

start
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"codex","name":"Codex","signIn":"codex login"},{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"mate","name":"Agent mate","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"},{"id":"command","name":"Agent command","available":true,"signIn":"agent login"}]}
Workspace/AddProject project=projectId {"folder":"$work"}
  = {"projectId":"$project"}
  workspace.projects = [{"id":"$project","folder":"$work","name":"work","attention":"ATTENTION_NONE","folding":"FOLDING_AUTO"}]
Claude/Interrupt {"tabId":"none"}
  ! not_found: Not a Claude tab
Claude/Prompts {"tabId":"none"}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"none","text":"remind me","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Shell/Read {"tabId":"none"}
  ! not_found: No shell is running in that tab
Tabs/SetLabels {"tabId":"none","labels":{"hidden":"yes"}}
  ! not_found: No such tab
Claude/Send queued=queuedId {"tabId":"none","text":"end now","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"none","text":"too many","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Tabs/SetLabels {"tabId":"none","labels":{"stage":"done"}}
  ! not_found: No such tab
Workspace/MarkSeen {"tabIds":["none"]}
Claude/SaveDraft {"tabId":"none","draft":{"text":""}}
  ! not_found: Not a Claude tab
Claude/SetEffort {"tabId":"none","effort":""}
  ! not_found: Not a Claude tab
Tabs/Hide {"tabId":"none"}
  ! not_found: No such tab
Claude/Send queued=queuedId {"tabId":"none","text":"take long","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Tabs/Zoom {"tabId":"none"}
  ! not_found: No such tab
Claude/Send queued=queuedId {"tabId":"none","text":"break now","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Shell/Read {"tabId":"none"}
  ! not_found: No shell is running in that tab
Claude/Answer {"tabId":"none","requestId":"$question","allow":{}}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"none","text":"look around","priority":"PRIORITY_NOW"}
  ! not_found: Not a Claude tab
Tabs/Open t19=tabId {"projectId":"$project","newClaude":{},"placement":{"offscreen":{}},"prompt":"hello"}
  = {"tabId":"$t19"}
  $t19 item id 4 = {"id":"id 4","at":"<time>","userText":"hello"}
  $t19 item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $t19 item m1#0 goes on: "Good morning"
  $t19 item worked:id 4 = {"id":"worked:id 4","at":"<time>","workedMs":"<a while>"}
  $t19 notify {"tabId":"$t19","title":"Claude","body":"Claude finished in work"}
  $t19 = {"tabId":"$t19","sessionId":"id 5","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","context":{"usedTokens":"1234","maxTokens":"200000"},"mcpServers":[{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}],"draft":{},"slashCommands":["compact","cost"],"weekShare":0.4}
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].focusedTab = "$t19"
  workspace.projects[$project].tabs = [{"id":"$t19","projectId":"$project","name":"hello","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_UNSEEN","attentionSince":"<time>","sessionId":"id 5","activity":"ACTIVITY_IDLE"}]
Tabs/Close {"tabId":"$t19","duringTurnConfirmed":true}
  workspace.projects[$project].attention = "ATTENTION_NONE"
  workspace.projects[$project].focusedTab is gone
  workspace.projects[$project].tabs is gone
Claude/Answer {"tabId":"$t19","requestId":"$question","allow":{}}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"none","text":"tell the others","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Claude/EditQueued {"tabId":"none","queuedId":"$queued","text":"another"}
  ! not_found: Not a Claude tab
Claude/Interrupt {"tabId":"$t19"}
  ! not_found: Not a Claude tab
Claude/Answer {"tabId":"$t19","requestId":"$question","answers":{"answers":{"Which colour?":"Red"}}}
  ! not_found: Not a Claude tab
Claude/Send queued=queuedId {"tabId":"none","text":"say more","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Tabs/Focus {"tabId":"$t19"}
  ! not_found: No such tab
Claude/SaveDraft {"tabId":"$t19","draft":{"text":"later"}}
  ! not_found: Not a Claude tab
Claude/Answer {"tabId":"$t19","requestId":"$question","deny":{"message":"No"}}
  ! not_found: Not a Claude tab
Shell/Read {"tabId":"$t19"}
  ! not_found: No shell is running in that tab
Tabs/SetLabels {"tabId":"$t19","labels":{"stage":"done"}}
  ! not_found: No such tab
Claude/ReorderQueued {"tabId":"none","queuedIds":["$queued"]}
  ! not_found: Not a Claude tab
Tabs/Open t33=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}},"model":"opus"}
  = {"tabId":"$t33"}
  $t33 = {"tabId":"$t33","turn":"TURN_STATE_IDLE","model":"opus","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$t33"
  workspace.projects[$project].tabs = [{"id":"$t33","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}]
  workspace.window.focusedTab = "$t33"
  workspace.window.root = {"leaf":"$t33"}
Claude/SaveDraft {"tabId":"$t19","draft":{"text":"later"}}
  ! not_found: Not a Claude tab
Tabs/Open t35=tabId {"projectId":"$project","newClaude":{},"placement":{"beside":{"tabId":"none","edge":"EDGE_ABOVE"}},"permissionMode":"plan"}
  ! not_found: No such tab to split beside
Claude/Answer {"tabId":"$t33","requestId":"$question","deny":{"message":"No"}}
  ! not_found: That request is no longer waiting
Claude/Send queued=queuedId {"tabId":"none","text":"say more","priority":"PRIORITY_NOW"}
  ! not_found: Not a Claude tab
Shell/Read {"tabId":"$t35"}
  ! not_found: No shell is running in that tab
mark
Claude/Interrupt {"tabId":"$t33"}
Claude/Send queued=queuedId {"tabId":"$t35","text":"break now","priority":"PRIORITY_NOW"}
  ! not_found: Not a Claude tab
Tabs/Open t42=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$t42"}
  $t42 = {"tabId":"$t42","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$t42"
  workspace.projects[$project].tabs = ["$t33","$t42"]
  workspace.projects[$project].tabs[$t42] = {"id":"$t42","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$t42"
  workspace.window.root.leaf = "$t42"
Claude/Answer {"tabId":"$t35","requestId":"$question","deny":{"message":"No"}}
  ! not_found: Not a Claude tab
Claude/Answer {"tabId":"$t35","requestId":"$question","answers":{"answers":{"Which colour?":"Red"}}}
  ! not_found: Not a Claude tab
Claude/SetModel {"tabId":"$t33","model":""}
  $t33.model is gone
Claude/Send queued=queuedId {"tabId":"$t19","text":"tell the others","priority":"PRIORITY_NOW"}
  ! not_found: Not a Claude tab
Claude/Answer {"tabId":"$t42","requestId":"$question","answers":{"answers":{"Which colour?":"Red"}}}
  ! not_found: That request is no longer waiting
Tabs/Open t48=tabId {"projectId":"$project","newClaude":{},"placement":{"offscreen":{}}}
  = {"tabId":"$t48"}
  $t48 = {"tabId":"$t48","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].tabs = ["$t33","$t42","$t48"]
  workspace.projects[$project].tabs[$t48] = {"id":"$t48","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
Claude/Send queued=queuedId {"tabId":"$t19","text":"end now","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Claude/Answer {"tabId":"$t42","requestId":"$question","deny":{"message":"No"}}
  ! not_found: That request is no longer waiting
Claude/Send queued=queuedId {"tabId":"$t33","text":"fail this","priority":"PRIORITY_NEXT"}
  $t33 item id 9 = {"id":"id 9","at":"<time>","userText":"fail this"}
  $t33 item m25#0 = {"id":"m25#0","at":"<time>","assistantText":"API Error: 500"}
  $t33 item id 9 line 1 = {"id":"id 9 line 1","at":"<time>","notice":"API Error: 500"}
  $t33 item worked:id 9 = {"id":"worked:id 9","at":"<time>","workedMs":"<a while>"}
  $t33 notify {"tabId":"$t33","title":"Claude","body":"Claude finished in work"}
  $t33.context = {"usedTokens":"1234","maxTokens":"200000"}
  $t33.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $t33.model = "claude-opus-5-6"
  $t33.sessionId = "id 10"
  $t33.slashCommands = ["compact","cost"]
  $t33.weekShare = 0.2333333333333333
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$t33].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$t33].attentionSince = "<time>"
  workspace.projects[$project].tabs[$t33].name = "fail this"
  workspace.projects[$project].tabs[$t33].sessionId = "id 10"
Claude/SetModel {"tabId":"none","model":"opus"}
  ! not_found: Not a Claude tab
Claude/SetModel {"tabId":"$t19","model":"opus"}
  ! not_found: Not a Claude tab
Workspace/MarkSeen {"tabIds":["$t42"]}
Claude/ReorderQueued {"tabId":"$t48","queuedIds":["$queued"]}
  ! invalid_argument: The order must name every queued message exactly once
mark
Claude/Send queued=queuedId {"tabId":"$t35","text":"ask another","priority":"PRIORITY_NEXT"}
  ! not_found: Not a Claude tab
Claude/ReorderQueued {"tabId":"none","queuedIds":["$queued"]}
  ! not_found: Not a Claude tab
Workspace/ReportView {"windowFocused":true,"shownTabIds":["none","$t19"]}
