# One conversation, and the agents that go on with it.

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
Claude/SetAgent {"tabId":"$a","agentId":"nobody"}
  ! not_found: No such agent
Claude/SetAgent {"tabId":"$a","agentId":"opencode"}
  ! failed_precondition: OpenCode (opencode) was not found on deskd's PATH
Claude/SetAgent {"tabId":"$a","agentId":"claude"}

# Another one has it at once when nothing runs, and is told what was said with the next message.
Claude/SetAgent {"tabId":"$a","agentId":"mate"}
  $a historyReset {"tabId":"$a"}
  $a.context is gone
  $a.effort is gone
  $a.mcpServers is gone
  $a.model is gone
  $a.sessionId is gone
  $a.slashCommands is gone
  $a.tasks is gone
  $a.weekShare is gone
  workspace.projects[$project].tabs[$a].agentId = "mate"
  workspace.projects[$project].tabs[$a].agentName = "Agent mate"
  workspace.projects[$project].tabs[$a].kept = true
  workspace.projects[$project].tabs[$a].kind = "TAB_KIND_AGENT"
  workspace.projects[$project].tabs[$a].sessionId is gone
Claude/Send until=a:idle {"tabId":"$a","text":"what do you know","priority":"PRIORITY_NEXT"}
  $a item id 6 = {"id":"id 6","at":"<time>","agentChange":{"agentId":"mate","agentName":"Agent mate","formerName":"Claude"}}
  $a item id 7 = {"id":"id 7","at":"<time>","userText":"what do you know"}
  $a item id 9 line 1 = {"id":"id 9 line 1","at":"<time>","assistantText":"I heard: look around, what do you know"}
  $a.model = "abliteration/abliterated-model"
  $a.provider = "abliteration"
  $a.sessionId = "id 8"
  workspace.projects[$project].tabs[$a].sessionId = "id 8"
Claude/History {"tabId":"$a"}
  = {"items":["id 4 as told","m2#0 as told","t1 as told","t2 as told","m4#0 as told","worked:id 4 as told",{"id":"id 10","at":"<time>","notice":"What Claude had on its list:\n- Read (done)\n- Write (begun)"},"id 6 as told","id 7 as told","id 9 line 1 as told"],"state":"as told"}

# Claude comes back to its own session, and is told only what it missed.
Claude/SetAgent {"tabId":"$a","agentId":"claude"}
  $a historyReset {"tabId":"$a"}
  $a.effort = "high"
  $a.model = "claude-opus-5-6"
  $a.provider is gone
  $a.sessionId = "id 5"
  $a.weekShare = 0.4
  workspace.projects[$project].tabs[$a].agentId is gone
  workspace.projects[$project].tabs[$a].agentName is gone
  workspace.projects[$project].tabs[$a].kind = "TAB_KIND_CLAUDE"
  workspace.projects[$project].tabs[$a].sessionId = "id 5"
Claude/Send until=a:idle {"tabId":"$a","text":"hello","priority":"PRIORITY_NEXT"}
  $a item id 11 = {"id":"id 11","at":"<time>","agentChange":{"agentId":"claude","agentName":"Claude","formerName":"Agent mate"}}
  $a item id 12 = {"id":"id 12","at":"<time>","userText":"hello"}
  $a item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $a item m1#0 goes on: "Good morning"
  $a item worked:id 12 = {"id":"worked:id 12","at":"<time>","workedMs":"<a while>"}
  $a.context = {"usedTokens":"1234","maxTokens":"200000"}
  $a.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $a.slashCommands = ["compact","cost"]
Claude/Send until=a:idle {"tabId":"$a","text":"what do you know","priority":"PRIORITY_NEXT"}
  $a item id 13 = {"id":"id 13","at":"<time>","userText":"what do you know"}
  $a item m43#0 = {"id":"m43#0","at":"<time>","assistantText":"I heard: look around, what do you know, hello, what do you know"}
  $a item worked:id 13 = {"id":"worked:id 13","at":"<time>","workedMs":"<a while>"}

# A turn is never cut. What is queued is for whoever comes, and so is what is chosen.
Claude/Send until=a:working {"tabId":"$a","text":"take a moment","priority":"PRIORITY_NEXT"}
  $a item id 14 = {"id":"id 14","at":"<time>","userText":"take a moment"}
  $a item m30#0 = {"id":"m30#0","at":"<time>","assistantText":"Wait."}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
