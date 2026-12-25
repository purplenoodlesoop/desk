# Another package is installed while deskd runs.

start
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"},{"id":"command","name":"Agent command","available":true,"signIn":"agent login"}]}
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
install
  workspace.projects[$project].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$a].attentionSince is gone
lets turn=through until=a:idle
  $a item m42#0 = {"id":"m42#0","at":"<time>","assistantText":"And it is whole."}
  $a item worked:id 7 = {"id":"worked:id 7","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"look around","body":"Claude finished in work"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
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

# The same with agents of other makers: a command that runs, a question that waits and a turn that goes
# on. Nothing is cut, and nothing is asked or told twice.
Tabs/Open command=tabId {"projectId":"$project","newAgent":{"agentId":"command"},"placement":{"alone":{}}}
  = {"tabId":"$command"}
  $command = {"tabId":"$command","turn":"TURN_STATE_IDLE","permissionMode":"default","draft":{}}
  workspace.projects[$project].focusedTab = "$command"
  workspace.projects[$project].tabs = ["$a","$s","$command"]
  workspace.projects[$project].tabs[$command] = {"id":"$command","projectId":"$project","name":"Agent command","kind":"TAB_KIND_AGENT","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE","agentId":"command","agentName":"Agent command"}
  workspace.window.focusedTab = "$command"
  workspace.window.root.leaf = "$command"
Claude/Send until=command:working {"tabId":"$command","text":"make it","priority":"PRIORITY_NEXT"}
  $command item id 9 = {"id":"id 9","at":"<time>","userText":"make it"}
  $command item id 10 line 1 = {"id":"id 10 line 1","at":"<time>","assistantText":"I run it. "}
  $command.liveness = {"turnStartedAt":"<time>","phase":"PHASE_RESPONDING","phaseStartedAt":"<time>","outputTokens":"3"}
  $command.model = "abliteration/abliterated-model"
  $command.provider = "abliteration"
  $command.sessionId = "fake-session"
  $command.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$command].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].tabs[$command].kept = true
  workspace.projects[$project].tabs[$command].sessionId = "fake-session"
  workspace.projects[$project].working = 1
Tabs/Open long=tabId {"projectId":"$project","newAgent":{"agentId":"cancel"},"placement":{"alone":{}}}
  = {"tabId":"$long"}
  $long = {"tabId":"$long","turn":"TURN_STATE_IDLE","permissionMode":"default","draft":{}}
  workspace.projects[$project].focusedTab = "$long"
  workspace.projects[$project].tabs = ["$a","$s","$command","$long"]
  workspace.projects[$project].tabs[$long] = {"id":"$long","projectId":"$project","name":"Agent cancel","kind":"TAB_KIND_AGENT","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE","agentId":"cancel","agentName":"Agent cancel"}
  workspace.window.focusedTab = "$long"
  workspace.window.root.leaf = "$long"
Claude/Send until=long:working {"tabId":"$long","text":"go","priority":"PRIORITY_NEXT"}
  $long item id 12 = {"id":"id 12","at":"<time>","userText":"go"}
  $long item id 13 line 1 = {"id":"id 13 line 1","at":"<time>","assistantText":"working"}
  $long.liveness = {"turnStartedAt":"<time>","phase":"PHASE_RESPONDING","phaseStartedAt":"<time>","outputTokens":"2"}
  $long.model = "abliteration/abliterated-model"
  $long.provider = "abliteration"
  $long.sessionId = "fake-session"
  $long.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$long].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].tabs[$long].kept = true
  workspace.projects[$project].tabs[$long].sessionId = "fake-session"
  workspace.projects[$project].working = 2
Claude/Send next=queuedId {"tabId":"$long","text":"and then","priority":"PRIORITY_NEXT"}
  = {"queuedId":"$next"}
  $long.queue = [{"id":"$next","text":"and then"}]
Tabs/Open asks=tabId {"projectId":"$project","newAgent":{"agentId":"permission"},"placement":{"alone":{}}}
  = {"tabId":"$asks"}
  $asks = {"tabId":"$asks","turn":"TURN_STATE_IDLE","permissionMode":"default","draft":{}}
  workspace.projects[$project].focusedTab = "$asks"
  workspace.projects[$project].tabs = ["$a","$s","$command","$long","$asks"]
  workspace.projects[$project].tabs[$asks] = {"id":"$asks","projectId":"$project","name":"Agent permission","kind":"TAB_KIND_AGENT","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE","agentId":"permission","agentName":"Agent permission"}
  workspace.window.focusedTab = "$asks"
  workspace.window.root.leaf = "$asks"
Claude/Send until=asks:waiting {"tabId":"$asks","text":"clean up","priority":"PRIORITY_NEXT"}
  $asks item id 16 = {"id":"id 16","at":"<time>","userText":"clean up"}
  $asks item call-2 = {"id":"call-2","at":"<time>","toolCall":{"toolUseId":"call-2","name":"Run","summary":"rm -rf build"}}
  $asks item id 17 line 1 = {"id":"id 17 line 1","at":"<time>","permission":{"requestId":"id 17 line 1","toolName":"Run","summary":"rm -rf build"}}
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
  workspace.projects[$project].tabs[$asks].kept = true
  workspace.projects[$project].tabs[$asks].sessionId = "fake-session"
  workspace.projects[$project].waiting = 1
