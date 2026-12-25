# Another package is installed while deskd runs.

start
  resync {}
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"}]}
Workspace/AddProject project=projectId {"folder":"$work"}
  = {"projectId":"$project"}
  workspace.projects = [{"id":"$project","folder":"$work","name":"work","attention":"ATTENTION_NONE","folding":"FOLDING_AUTO"}]
Tabs/Open a=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$a"}
  workspace.projects[$project].focusedTab = "$a"
  workspace.projects[$project].tabs = [{"id":"$a","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}]
  workspace.window.focusedTab = "$a"
  workspace.window.root = {"leaf":"$a"}
Claude/Send until=a:idle {"tabId":"$a","text":"look around","priority":"PRIORITY_NEXT"}
  $a item id 4 = {"id":"id 4","at":"<time>","userText":"look around"}
  $a item m2#0 = {"id":"m2#0","at":"<time>","assistantText":"I look."}
  $a item t1 = {"id":"t1","at":"<time>","toolCall":{"toolUseId":"t1","name":"Read","summary":"/work/a.txt","inputJson":"{\n  \"file_path\": \"/work/a.txt\"\n}"}}
  $a item t1.toolCall.done = true
  $a item t1.toolCall.result = "1\tfirst line"
  $a item t2 = {"id":"t2","at":"<time>","toolCall":{"toolUseId":"t2","name":"TodoWrite","inputJson":"{\n  \"todos\": [\n    {\n      \"content\": \"Read\",\n      \"status\": \"completed\",\n      \"activeForm\": \"Reading\"\n    },\n    {\n      \"content\": \"Write\",\n      \"status\": \"in_progress\",\n      \"activeForm\": \"Writing\"\n    }\n  ]\n}"}}
  $a item t2.toolCall.done = true
  $a item t2.toolCall.result = "ok"
  $a item m4#0 = {"id":"m4#0","at":"<time>","assistantText":"Done looking."}
  $a item worked:id 4 = {"id":"worked:id 4","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"Claude","body":"Claude finished in work"}
  $a = {"tabId":"$a","sessionId":"id 5","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","context":{"usedTokens":"1234","maxTokens":"200000"},"mcpServers":[{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}],"tasks":[{"content":"Read","status":"TASK_STATUS_COMPLETED","activeForm":"Reading"},{"content":"Write","status":"TASK_STATUS_IN_PROGRESS","activeForm":"Writing"}],"draft":{},"slashCommands":["compact","cost"],"weekShare":0.4}
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].tabs[$a].name = "look around"
  workspace.projects[$project].tabs[$a].sessionId = "id 5"
# What runs in a shell is looked up now and then.
silence ms=3000
Tabs/Open s=tabId until=s:shown {"projectId":"$project","newShell":{"command":"printf held; exec cat"},"placement":{"alone":{}}}
  = {"tabId":"$s"}
  $s shows "held"
  workspace.projects[$project].focusedTab = "$s"
  workspace.projects[$project].tabs = ["$a","$s"]
  workspace.projects[$project].tabs[$s] = {"id":"$s","projectId":"$project","name":"cat","kind":"TAB_KIND_SHELL","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$s"
  workspace.window.root.leaf = "$s"
silence ms=400

# A turn of Claude's holds nothing up: deskd is another one meanwhile, and the turn ends whole.
Claude/Send until=a:working {"tabId":"$a","text":"work through","priority":"PRIORITY_NEXT"}
  $a item id 7 = {"id":"id 7","at":"<time>","userText":"work through"}
  $a item m41#0 = {"id":"m41#0","at":"<time>","assistantText":"It takes half a minute."}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
install until=a:idle
  resync {}
  $a item m42#0 = {"id":"m42#0","at":"<time>","assistantText":"And it is whole."}
  $a item worked:id 7 = {"id":"worked:id 7","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"look around","body":"Claude finished in work"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].working is gone
running
  = ["a"]
Workspace/Get
  = {"workspace":"as told"}
Claude/History {"tabId":"$a"}
  = {"items":["id 4 as told","m2#0 as told","t1 as told","t2 as told","m4#0 as told","worked:id 4 as told","id 7 as told","m41#0 as told","m42#0 as told","worked:id 7 as told"],"state":"as told"}
Claude/SaveDraft {"tabId":"$a","draft":{"text":"not yet"}}
  = {"draft":{"text":"not yet"}}
  $a.draft.text = "not yet"
Shell/Read {"tabId":"$s"}
  = {"data":"aGVsZA=="}

# The work of another agent, whose process ends with deskd, holds it up. A question of Claude's does not.
Tabs/Open b=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}},"model":"opus"}
  = {"tabId":"$b"}
  workspace.projects[$project].focusedTab = "$b"
  workspace.projects[$project].tabs = ["$a","$s","$b"]
  workspace.projects[$project].tabs[$b] = {"id":"$b","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$b"
  workspace.window.root.leaf = "$b"
Claude/Send until=b:waiting {"tabId":"$b","text":"make a file","priority":"PRIORITY_NEXT"}
  $b item id 9 = {"id":"id 9","at":"<time>","userText":"make a file"}
  $b item t3 = {"id":"t3","at":"<time>","toolCall":{"toolUseId":"t3","name":"Bash","summary":"touch made.txt","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}"}}
  $b item id 11 = {"id":"id 11","at":"<time>","permission":{"requestId":"id 11","toolName":"Bash","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}","summary":"touch made.txt"}}
  $b notify {"tabId":"$b","title":"Claude","body":"Claude needs you in work"}
  $b = {"tabId":"$b","sessionId":"id 10","turn":"TURN_STATE_WAITING_FOR_YOU","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","context":{"usedTokens":"1234","maxTokens":"200000"},"mcpServers":[{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}],"draft":{},"slashCommands":["compact","cost"],"liveness":{"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"Bash","toolSummary":"touch made.txt","runningTools":1,"toolStartedAt":"<time>"}}
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$b].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$b].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$b].attentionSince = "<time>"
  workspace.projects[$project].tabs[$b].sessionId = "id 10"
  workspace.projects[$project].waiting = 1
Tabs/Open other=tabId {"projectId":"$project","newAgent":{"agentId":"cancel"},"placement":{"alone":{}}}
  = {"tabId":"$other"}
  workspace.projects[$project].focusedTab = "$other"
  workspace.projects[$project].tabs = ["$a","$s","$b","$other"]
  workspace.projects[$project].tabs[$other] = {"id":"$other","projectId":"$project","name":"Agent cancel","kind":"TAB_KIND_AGENT","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE","agentId":"cancel","agentName":"Agent cancel"}
  workspace.window.focusedTab = "$other"
  workspace.window.root.leaf = "$other"
Claude/Send until=other:working {"tabId":"$other","text":"go","priority":"PRIORITY_NEXT"}
  $other item id 13 = {"id":"id 13","at":"<time>","userText":"go"}
  $other item id 14 = {"id":"id 14","at":"<time>","assistantText":"working"}
  $other = {"tabId":"$other","sessionId":"fake-session","turn":"TURN_STATE_WORKING","model":"abliteration/abliterated-model","permissionMode":"default","draft":{},"liveness":{"turnStartedAt":"<time>","phase":"PHASE_RESPONDING","phaseStartedAt":"<time>","outputTokens":"2"},"provider":"abliteration"}
  workspace.projects[$project].tabs[$other].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].tabs[$other].kept = true
  workspace.projects[$project].tabs[$other].sessionId = "fake-session"
  workspace.projects[$project].working = 1
