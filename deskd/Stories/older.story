# An older version has run until now, and this one takes its place while everybody works.

start
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"mate","name":"Agent mate","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"},{"id":"command","name":"Agent command","available":true,"signIn":"agent login"}]}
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
  $a.context = {"usedTokens":"1234","maxTokens":"200000"}
  $a.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $a.sessionId = "id 5"
  $a.slashCommands = ["compact","cost"]
  $a.tasks = [{"content":"Read","status":"TASK_STATUS_COMPLETED","activeForm":"Reading"},{"content":"Write","status":"TASK_STATUS_IN_PROGRESS","activeForm":"Writing"}]
  $a.weekShare = 0.4
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].tabs[$a].name = "look around"
  workspace.projects[$project].tabs[$a].sessionId = "id 5"
Tabs/Open kiro=tabId {"projectId":"$project","newAgent":{"agentId":"kiro"},"placement":{"alone":{}}}
  = {"tabId":"$kiro"}
  $kiro = {"tabId":"$kiro","turn":"TURN_STATE_IDLE","effort":"high","permissionMode":"default","draft":{}}
  workspace.projects[$project].focusedTab = "$kiro"
  workspace.projects[$project].tabs = ["$a","$kiro"]
  workspace.projects[$project].tabs[$kiro] = {"id":"$kiro","projectId":"$project","name":"Agent kiro","kind":"TAB_KIND_AGENT","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE","agentId":"kiro","agentName":"Agent kiro"}
  workspace.window.focusedTab = "$kiro"
  workspace.window.root.leaf = "$kiro"
Tabs/Open asks=tabId {"projectId":"$project","newAgent":{"agentId":"permission"},"placement":{"alone":{}}}
  = {"tabId":"$asks"}
  $asks = {"tabId":"$asks","turn":"TURN_STATE_IDLE","permissionMode":"default","draft":{}}
  workspace.projects[$project].focusedTab = "$asks"
  workspace.projects[$project].tabs = ["$a","$kiro","$asks"]
  workspace.projects[$project].tabs[$asks] = {"id":"$asks","projectId":"$project","name":"Agent permission","kind":"TAB_KIND_AGENT","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE","agentId":"permission","agentName":"Agent permission"}
  workspace.window.focusedTab = "$asks"
  workspace.window.root.leaf = "$asks"
Claude/Send until=asks:waiting {"tabId":"$asks","text":"clean up","priority":"PRIORITY_NEXT"}
  $asks item id 8 = {"id":"id 8","at":"<time>","userText":"clean up"}
  $asks item call-2 = {"id":"call-2","at":"<time>","toolCall":{"toolUseId":"call-2","name":"Run","summary":"rm -rf build"}}
  $asks item id 9 line 1 = {"id":"id 9 line 1","at":"<time>","permission":{"requestId":"id 9 line 1","toolName":"Run","summary":"rm -rf build"}}
  $asks notify {"tabId":"$asks","title":"Agent permission","body":"Agent permission needs you in work"}
  $asks.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"Run","toolSummary":"rm -rf build","runningTools":1,"toolStartedAt":"<time>"}
  $asks.model = "abliteration/abliterated-model"
  $asks.provider = "abliteration"
  $asks.sessionId = "fake-session"
  $asks.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$asks].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$asks].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$asks].attentionSince = "<time>"
  workspace.projects[$project].tabs[$asks].sessionId = "fake-session"
  workspace.projects[$project].waiting = 1
silence ms=3000
  workspace.projects[$project].tabs[$asks].kept = true
Claude/Send until=a:working {"tabId":"$a","text":"work through","priority":"PRIORITY_NEXT"}
  $a item id 10 = {"id":"id 10","at":"<time>","userText":"work through"}
  $a item m41#0 = {"id":"m41#0","at":"<time>","assistantText":"It takes half a minute."}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
Claude/Send until=kiro:working {"tabId":"$kiro","text":"take your time","priority":"PRIORITY_NEXT"}
  $kiro item id 11 = {"id":"id 11","at":"<time>","userText":"take your time"}
  $kiro item id 12 line 1 = {"id":"id 12 line 1","at":"<time>","assistantText":"I begin. "}
  $kiro.liveness = {"turnStartedAt":"<time>","phase":"PHASE_RESPONDING","phaseStartedAt":"<time>","outputTokens":"2"}
  $kiro.model = "claude-opus-5.5"
  $kiro.sessionId = "fake-session"
  $kiro.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$kiro].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].tabs[$kiro].kept = true
  workspace.projects[$project].tabs[$kiro].sessionId = "fake-session"
  workspace.projects[$project].working = 2
install
  $asks notify {"tabId":"$asks","title":"Agent permission","body":"Agent permission needs you in work"}
  workspace.agents = ["codex","opencode","omp","kiro","turn","permission","live","mate","cancel","auth","folder","env","command"]
  workspace.agents[codex] = {"id":"codex","name":"Codex","signIn":"codex login"}
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$a].attentionSince is gone
lets turn=through until=a:idle
  $a item m42#0 = {"id":"m42#0","at":"<time>","assistantText":"And it is whole."}
  $a item worked:id 10 = {"id":"worked:id 10","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"look around","body":"Claude finished in work"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].working = 1
lets turn=time until=kiro:idle
  $kiro item id 12 line 1 goes on: "I am done."
  $kiro notify {"tabId":"$kiro","title":"Agent kiro","body":"Agent kiro finished in work"}
  $kiro.liveness is gone
  $kiro.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$kiro].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$kiro].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$kiro].attentionSince = "<time>"
  workspace.projects[$project].working is gone

# Each has gone on in its turn. Nothing was cut, and nobody was told to carry on.
running
  = ["a"]
Claude/History {"tabId":"$a"}
  = {"items":["id 4 as told","m2#0 as told","t1 as told","t2 as told","m4#0 as told","worked:id 4 as told","id 10 as told","m41#0 as told","m42#0 as told","worked:id 10 as told"],"state":"as told"}
Claude/History {"tabId":"$kiro"}
  = {"items":["id 11 as told","id 12 line 1 as told"],"state":"as told"}
Claude/Answer until=asks:idle {"tabId":"$asks","requestId":"$question","allow":{}}
  $asks item id 9 line 1.permission.allowed = true
  $asks item id 9 line 1.permission.answered = true
  $asks item id 9 line 2 = {"id":"id 9 line 2","at":"<time>","assistantText":"chose yes"}
  $asks notify {"tabId":"$asks","title":"Agent permission","body":"Agent permission finished in work"}
  $asks.liveness is gone
  $asks.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$asks].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$asks].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].waiting is gone
Claude/History {"tabId":"$asks"}
  = {"items":["id 8 as told","call-2 as told","id 9 line 1 as told","id 9 line 2 as told"],"state":"as told"}
