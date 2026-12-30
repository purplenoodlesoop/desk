# The limits of the subscription. What is past them stops all sends.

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
Claude/Send until=a:idle {"tabId":"$a","text":"near the limit","priority":"PRIORITY_NEXT"}
  $a item id 4 = {"id":"id 4","at":"<time>","userText":"near the limit"}
  $a item m10#0 = {"id":"m10#0","at":"<time>","assistantText":"Nearly."}
  $a item worked:id 4 = {"id":"worked:id 4","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"Claude","body":"Claude finished in work"}
  $a.context = {"usedTokens":"1234","maxTokens":"200000"}
  $a.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $a.sessionId = "id 5"
  $a.slashCommands = ["compact","cost"]
  $a.weekShare = 0.9
  status.usage.windows = [{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.9,"resetsAt":"2099-01-03T00:00:00Z","status":"LIMIT_STATUS_WARNING"}]
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].tabs[$a].name = "near the limit"
  workspace.projects[$project].tabs[$a].sessionId = "id 5"
Status/GetStatus
  = {"status":"as told"}
Claude/Send until=a:idle {"tabId":"$a","text":"past the limit","priority":"PRIORITY_NEXT"}
  $a item id 6 = {"id":"id 6","at":"<time>","userText":"past the limit"}
  $a item id 7 = {"id":"id 7","at":"<time>","interrupted":"Interrupted by the owner."}
  $a item id 6 line 1 = {"id":"id 6 line 1","at":"<time>","notice":"The turn ended with error during execution."}
  $a item worked:id 6 = {"id":"worked:id 6","at":"<time>","workedMs":"<a while>"}
  status.usage.sendsStoppedUntil = "2099-01-01T05:00:00Z"
  status.usage.windows = [{"kind":"five_hour","label":"5-hour limit","utilization":1,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_REACHED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.9,"resetsAt":"2099-01-03T00:00:00Z","status":"LIMIT_STATUS_WARNING"}]
Claude/Send {"tabId":"$a","text":"more","priority":"PRIORITY_NEXT"}
  ! failed_precondition: Limit reached, resets 2099-01-01T05:00:00.000Z
Status/GetStatus
  = {"status":"as told"}
Claude/History {"tabId":"$a"}
  = {"items":["id 4 as told","m10#0 as told","worked:id 4 as told","id 6 as told","id 7 as told","id 6 line 1 as told","worked:id 6 as told"],"state":"as told"}