Claude/SetAgent {"tabId":"$a","agentId":"live"}
  $a.nextAgent = "live"
  $a.nextSettings = {"model":"big","effort":"high","permissionMode":"auto","models":[{"value":"auto","displayName":"auto"},{"value":"big","displayName":"big","efforts":["low","medium","high"]},{"value":"small","displayName":"small","efforts":["low","medium","high"]}]}
Claude/SetModel {"tabId":"$a","model":"opus"}
  ! invalid_argument: Agent live does not offer opus
Claude/SetModel {"tabId":"$a","model":"small"}
  $a.nextSettings.model = "small"
Claude/SetEffort {"tabId":"$a","effort":"low"}
  $a.nextSettings.effort = "low"
Claude/SetPermissionMode {"tabId":"$a","mode":"plan"}
  ! invalid_argument: Agent live does not offer plan
Claude/SetPermissionMode {"tabId":"$a","mode":"default"}
  $a.nextSettings.permissionMode = "default"
Claude/Send {"tabId":"$a","text":"for the next","priority":"PRIORITY_NEXT"}
  = {"queuedId":"id 15"}
  $a.queue = [{"id":"id 15","text":"for the next"}]
Claude/SetAgent {"tabId":"$a","agentId":"claude"}
  $a.nextAgent is gone
  $a.nextSettings is gone
Claude/SetAgent {"tabId":"$a","agentId":"mate"}
  $a.nextAgent = "mate"
  $a.nextSettings = {"permissionMode":"auto","models":[{"value":"abliteration/abliterated-model","displayName":"abliteration/abliterated-model"},{"value":"other/model","displayName":"Other / Model"}]}
lets turn=moment
  $a item m31#0 = {"id":"m31#0","at":"<time>","assistantText":"There it is."}
  $a item worked:id 14 = {"id":"worked:id 14","at":"<time>","workedMs":"<a while>"}
  $a historyReset {"tabId":"$a"}
  $a item id 16 = {"id":"id 16","at":"<time>","agentChange":{"agentId":"mate","agentName":"Agent mate","formerName":"Claude"}}
  $a item id 17 = {"id":"id 17","at":"<time>","userText":"for the next"}
  $a item id 18 line 1 = {"id":"id 18 line 1","at":"<time>","assistantText":"All right."}
  $a.context is gone
  $a.effort is gone
  $a.liveness is gone
  $a.mcpServers is gone
  $a.model = "abliteration/abliterated-model"
  $a.nextAgent is gone
  $a.nextSettings is gone
  $a.provider = "abliteration"
  $a.queue is gone
  $a.sessionId = "id 8"
  $a.slashCommands is gone
  $a.turn = "TURN_STATE_IDLE"
  $a.weekShare is gone
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].agentId = "mate"
  workspace.projects[$project].tabs[$a].agentName = "Agent mate"
  workspace.projects[$project].tabs[$a].kind = "TAB_KIND_AGENT"
  workspace.projects[$project].tabs[$a].sessionId = "id 8"
  workspace.projects[$project].working is gone

# So it is over a restart, during the turn and before anything is said.
Claude/Send until=a:working {"tabId":"$a","text":"take a moment","priority":"PRIORITY_NEXT"}
  $a item id 19 = {"id":"id 19","at":"<time>","userText":"take a moment"}
  $a item id 18 line 2 = {"id":"id 18 line 2","at":"<time>","assistantText":"I begin. "}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_RESPONDING","phaseStartedAt":"<time>","outputTokens":"2"}
  $a.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
Claude/SetAgent {"tabId":"$a","agentId":"claude"}
  $a.nextAgent = "claude"
  $a.nextSettings = {"model":"claude-opus-5-6","effort":"high","permissionMode":"auto","models":[{"value":"opus","displayName":"Opus","efforts":["low","high"]},{"value":"claude-opus-5-6","displayName":"claude-opus-5-6","efforts":["low","medium","high","xhigh","max"]}]}
stop
start
  $a item id 10 = {"id":"id 10","at":"<time>","notice":"What Claude had on its list:\n- Read (done)\n- Write (begun)"}
  $a.liveness.outputTokens = "5"
  $a.nextSettings.models is gone