offer ms=20000
  = deskd runs on
Claude/Interrupt until=other:idle {"tabId":"$other"}
  $other item id 15 = {"id":"id 15","at":"<time>","interrupted":"Interrupted by the owner."}
  $other notify {"tabId":"$other","title":"Agent cancel","body":"Agent cancel finished in work"}
  $other.liveness is gone
  $other.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$other].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$other].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$other].attentionSince = "<time>"
  workspace.projects[$project].working is gone
hand-over
  resync {}
  $a.slashCommands is gone
  $other.model is gone
  $other.provider is gone
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$a].attentionSince is gone
  workspace.projects[$project].tabs[$other].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$other].attentionSince is gone
running
  = ["a", "b"]
Claude/Answer until=b:idle {"tabId":"$b","requestId":"$question","allow":{}}
  $b item id 11.permission.allowed = true
  $b item id 11.permission.answered = true
  $b item t3.toolCall.done = true
  $b item t3.toolCall.result = "made"
  $b item m6#0 = {"id":"m6#0","at":"<time>","assistantText":"It is made."}
  $b item worked:id 9 = {"id":"worked:id 9","at":"<time>","workedMs":"<a while>"}
  $b notify {"tabId":"$b","title":"Claude","body":"Claude finished in work"}
  $b.liveness is gone
  $b.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$b].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$b].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$b].name = "make a file"
  workspace.projects[$project].waiting is gone
