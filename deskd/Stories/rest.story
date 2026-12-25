# Sessions that nobody asks anything for a while, which is short here. One rests unless it has a
# timer or something that runs behind, has spoken with another session, or had a turn cut: nobody
# says then what still runs in it.

set DESK_REST_AFTER=3
start
  resync {}
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"},{"id":"command","name":"Agent command","available":true,"signIn":"agent login"}]}
Workspace/AddProject project=projectId {"folder":"$work"}
  = {"projectId":"$project"}
  workspace.projects = [{"id":"$project","folder":"$work","name":"work","attention":"ATTENTION_NONE","folding":"FOLDING_AUTO"}]
Tabs/Open plain=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$plain"}
  $plain = {"tabId":"$plain","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$plain"
  workspace.projects[$project].tabs = [{"id":"$plain","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}]
  workspace.window.focusedTab = "$plain"
  workspace.window.root = {"leaf":"$plain"}
Tabs/Open timer=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$timer"}
  $timer = {"tabId":"$timer","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$timer"
  workspace.projects[$project].tabs = ["$plain","$timer"]
  workspace.projects[$project].tabs[$timer] = {"id":"$timer","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$timer"
  workspace.window.root.leaf = "$timer"
Tabs/Open talker=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$talker"}
  $talker = {"tabId":"$talker","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$talker"
  workspace.projects[$project].tabs = ["$plain","$timer","$talker"]
  workspace.projects[$project].tabs[$talker] = {"id":"$talker","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$talker"
  workspace.window.root.leaf = "$talker"
Tabs/Open behind=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$behind"}
  $behind = {"tabId":"$behind","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$behind"
  workspace.projects[$project].tabs = ["$plain","$timer","$talker","$behind"]
  workspace.projects[$project].tabs[$behind] = {"id":"$behind","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$behind"
  workspace.window.root.leaf = "$behind"
Tabs/Open cut=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$cut"}
  $cut = {"tabId":"$cut","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$cut"
  workspace.projects[$project].tabs = ["$plain","$timer","$talker","$behind","$cut"]
  workspace.projects[$project].tabs[$cut] = {"id":"$cut","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$cut"
  workspace.window.root.leaf = "$cut"
Claude/Send until=plain:idle {"tabId":"$plain","text":"look around","priority":"PRIORITY_NEXT"}
  $plain item id 8 = {"id":"id 8","at":"<time>","userText":"look around"}
  $plain item m2#0 = {"id":"m2#0","at":"<time>","assistantText":"I look."}
  $plain item t1 = {"id":"t1","at":"<time>","toolCall":{"toolUseId":"t1","name":"Read","summary":"/work/a.txt","inputJson":"{\n  \"file_path\": \"/work/a.txt\"\n}"}}
  $plain item t1.toolCall.done = true
  $plain item t1.toolCall.result = "1\tfirst line"
  $plain item t2 = {"id":"t2","at":"<time>","toolCall":{"toolUseId":"t2","name":"TodoWrite","inputJson":"{\n  \"todos\": [\n    {\n      \"content\": \"Read\",\n      \"status\": \"completed\",\n      \"activeForm\": \"Reading\"\n    },\n    {\n      \"content\": \"Write\",\n      \"status\": \"in_progress\",\n      \"activeForm\": \"Writing\"\n    }\n  ]\n}"}}
  $plain item t2.toolCall.done = true
  $plain item t2.toolCall.result = "ok"
  $plain item m4#0 = {"id":"m4#0","at":"<time>","assistantText":"Done looking."}
  $plain item worked:id 8 = {"id":"worked:id 8","at":"<time>","workedMs":"<a while>"}
  $plain notify {"tabId":"$plain","title":"Claude","body":"Claude finished in work"}
  $plain.context = {"usedTokens":"1234","maxTokens":"200000"}
  $plain.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $plain.sessionId = "id 9"
  $plain.slashCommands = ["compact","cost"]
  $plain.tasks = [{"content":"Read","status":"TASK_STATUS_COMPLETED","activeForm":"Reading"},{"content":"Write","status":"TASK_STATUS_IN_PROGRESS","activeForm":"Writing"}]
  $plain.weekShare = 0.4
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$plain].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$plain].attentionSince = "<time>"
  workspace.projects[$project].tabs[$plain].name = "look around"
  workspace.projects[$project].tabs[$plain].sessionId = "id 9"
Claude/Send until=timer:idle {"tabId":"$timer","text":"remind me","priority":"PRIORITY_NEXT"}
  $timer item id 10 = {"id":"id 10","at":"<time>","userText":"remind me"}
  $timer item t12 = {"id":"t12","at":"<time>","toolCall":{"toolUseId":"t12","name":"CronCreate","summary":"go on","inputJson":"{\n  \"cron\": \"0 9 * * *\",\n  \"prompt\": \"go on\",\n  \"recurring\": true\n}"}}
  $timer item t12.toolCall.done = true
  $timer item t12.toolCall.result = "Scheduled"
  $timer item m36#0 = {"id":"m36#0","at":"<time>","assistantText":"I will."}
  $timer item worked:id 10 = {"id":"worked:id 10","at":"<time>","workedMs":"<a while>"}
  $timer notify {"tabId":"$timer","title":"Claude","body":"Claude finished in work"}
  $plain.weekShare = 0.2
  $timer.context = {"usedTokens":"1234","maxTokens":"200000"}
  $timer.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $timer.sessionId = "id 11"
  $timer.slashCommands = ["compact","cost"]
  $timer.weekShare = 0.2
  workspace.projects[$project].tabs[$timer].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$timer].attentionSince = "<time>"
  workspace.projects[$project].tabs[$timer].name = "remind me"
  workspace.projects[$project].tabs[$timer].sessionId = "id 11"
Claude/Send until=talker:idle {"tabId":"$talker","text":"tell the others","priority":"PRIORITY_NEXT"}
  $talker item id 12 = {"id":"id 12","at":"<time>","userText":"tell the others"}
  $talker item t14 = {"id":"t14","at":"<time>","toolCall":{"toolUseId":"t14","name":"SendMessage","summary":"api-worker","inputJson":"{\n  \"to\": \"api-worker\",\n  \"message\": \"It is done\"\n}"}}
  $talker item t14.toolCall.done = true
  $talker item t14.toolCall.result = "Sent"
  $talker item m40#0 = {"id":"m40#0","at":"<time>","assistantText":"Told."}
  $talker item worked:id 12 = {"id":"worked:id 12","at":"<time>","workedMs":"<a while>"}
  $talker notify {"tabId":"$talker","title":"Claude","body":"Claude finished in work"}
  $plain.weekShare = 0.13333333333333333
  $talker.context = {"usedTokens":"1234","maxTokens":"200000"}
  $talker.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $talker.sessionId = "id 13"
  $talker.slashCommands = ["compact","cost"]
  $talker.weekShare = 0.13333333333333333
  $timer.weekShare = 0.13333333333333333
  workspace.projects[$project].tabs[$talker].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$talker].attentionSince = "<time>"
  workspace.projects[$project].tabs[$talker].name = "tell the others"
  workspace.projects[$project].tabs[$talker].sessionId = "id 13"
Claude/Send until=behind:idle {"tabId":"$behind","text":"run behind","priority":"PRIORITY_NEXT"}
  $behind item id 14 = {"id":"id 14","at":"<time>","userText":"run behind"}
  $behind item t7 = {"id":"t7","at":"<time>","toolCall":{"toolUseId":"t7","name":"Bash","summary":"serve --port 1","inputJson":"{\n  \"command\": \"serve --port 1\",\n  \"description\": \"Serves\",\n  \"run_in_background\": true\n}"}}
  $behind item t7.toolCall.done = true
  $behind item t7.toolCall.result = "Command running in background with ID: b1"
  $behind item m16#0 = {"id":"m16#0","at":"<time>","assistantText":"It serves."}
  $behind item worked:id 14 = {"id":"worked:id 14","at":"<time>","workedMs":"<a while>"}
  $behind notify {"tabId":"$behind","title":"Claude","body":"Claude finished in work"}
  $behind.background = [{"id":"b1","kind":"local_bash","description":"Serves"}]
  $behind.context = {"usedTokens":"1234","maxTokens":"200000"}
  $behind.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $behind.runs = [{"id":"b1","toolUseId":"t7","kind":"RUN_KIND_SHELL","description":"Serves","command":"serve --port 1","background":true,"status":"RUN_STATUS_RUNNING","startedAt":"<time>","hasOutput":true}]
  $behind.sessionId = "id 15"
  $behind.slashCommands = ["compact","cost"]
  $behind.weekShare = 0.1
  $plain.weekShare = 0.1
  $talker.weekShare = 0.1
  $timer.weekShare = 0.1
  workspace.projects[$project].tabs[$behind].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].tabs[$behind].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$behind].attentionSince = "<time>"
  workspace.projects[$project].tabs[$behind].name = "run behind"
  workspace.projects[$project].tabs[$behind].sessionId = "id 15"
  workspace.projects[$project].working = 1
Claude/Send until=cut:working {"tabId":"$cut","text":"take long","priority":"PRIORITY_NEXT"}
  $cut item id 16 = {"id":"id 16","at":"<time>","userText":"take long"}
  $cut item m9#0 = {"id":"m9#0","at":"<time>","assistantText":"This takes a while."}
  $cut.context = {"usedTokens":"1234","maxTokens":"200000"}
  $cut.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $cut.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $cut.sessionId = "id 17"
  $cut.slashCommands = ["compact","cost"]
  $cut.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$cut].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].tabs[$cut].sessionId = "id 17"
  workspace.projects[$project].working = 2
Claude/Interrupt until=cut:idle {"tabId":"$cut"}
  $cut item id 18 = {"id":"id 18","at":"<time>","interrupted":"Interrupted by the owner."}
  $cut item id 16 line 1 = {"id":"id 16 line 1","at":"<time>","notice":"The turn ended with error during execution."}
  $cut item worked:id 16 = {"id":"worked:id 16","at":"<time>","workedMs":"<a while>"}
  $cut notify {"tabId":"$cut","title":"Claude","body":"Claude finished in work"}
  $behind.weekShare = 0.08
  $cut.liveness is gone
  $cut.turn = "TURN_STATE_IDLE"
  $cut.weekShare = 0.08
  $plain.weekShare = 0.08
  $talker.weekShare = 0.08
  $timer.weekShare = 0.08
  workspace.projects[$project].tabs[$cut].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$cut].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$cut].attentionSince = "<time>"
  workspace.projects[$project].tabs[$cut].name = "take long"
  workspace.projects[$project].working = 1
rest ms=10000
running
  = ["timer", "talker", "behind", "cut"]
Workspace/Get
  = {"workspace":"as told"}

# The next message finds the conversation whole.
Claude/Send until=plain:idle {"tabId":"$plain","text":"and on","priority":"PRIORITY_NEXT"}
  $plain item id 19 = {"id":"id 19","at":"<time>","userText":"and on"}
  $plain item m0#0 = {"id":"m0#0","at":"<time>","assistantText":"Yes."}
  $plain item worked:id 19 = {"id":"worked:id 19","at":"<time>","workedMs":"<a while>"}
Claude/History {"tabId":"$plain"}
  = {"items":["id 8 as told","m2#0 as told","t1 as told","t2 as told","m4#0 as told","worked:id 8 as told","id 19 as told","m0#0 as told","worked:id 19 as told"],"state":"as told"}
Claude/Send until=timer:idle {"tabId":"$timer","text":"forget it","priority":"PRIORITY_NEXT"}
  $timer item id 20 = {"id":"id 20","at":"<time>","userText":"forget it"}
  $timer item t13 = {"id":"t13","at":"<time>","toolCall":{"toolUseId":"t13","name":"CronDelete","summary":"cron-0","inputJson":"{\n  \"id\": \"cron-0\"\n}"}}
  $timer item t13.toolCall.done = true
  $timer item t13.toolCall.result = "Cancelled"
  $timer item m38#0 = {"id":"m38#0","at":"<time>","assistantText":"Forgotten."}
  $timer item worked:id 20 = {"id":"worked:id 20","at":"<time>","workedMs":"<a while>"}
rest ms=10000
running
  = ["talker", "behind", "cut"]
stop
start
  resync {}
  $cut item id 21 = {"id":"id 21","at":"<time>","userText":"[Request interrupted by user]"}
  $cut.slashCommands is gone
  $plain.context is gone
  $plain.mcpServers is gone
  $plain.slashCommands is gone
  $talker.slashCommands is gone
  $timer.context is gone
  $timer.mcpServers is gone
  $timer.slashCommands is gone
  workspace.projects[$project].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$behind].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$behind].attentionSince is gone
  workspace.projects[$project].tabs[$cut].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$cut].attentionSince is gone
  workspace.projects[$project].tabs[$plain].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$plain].attentionSince is gone
  workspace.projects[$project].tabs[$talker].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$talker].attentionSince is gone
  workspace.projects[$project].tabs[$timer].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$timer].attentionSince is gone

# Looked at, it is there again.
Workspace/ReportView {"windowFocused":true,"shownTabIds":["$plain"]}
  $plain.context = {"usedTokens":"1234","maxTokens":"200000"}
  $plain.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
rest ms=2000
running
  = ["plain", "talker", "behind", "cut"]
rest ms=10000
running
  = ["talker", "behind", "cut"]
Claude/History {"tabId":"$plain"}
  = {"items":["id 8 as told","m2#0 as told","t1 as told","t2 as told","m4#0 as told","worked:id 8 as told","id 19 as told","m0#0 as told","worked:id 19 as told"],"state":"as told"}
Claude/History {"tabId":"$timer"}
  = {"items":["id 10 as told","t12 as told","m36#0 as told","worked:id 10 as told","id 20 as told","t13 as told","m38#0 as told","worked:id 20 as told"],"state":"as told"}
