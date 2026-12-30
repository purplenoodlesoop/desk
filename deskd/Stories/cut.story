# A deskd that is stopped in the middle of a turn, and while a question waits: the sessions go on, and
# the question takes its answer from the next deskd.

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
Tabs/Open b=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$b"}
  $b = {"tabId":"$b","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$b"
  workspace.projects[$project].tabs = ["$a","$b"]
  workspace.projects[$project].tabs[$b] = {"id":"$b","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$b"
  workspace.window.root.leaf = "$b"
Tabs/Open c=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$c"}
  $c = {"tabId":"$c","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$c"
  workspace.projects[$project].tabs = ["$a","$b","$c"]
  workspace.projects[$project].tabs[$c] = {"id":"$c","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$c"
  workspace.window.root.leaf = "$c"
Claude/Send until=a:idle {"tabId":"$a","text":"hello","priority":"PRIORITY_NEXT"}
  $a item id 6 = {"id":"id 6","at":"<time>","userText":"hello"}
  $a item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $a item m1#0 goes on: "Good morning"
  $a item worked:id 6 = {"id":"worked:id 6","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"Claude","body":"Claude finished in work"}
  $a.context = {"usedTokens":"1234","maxTokens":"200000"}
  $a.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $a.sessionId = "id 7"
  $a.slashCommands = ["compact","cost"]
  $a.weekShare = 0.4
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].tabs[$a].name = "hello"
  workspace.projects[$project].tabs[$a].sessionId = "id 7"
Claude/Send until=b:waiting {"tabId":"$b","text":"make a file","priority":"PRIORITY_NEXT"}
  $b item id 8 = {"id":"id 8","at":"<time>","userText":"make a file"}
  $b item t3 = {"id":"t3","at":"<time>","toolCall":{"toolUseId":"t3","name":"Bash","summary":"touch made.txt","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}"}}
  $b item id 10 = {"id":"id 10","at":"<time>","permission":{"requestId":"id 10","toolName":"Bash","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}","summary":"touch made.txt"}}
  $b notify {"tabId":"$b","title":"Claude","body":"Claude needs you in work"}
  $b.context = {"usedTokens":"1234","maxTokens":"200000"}
  $b.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"Bash","toolSummary":"touch made.txt","runningTools":1,"toolStartedAt":"<time>"}
  $b.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $b.sessionId = "id 9"
  $b.slashCommands = ["compact","cost"]
  $b.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$b].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$b].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$b].attentionSince = "<time>"
  workspace.projects[$project].tabs[$b].sessionId = "id 9"
  workspace.projects[$project].waiting = 1

# Its first turn ends, and the second, which was queued, runs at the stop.
Claude/Send until=c:working {"tabId":"$c","text":"take a moment","priority":"PRIORITY_NEXT"}
  $c item id 11 = {"id":"id 11","at":"<time>","userText":"take a moment"}
  $c item m30#0 = {"id":"m30#0","at":"<time>","assistantText":"Wait."}
  $c.context = {"usedTokens":"1234","maxTokens":"200000"}
  $c.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $c.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $c.sessionId = "id 12"
  $c.slashCommands = ["compact","cost"]
  $c.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$c].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].tabs[$c].sessionId = "id 12"
  workspace.projects[$project].working = 1
Claude/Send {"tabId":"$c","text":"take longer","priority":"PRIORITY_NEXT"}
  = {"queuedId":"id 13"}
  $c.queue = [{"id":"id 13","text":"take longer"}]
lets turn=moment
  $c item m31#0 = {"id":"m31#0","at":"<time>","assistantText":"There it is."}
  $c item worked:id 11 = {"id":"worked:id 11","at":"<time>","workedMs":"<a while>"}
  $c notify {"tabId":"$c","title":"Claude","body":"Claude finished in work"}
  $c item id 13 = {"id":"id 13","at":"<time>","userText":"take longer"}
  $c item m32#0 = {"id":"m32#0","at":"<time>","assistantText":"Slowly."}
  $a.weekShare = 0.2
  $c.queue is gone
  $c.weekShare = 0.2
  workspace.projects[$project].tabs[$c].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$c].attentionSince = "<time>"
  workspace.projects[$project].tabs[$c].name = "take a moment"
Claude/Send until=a:working {"tabId":"$a","text":"take a moment","priority":"PRIORITY_NEXT"}
  $a item id 14 = {"id":"id 14","at":"<time>","userText":"take a moment"}
  $a item m30#0 = {"id":"m30#0","at":"<time>","assistantText":"Wait."}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 2
# What the owner has seen is told anew when it ends meanwhile.
Workspace/MarkSeen {"tabIds":["$a","$c"]}
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$a].attentionSince is gone
  workspace.projects[$project].tabs[$c].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$c].attentionSince is gone
stop
lets turn=moment
lets turn=longer
start until=c:idle
  $a item m31#0 = {"id":"m31#0","at":"<time>","assistantText":"There it is."}
  $a item worked:id 14 = {"id":"worked:id 14","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"hello","body":"Claude finished in work"}
  $c item m33#0 = {"id":"m33#0","at":"<time>","assistantText":"At last."}
  $c item worked:id 13 = {"id":"worked:id 13","at":"<time>","workedMs":"<a while>"}
  $c notify {"tabId":"$c","title":"take a moment","body":"Claude finished in work"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  $c.liveness is gone
  $c.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].tabs[$c].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$c].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$c].attentionSince = "<time>"
  workspace.projects[$project].working is gone
Workspace/Get
  = {"workspace":"as told"}
Claude/Answer {"tabId":"$b","requestId":"$question","allow":{}}
  $b item id 10.permission.allowed = true
  $b item id 10.permission.answered = true
  $b item t3.toolCall.done = true
  $b item t3.toolCall.result = "made"
  $b item m6#0 = {"id":"m6#0","at":"<time>","assistantText":"It is made."}
  $b item worked:id 8 = {"id":"worked:id 8","at":"<time>","workedMs":"<a while>"}
  $b notify {"tabId":"$b","title":"Claude","body":"Claude finished in work"}
  $b.liveness is gone
  $b.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$b].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$b].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$b].name = "make a file"
  workspace.projects[$project].waiting is gone
Claude/History {"tabId":"$a"}
  = {"items":["id 6 as told","m1#0 as told","worked:id 6 as told","id 14 as told","m30#0 as told","m31#0 as told","worked:id 14 as told"],"state":"as told"}
Claude/History {"tabId":"$b"}
  = {"items":["id 8 as told","t3 as told","id 10 as told","m6#0 as told","worked:id 8 as told"],"state":"as told"}
Claude/History {"tabId":"$c"}
  = {"items":["id 11 as told","m30#0 as told","m31#0 as told","worked:id 11 as told","id 13 as told","m32#0 as told","m33#0 as told","worked:id 13 as told"],"state":"as told"}