install
  $asks notify {"tabId":"$asks","title":"Agent permission","body":"Agent permission needs you in work"}
  $a.slashCommands is gone
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$a].attentionSince is gone
lets turn=made until=command:idle
  $command item id 10 line 1 goes on: "It has run."
  $command notify {"tabId":"$command","title":"Agent command","body":"Agent command finished in work"}
  $command.liveness is gone
  $command.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$command].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$command].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$command].attentionSince = "<time>"
  workspace.projects[$project].working = 1
Claude/History {"tabId":"$command"}
  = {"items":["id 9 as told","id 10 line 1 as told"],"state":"as told"}
Claude/History {"tabId":"$long"}
  = {"items":["id 12 as told","id 13 line 1 as told"],"state":"as told"}
Claude/History {"tabId":"$asks"}
  = {"items":["id 16 as told","call-2 as told","id 17 line 1 as told"],"state":"as told"}
Claude/Answer until=asks:idle {"tabId":"$asks","requestId":"$question","allow":{}}
  $asks item id 17 line 1.permission.allowed = true
  $asks item id 17 line 1.permission.answered = true
  $asks item id 17 line 2 = {"id":"id 17 line 2","at":"<time>","assistantText":"chose yes"}
  $asks notify {"tabId":"$asks","title":"Agent permission","body":"Agent permission finished in work"}
  $asks.liveness is gone
  $asks.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$asks].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$asks].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].waiting is gone
Claude/Interrupt until=long:idle {"tabId":"$long"}
  $long item id 18 = {"id":"id 18","at":"<time>","interrupted":"Interrupted by the owner."}
  $long notify {"tabId":"$long","title":"Agent cancel","body":"Agent cancel finished in work"}
  $long.liveness is gone
  $long.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$long].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$long].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$long].attentionSince = "<time>"
  workspace.projects[$project].working is gone
Claude/DropQueued {"tabId":"$long","queuedId":"$next"}
  $long.queue is gone

# One of before that does not know of agents that are held: they end, and a turn is told to carry on.
Claude/Send until=long:working {"tabId":"$long","text":"go","priority":"PRIORITY_NEXT"}
  $long item id 19 = {"id":"id 19","at":"<time>","userText":"go"}
  $long item id 13 line 2 = {"id":"id 13 line 2","at":"<time>","assistantText":"working"}
  $long.liveness = {"turnStartedAt":"<time>","phase":"PHASE_RESPONDING","phaseStartedAt":"<time>","outputTokens":"2"}
  $long.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$long].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
install
  $long item id 20 = {"id":"id 20","at":"<time>","notice":"Agent cancel cannot reload earlier sessions; this is a new one."}
  $long item id 21 = {"id":"id 21","at":"<time>","interrupted":"deskd stopped during this turn."}
  $long item id 22 = {"id":"id 22","at":"<time>","userText":"deskd was restarted while this turn was running, which cut it short. Carry on from where you stopped."}
  $long item id 23 line 1 = {"id":"id 23 line 1","at":"<time>","assistantText":"working"}
  $asks.model is gone
  $asks.provider is gone
  $command.model is gone
  $command.provider is gone
  workspace.projects[$project].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$asks].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$asks].attentionSince is gone
  workspace.projects[$project].tabs[$command].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$command].attentionSince is gone
  workspace.projects[$project].tabs[$long].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$long].attentionSince is gone
Claude/History {"tabId":"$long"}
  = {"items":["id 12 as told","id 13 line 1 as told","id 18 as told","id 19 as told","id 13 line 2 as told","id 20 as told","id 21 as told","id 22 as told","id 23 line 1 as told"],"state":"as told"}
Claude/Send until=command:working {"tabId":"$command","text":"once more","priority":"PRIORITY_NEXT"}
  $command item id 24 = {"id":"id 24","at":"<time>","notice":"Agent command cannot reload earlier sessions; this is a new one."}
  $command item id 25 = {"id":"id 25","at":"<time>","userText":"once more"}
  $command item id 26 line 1 = {"id":"id 26 line 1","at":"<time>","assistantText":"I run it. "}
  $command.liveness = {"turnStartedAt":"<time>","phase":"PHASE_RESPONDING","phaseStartedAt":"<time>","outputTokens":"3"}
  $command.model = "abliteration/abliterated-model"
  $command.provider = "abliteration"
  $command.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$command].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 2
lets turn=made until=command:idle
  $command item id 26 line 1 goes on: "It has run."
  $command notify {"tabId":"$command","title":"Agent command","body":"Agent command finished in work"}
  $command.liveness is gone
  $command.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$command].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$command].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$command].attentionSince = "<time>"
  workspace.projects[$project].working = 1
Tabs/Close {"tabId":"$s"}
  workspace.projects[$project].tabs = ["$a","$command","$long","$asks"]