Claude/SetModel {"tabId":"$b","model":"claude-next-6"}
  $b.model = "claude-next-6"
Workspace/ReportView {"windowFocused":true,"shownTabIds":["$a","$b"]}
  workspace.projects[$project].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$b].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$b].attentionSince is gone

# The one after it does not know of sessions that are held: they are ended, and go on by their IDs.
install
  resync {}
  $a.context is gone
  $a.mcpServers is gone
  $b.context is gone
  $b.mcpServers is gone
  $b.slashCommands is gone
running
  = []
Workspace/Get
  = {"workspace":"as told"}
Claude/History {"tabId":"$a"}
  = {"items":["id 4 as told","m2#0 as told","t1 as told","t2 as told","m4#0 as told","worked:id 4 as told","id 7 as told","m41#0 as told","m42#0 as told","worked:id 7 as told"],"state":"as told"}
Claude/History {"tabId":"$b"}
  = {"items":["id 9 as told","t3 as told","m6#0 as told","worked:id 9 as told"],"state":"as told"}
Claude/Send until=a:idle {"tabId":"$a","text":"and on","priority":"PRIORITY_NEXT"}
  $a item id 16 = {"id":"id 16","at":"<time>","userText":"and on"}
  $a item m0#0 = {"id":"m0#0","at":"<time>","assistantText":"Yes."}
  $a item worked:id 16 = {"id":"worked:id 16","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"look around","body":"Claude finished in work"}
  $a.context = {"usedTokens":"1234","maxTokens":"200000"}
  $a.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $a.slashCommands = ["compact","cost"]
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
Claude/Send until=b:idle {"tabId":"$b","text":"and on","priority":"PRIORITY_NEXT"}
  $b item id 17 = {"id":"id 17","at":"<time>","userText":"and on"}
  $b item m0#0 = {"id":"m0#0","at":"<time>","assistantText":"Yes."}
  $b item worked:id 17 = {"id":"worked:id 17","at":"<time>","workedMs":"<a while>"}
  $b notify {"tabId":"$b","title":"make a file","body":"Claude finished in work"}
  $b.context = {"usedTokens":"1234","maxTokens":"200000"}
  $b.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $b.slashCommands = ["compact","cost"]
  workspace.projects[$project].tabs[$b].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$b].attentionSince = "<time>"
Claude/ListModels {"tabId":"$b"}
  = {"models":[{"value":"opus","displayName":"Opus","efforts":["low","high"]},{"value":"claude-opus-5-6","displayName":"claude-opus-5-6","efforts":["low","medium","high","xhigh","max"]},{"value":"claude-next-6","displayName":"claude-next-6","efforts":["low","medium","high","xhigh","max"]}]}
Tabs/Close {"tabId":"$s"}
  workspace.projects[$project].tabs = ["$a","$b","$other"]