lets turn=mate
  $a item id 18 line 2 goes on: "I am done."
  $a historyReset {"tabId":"$a"}
  $a.effort = "high"
  $a.liveness is gone
  $a.model = "claude-opus-5-6"
  $a.nextAgent is gone
  $a.nextSettings is gone
  $a.provider is gone
  $a.sessionId = "id 5"
  $a.turn = "TURN_STATE_IDLE"
  $a.weekShare = 0.4
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].agentId is gone
  workspace.projects[$project].tabs[$a].agentName is gone
  workspace.projects[$project].tabs[$a].kind = "TAB_KIND_CLAUDE"
  workspace.projects[$project].tabs[$a].sessionId = "id 5"
  workspace.projects[$project].working is gone
stop
start
Claude/Send until=a:idle {"tabId":"$a","text":"what do you know","priority":"PRIORITY_NEXT"}
  $a item id 20 = {"id":"id 20","at":"<time>","agentChange":{"agentId":"claude","agentName":"Claude","formerName":"Agent mate"}}
  $a item id 21 = {"id":"id 21","at":"<time>","userText":"what do you know"}
  $a item m43#0.assistantText = "I heard: look around, what do you know, hello, what do you know, take a moment, for the next, take a moment, what do you know"
  $a item worked:id 21 = {"id":"worked:id 21","at":"<time>","workedMs":"<a while>"}
  $a.context = {"usedTokens":"1234","maxTokens":"200000"}
  $a.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $a.slashCommands = ["compact","cost"]

# What an agent leaves running ends with it, when the owner says so.
Claude/Send until=a:idle {"tabId":"$a","text":"run behind","priority":"PRIORITY_NEXT"}
  $a item id 22 = {"id":"id 22","at":"<time>","userText":"run behind"}
  $a item t7 = {"id":"t7","at":"<time>","toolCall":{"toolUseId":"t7","name":"Bash","summary":"serve --port 1","inputJson":"{\n  \"command\": \"serve --port 1\",\n  \"description\": \"Serves\",\n  \"run_in_background\": true\n}"}}
  $a item t7.toolCall.done = true
  $a item t7.toolCall.result = "Command running in background with ID: b1"
  $a item m16#0 = {"id":"m16#0","at":"<time>","assistantText":"It serves."}
  $a item worked:id 22 = {"id":"worked:id 22","at":"<time>","workedMs":"<a while>"}
  $a.background = [{"id":"b1","kind":"local_bash","description":"Serves"}]
  $a.runs = [{"id":"b1","toolUseId":"t7","kind":"RUN_KIND_SHELL","description":"Serves","command":"serve --port 1","background":true,"status":"RUN_STATUS_RUNNING","startedAt":"<time>","hasOutput":true}]
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
Claude/SetAgent {"tabId":"$a","agentId":"mate"}
  = {"wouldEnd":["serve --port 1"]}
Claude/SetAgent {"tabId":"$a","agentId":"mate","endingConfirmed":true}
  $a historyReset {"tabId":"$a"}
  $a.background is gone
  $a.context is gone
  $a.effort is gone
  $a.mcpServers is gone
  $a.model is gone
  $a.runs is gone
  $a.sessionId = "id 8"
  $a.slashCommands is gone
  $a.weekShare is gone
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].agentId = "mate"
  workspace.projects[$project].tabs[$a].agentName = "Agent mate"
  workspace.projects[$project].tabs[$a].kind = "TAB_KIND_AGENT"
  workspace.projects[$project].tabs[$a].sessionId = "id 8"
  workspace.projects[$project].working is gone
Claude/Send until=a:idle {"tabId":"$a","text":"what do you know","priority":"PRIORITY_NEXT"}
  $a item id 23 = {"id":"id 23","at":"<time>","agentChange":{"agentId":"mate","agentName":"Agent mate","formerName":"Claude"}}
  $a item id 24 = {"id":"id 24","at":"<time>","userText":"what do you know"}
  $a item id 25 line 1 = {"id":"id 25 line 1","at":"<time>","assistantText":"I heard: look around, what do you know, hello, what do you know, take a moment, for the next, take a moment, what do you know, run behind, what do you know"}
  $a.model = "abliteration/abliterated-model"
  $a.provider = "abliteration"
running
  = []
stop
