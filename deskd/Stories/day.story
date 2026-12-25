# A day at desk: every kind of call once, also with what makes no sense.

start
  resync {}
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"},{"id":"command","name":"Agent command","available":true,"signIn":"agent login"}]}
Workspace/Get
  = {"workspace":"as told"}
Workspace/AddProject project=projectId {"folder":"$work"}
  = {"projectId":"$project"}
  workspace.projects = [{"id":"$project","folder":"$work","name":"work","attention":"ATTENTION_NONE","folding":"FOLDING_AUTO"}]
Workspace/AddProject {"folder":"$work"}
  = {"projectId":"$project"}
Workspace/AddProject {"folder":"relative"}
  ! invalid_argument: The folder must be an absolute path
Workspace/AddProject {"folder":"/nowhere/at/all"}
  ! invalid_argument: The folder does not exist
Workspace/RenameProject {"projectId":"$project","name":"The work"}
  workspace.projects[$project].name = "The work"
Workspace/RenameProject {"projectId":"none","name":"x"}
  ! not_found: No such project
Status/GetStatus
  = {"status":"as told"}

# A tab, and what is said in it.
Tabs/Open {"projectId":"$project","placement":{"alone":{}}}
  ! invalid_argument: Say what the tab opens
Tabs/Open {"projectId":"none","newClaude":{},"placement":{"alone":{}}}
  ! not_found: No such project
Tabs/Open {"projectId":"$project","newClaude":{},"labels":{"a b":"x"}}
  ! invalid_argument: A label's key is a plain name of letters, digits, ".", "_" or "-", not "a b"
Tabs/Open {"projectId":"$project","newAgent":{"agentId":"nobody"}}
  ! not_found: No such agent
Tabs/Open {"projectId":"$project","newAgent":{"agentId":"opencode"}}
  ! failed_precondition: OpenCode (opencode) was not found on deskd's PATH
Tabs/Open {"projectId":"$project","attachClaude":{"sessionId":"11111111-1111-4111-8111-111111111111"}}
  ! not_found: No such session in this folder
Tabs/Open a=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$a"}
  workspace.projects[$project].focusedTab = "$a"
  workspace.projects[$project].tabs = [{"id":"$a","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}]
  workspace.window.focusedTab = "$a"
  workspace.window.root = {"leaf":"$a"}
Claude/History {"tabId":"$a"}
  = {"state":{"tabId":"$a","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}}
Claude/History {"tabId":"none"}
  ! not_found: Not a Claude tab
Claude/Send until=a:idle {"tabId":"$a","text":"hello","priority":"PRIORITY_NEXT"}
  $a item id 4 = {"id":"id 4","at":"<time>","userText":"hello"}
  $a item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $a item m1#0 goes on: "Good morning"
  $a item worked:id 4 = {"id":"worked:id 4","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"Claude","body":"Claude finished in The work"}
  $a = {"tabId":"$a","sessionId":"id 5","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","context":{"usedTokens":"1234","maxTokens":"200000"},"mcpServers":[{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}],"draft":{},"slashCommands":["compact","cost"],"weekShare":0.4}
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].tabs[$a].name = "hello"
  workspace.projects[$project].tabs[$a].sessionId = "id 5"
Claude/History {"tabId":"$a"}
  = {"items":["id 4 as told","m1#0 as told","worked:id 4 as told"],"state":"as told"}
Claude/Send until=a:idle {"tabId":"$a","text":"look around","priority":"PRIORITY_NEXT"}
  $a item id 6 = {"id":"id 6","at":"<time>","userText":"look around"}
  $a item m2#0 = {"id":"m2#0","at":"<time>","assistantText":"I look."}
  $a item t1 = {"id":"t1","at":"<time>","toolCall":{"toolUseId":"t1","name":"Read","summary":"/work/a.txt","inputJson":"{\n  \"file_path\": \"/work/a.txt\"\n}"}}
  $a item t1.toolCall.done = true
  $a item t1.toolCall.result = "1\tfirst line"
  $a item t2 = {"id":"t2","at":"<time>","toolCall":{"toolUseId":"t2","name":"TodoWrite","inputJson":"{\n  \"todos\": [\n    {\n      \"content\": \"Read\",\n      \"status\": \"completed\",\n      \"activeForm\": \"Reading\"\n    },\n    {\n      \"content\": \"Write\",\n      \"status\": \"in_progress\",\n      \"activeForm\": \"Writing\"\n    }\n  ]\n}"}}
  $a item t2.toolCall.done = true
  $a item t2.toolCall.result = "ok"
  $a item m4#0 = {"id":"m4#0","at":"<time>","assistantText":"Done looking."}
  $a item worked:id 6 = {"id":"worked:id 6","at":"<time>","workedMs":"<a while>"}
  $a.tasks = [{"content":"Read","status":"TASK_STATUS_COMPLETED","activeForm":"Reading"},{"content":"Write","status":"TASK_STATUS_IN_PROGRESS","activeForm":"Writing"}]
Claude/Send until=a:waiting {"tabId":"$a","text":"make a file","priority":"PRIORITY_NEXT"}
  $a item id 7 = {"id":"id 7","at":"<time>","userText":"make a file"}
  $a item t3 = {"id":"t3","at":"<time>","toolCall":{"toolUseId":"t3","name":"Bash","summary":"touch made.txt","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}"}}
  $a item id 8 = {"id":"id 8","at":"<time>","permission":{"requestId":"id 8","toolName":"Bash","inputJson":"{\n  \"command\": \"touch made.txt\",\n  \"description\": \"Makes a file\"\n}","summary":"touch made.txt"}}
  $a notify {"tabId":"$a","title":"hello","body":"Claude needs you in The work"}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"Bash","toolSummary":"touch made.txt","runningTools":1,"toolStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].waiting = 1
Workspace/ShowNextNeedingYou
  = {"tabId":"$a"}
Claude/Answer {"tabId":"$a","requestId":"nothing","allow":{}}
  ! not_found: That request is no longer waiting
Claude/Answer {"tabId":"$a","requestId":"$question"}
  ! invalid_argument: Say what the answer is
Claude/Answer until=a:idle {"tabId":"$a","requestId":"$question","allow":{}}
  $a item id 8.permission.allowed = true
  $a item id 8.permission.answered = true
  $a item t3.toolCall.done = true
  $a item t3.toolCall.result = "made"
  $a item m6#0 = {"id":"m6#0","at":"<time>","assistantText":"It is made."}
  $a item worked:id 7 = {"id":"worked:id 7","at":"<time>","workedMs":"<a while>"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].waiting is gone
Claude/Send until=a:waiting {"tabId":"$a","text":"ask me","priority":"PRIORITY_NEXT"}
  $a item id 9 = {"id":"id 9","at":"<time>","userText":"ask me"}
  $a item t4 = {"id":"t4","at":"<time>","toolCall":{"toolUseId":"t4","name":"AskUserQuestion","inputJson":"{\n  \"questions\": [\n    {\n      \"question\": \"Which colour?\",\n      \"header\": \"Colour\",\n      \"multiSelect\": false,\n      \"options\": [\n        {\n          \"label\": \"Red\",\n          \"description\": \"warm\"\n        },\n        {\n          \"label\": \"Blue\",\n          \"description\": \"cold\"\n        }\n      ]\n    }\n  ]\n}"}}
  $a item id 10 = {"id":"id 10","at":"<time>","question":{"requestId":"id 10","questions":[{"header":"Colour","question":"Which colour?","options":[{"label":"Red","description":"warm"},{"label":"Blue","description":"cold"}]}]}}
  $a notify {"tabId":"$a","title":"hello","body":"Claude needs you in The work"}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_TOOL","phaseStartedAt":"<time>","tool":"AskUserQuestion","runningTools":1,"toolStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WAITING_FOR_YOU"
  workspace.projects[$project].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WAITING"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NEEDS_YOU"
  workspace.projects[$project].waiting = 1
Claude/Answer until=a:idle {"tabId":"$a","requestId":"$question","answers":{"answers":{"Which colour?":"Blue"}}}
  $a item id 10.question.answered = true
  $a item id 10.question.answers = {"Which colour?":"Blue"}
  $a item t4.toolCall.done = true
  $a item t4.toolCall.result = "Blue"
  $a item m8#0 = {"id":"m8#0","at":"<time>","assistantText":"Blue it is."}
  $a item worked:id 9 = {"id":"worked:id 9","at":"<time>","workedMs":"<a while>"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].waiting is gone
Claude/Prompts {"tabId":"$a"}
  = {"prompts":["ask me","make a file","look around","hello"]}
Claude/History {"tabId":"$a","paged":true,"brief":true}
  = {"items":["id 4 as told","m1#0 as told","worked:id 4 as told","id 6 as told","m2#0 as told","t1 as told","t2 as told","m4#0 as told","worked:id 6 as told","id 7 as told","t3 as told","id 8 as told","m6#0 as told","worked:id 7 as told","id 9 as told","t4 as told","id 10 as told","m8#0 as told","worked:id 9 as told"],"state":"as told"}
Claude/Search {"query":"looking"}
  = {"hits":[{"tabId":"$a","itemId":"m4#0","snippet":"Done looking.","at":"<time>"}]}
Claude/Search {"query":" "}
Claude/ReadItem {"tabId":"$a","itemId":"none"}
  ! not_found: No such item
Claude/ListModels {"tabId":"$a"}
  = {"models":[{"value":"opus","displayName":"Opus","efforts":["low","high"]},{"value":"claude-opus-5-6","displayName":"claude-opus-5-6","efforts":["low","medium","high","xhigh","max"]}]}
Claude/SetModel {"tabId":"$a","model":"claude-next-6"}
  $a.model = "claude-next-6"
Claude/ListModels {"tabId":"$a"}
  = {"models":[{"value":"opus","displayName":"Opus","efforts":["low","high"]},{"value":"claude-opus-5-6","displayName":"claude-opus-5-6","efforts":["low","medium","high","xhigh","max"]},{"value":"claude-next-6","displayName":"claude-next-6","efforts":["low","medium","high","xhigh","max"]}]}
Claude/SetEffort {"tabId":"$a","effort":"low"}
  $a.effort = "low"
Claude/SetEffort {"tabId":"$a","effort":"huge"}
  ! invalid_argument: Unknown effort huge
Claude/SetPermissionMode {"tabId":"$a","mode":"plan"}
  $a.permissionMode = "plan"
Claude/SetPermissionMode {"tabId":"$a","mode":"wild"}
  ! invalid_argument: Unknown permission mode wild
Claude/ReconnectMcp {"tabId":"$a","name":"mail"}
Claude/ToggleMcp {"tabId":"$a","name":"board","enabled":false}

# What is queued.
Claude/Send until=a:working {"tabId":"$a","text":"take long","priority":"PRIORITY_NEXT"}
  $a item id 11 = {"id":"id 11","at":"<time>","userText":"take long"}
  $a item m9#0 = {"id":"m9#0","at":"<time>","assistantText":"This takes a while."}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
Claude/Send one=queuedId {"tabId":"$a","text":"one","priority":"PRIORITY_NEXT"}
  = {"queuedId":"$one"}
  $a.queue = [{"id":"$one","text":"one"}]
Claude/Send two=queuedId {"tabId":"$a","text":"two","priority":"PRIORITY_NEXT"}
  = {"queuedId":"$two"}
  $a.queue = ["$one","$two"]
  $a.queue[$two] = {"id":"$two","text":"two"}
Claude/EditQueued {"tabId":"$a","queuedId":"$one","text":"one more"}
  $a.queue[$one].text = "one more"
Claude/EditQueued {"tabId":"$a","queuedId":"none","text":"x"}
  ! not_found: That message is no longer queued
Claude/ReorderQueued {"tabId":"$a","queuedIds":["$two"]}
  ! invalid_argument: The order must name every queued message exactly once
Claude/ReorderQueued {"tabId":"$a","queuedIds":["$two","$one"]}
  $a.queue = ["$two","$one"]
Claude/DropQueued {"tabId":"$a","queuedId":"$two"}
  $a.queue = ["$one"]
Tabs/Close {"tabId":"$a"}
  = {"needsConfirmation":true}
Claude/Interrupt until=a:idle {"tabId":"$a"}
  $a item id 14 = {"id":"id 14","at":"<time>","interrupted":"Interrupted by the owner."}
  $a item id 11:58 = {"id":"id 11:58","at":"<time>","notice":"The turn ended with error during execution."}
  $a item worked:id 11 = {"id":"worked:id 11","at":"<time>","workedMs":"<a while>"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].working is gone
Claude/Interrupt {"tabId":"$a"}
Claude/Send until=a:idle {"tabId":"$a","text":"and on","priority":"PRIORITY_NEXT"}
  = {"queuedId":"id 15"}
  $a item $one = {"id":"$one","at":"<time>","userText":"one more"}
  $a item m0#0 = {"id":"m0#0","at":"<time>","assistantText":"Yes."}
  $a item worked:$one = {"id":"worked:$one","at":"<time>","workedMs":"<a while>"}
  $a item id 15 = {"id":"id 15","at":"<time>","userText":"and on"}
  $a item m0#1 = {"id":"m0#1","at":"<time>","assistantText":"Yes."}
  $a item worked:id 15 = {"id":"worked:id 15","at":"<time>","workedMs":"<a while>"}
  $a.queue is gone
Claude/History {"tabId":"$a"}
  = {"items":["id 4 as told","m1#0 as told","worked:id 4 as told","id 6 as told","m2#0 as told","t1 as told","t2 as told","m4#0 as told","worked:id 6 as told","id 7 as told","t3 as told","id 8 as told","m6#0 as told","worked:id 7 as told","id 9 as told","t4 as told","id 10 as told","m8#0 as told","worked:id 9 as told","id 11 as told","m9#0 as told","id 14 as told","id 11:58 as told","worked:id 11 as told","$one as told","m0#0 as told","worked:$one as told","id 15 as told","m0#1 as told","worked:id 15 as told"],"state":"as told"}

# Drafts and pictures.
Claude/SaveDraft picture=draft.images.0.key {"tabId":"$a","draft":{"text":"not yet","images":[{"mediaType":"image/png","data":"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="}]}}
  = {"draft":{"text":"not yet","images":[{"mediaType":"image/png","key":"$picture"}]}}
  $a.draft.images = [{"mediaType":"image/png","key":"$picture"}]
  $a.draft.text = "not yet"
Claude/SaveDraft {"tabId":"$a","draft":{"text":"","images":[{"mediaType":"image/tiff","data":"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg=="}]}}
  ! invalid_argument: Images must be JPEG, PNG, GIF or WebP, not image/tiff
Claude/ReadImage {"key":"$picture"}
  = {"image":{"data":"iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==","key":"$picture"}}
Claude/ReadImage {"key":"none"}
  ! not_found: That image is no longer kept
Claude/Send {"tabId":"$a","text":"","images":[{"mediaType":"image/png","key":"none"}]}
  ! not_found: That image is no longer kept
Claude/Send until=a:idle {"tabId":"$a","text":"see","images":[{"mediaType":"image/png","key":"$picture"}],"priority":"PRIORITY_NEXT"}
  $a item id 17 = {"id":"id 17","at":"<time>","userText":"see","userImageCount":1,"userImageKeys":["$picture"]}
  $a item m0#2 = {"id":"m0#2","at":"<time>","assistantText":"Yes."}
  $a item worked:id 17 = {"id":"worked:id 17","at":"<time>","workedMs":"<a while>"}

# The window.
Tabs/Open b=tabId until=b:idle {"projectId":"$project","newClaude":{},"placement":{"beside":{"tabId":"$a","edge":"EDGE_RIGHT"}},"labels":{"source":"board","ticket":"#12","role":"build"},"model":"opus","effort":"high","permissionMode":"plan","prompt":"hello"}
  = {"tabId":"$b"}
  $b item id 20 = {"id":"id 20","at":"<time>","userText":"hello"}
  $b item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $b item m1#0 goes on: "Good morning"
  $b item worked:id 20 = {"id":"worked:id 20","at":"<time>","workedMs":"<a while>"}
  $b notify {"tabId":"$b","title":"#12 · build","body":"Claude finished in The work"}
  $a.weekShare = 0.2
  $b = {"tabId":"$b","sessionId":"id 21","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"plan","context":{"usedTokens":"1234","maxTokens":"200000"},"mcpServers":[{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}],"draft":{},"slashCommands":["compact","cost"],"weekShare":0.2}
  workspace.projects[$project].focusedTab = "$b"
  workspace.projects[$project].tabs = ["$a","$b"]
  workspace.projects[$project].tabs[$b] = {"id":"$b","projectId":"$project","name":"#12 · build","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_UNSEEN","attentionSince":"<time>","sessionId":"id 21","activity":"ACTIVITY_IDLE","labels":{"role":"build","source":"board","ticket":"#12"}}
  workspace.window.focusedTab = "$b"
  workspace.window.root.branch = {"id":"id 19","axis":"AXIS_ROW","ratio":0.5,"first":{"leaf":"$a"},"second":{"leaf":"$b"}}
  workspace.window.root.leaf is gone
Tabs/Rename {"tabId":"$a","name":"Mine"}
  workspace.projects[$project].tabs[$a].name = "Mine"
Tabs/SetLabels {"tabId":"$b","labels":{"role":"","stage":"done"}}
  workspace.projects[$project].tabs[$b].labels.role is gone
  workspace.projects[$project].tabs[$b].labels.stage = "done"
  workspace.projects[$project].tabs[$b].name = "hello"
Tabs/Reorder {"projectId":"$project","tabIds":["$b","$a"]}
  workspace.projects[$project].tabs = ["$b","$a"]
Tabs/Reorder {"projectId":"$project","tabIds":["$b"]}
  ! invalid_argument: The order must name every tab of the project exactly once
Tabs/Focus {"tabId":"$a"}
  workspace.projects[$project].focusedTab = "$a"
  workspace.window.focusedTab = "$a"
Tabs/Zoom {"tabId":"$a"}
  workspace.window.zoomedTab = "$a"
Tabs/Zoom {"tabId":"$a"}
  workspace.window.zoomedTab is gone
Tabs/SplitInto {"tabId":"$b","targetTabId":"$a","edge":"EDGE_BELOW"}
  workspace.projects[$project].focusedTab = "$b"
  workspace.window.focusedTab = "$b"
  workspace.window.root.branch.axis = "AXIS_COLUMN"
  workspace.window.root.branch.id = "id 22"
Tabs/SplitInto {"tabId":"$b","targetTabId":"$a"}
  workspace.window.root.branch.axis = "AXIS_ROW"
  workspace.window.root.branch.id = "id 23"
Tabs/Hide {"tabId":"$b"}
  workspace.projects[$project].focusedTab = "$a"
  workspace.window.focusedTab = "$a"
  workspace.window.root.branch is gone
  workspace.window.root.leaf = "$a"
Tabs/Hide {"tabId":"$b"}
  ! invalid_argument: The tab is not on screen
Tabs/Unsplit {"tabId":"$b"}
Workspace/ShowProject {"projectId":"$project"}
Workspace/HideProject {"projectId":"$project"}
  workspace.window.focusedTab is gone
  workspace.window.root is gone
Workspace/Resize {"branchId":"none","ratio":0.3}
  ! not_found: No such divider
Workspace/SetSidebar {"sidebar":{"width":5000,"collapsed":true,"foldedMachines":["forge","forge"]}}
  workspace.sidebar.collapsed = true
  workspace.sidebar.foldedMachines = ["forge"]
  workspace.sidebar.width = 480
Workspace/FoldProject {"projectId":"$project","folding":"FOLDING_CLOSED"}
  workspace.projects[$project].folding = "FOLDING_CLOSED"
Workspace/ReorderProjects {"projectIds":[]}
  ! invalid_argument: The order must name every project exactly once
Workspace/ReportView {"windowFocused":true,"shownTabIds":["$a","@forge/x/y"]}
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$a].attentionSince is gone
Workspace/MarkSeen {"tabIds":["$a","$b"]}
  workspace.projects[$project].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$b].attention = "ATTENTION_NONE"
  workspace.projects[$project].tabs[$b].attentionSince is gone
Workspace/ShowNextNeedingYou

# Shells.
Tabs/Open s=tabId until=s:exited {"projectId":"$project","newShell":{"command":"printf shown; exit 3"},"placement":{"alone":{}}}
  = {"tabId":"$s"}
  $s shows "shown"
  $s shellExited {"tabId":"$s","exitCode":3}
  workspace.projects[$project].focusedTab = "$s"
  workspace.projects[$project].tabs = ["$b","$a","$s"]
  workspace.projects[$project].tabs[$s] = {"id":"$s","projectId":"$project","name":"sh","kind":"TAB_KIND_SHELL","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$s"
  workspace.window.root = {"leaf":"$s"}
Shell/Read {"tabId":"$s"}
  = {"data":"c2hvd24=","exited":true,"exitCode":3}
Shell/Read {"tabId":"$a"}
  ! failed_precondition: No shell is running in that tab
Shell/Write {"tabId":"none","data":"YQ=="}
  ! not_found: No shell is running in that tab
Shell/ResizeTerminal {"tabId":"$s","columns":100,"rows":40}
Claude/Send {"tabId":"$s","text":"x"}
  ! invalid_argument: Not a Claude tab
Tabs/Close {"tabId":"$s"}
  workspace.projects[$project].focusedTab = "$a"
  workspace.projects[$project].tabs = ["$b","$a"]
  workspace.window.focusedTab is gone
  workspace.window.root is gone

# The limits.
Claude/Send until=a:idle {"tabId":"$a","text":"near the limit","priority":"PRIORITY_NEXT"}
  $a item id 25 = {"id":"id 25","at":"<time>","userText":"near the limit"}
  $a item m10#0 = {"id":"m10#0","at":"<time>","assistantText":"Nearly."}
  $a item worked:id 25 = {"id":"worked:id 25","at":"<time>","workedMs":"<a while>"}
  $a.weekShare is gone
  $b.weekShare is gone
  status.usage.windows = [{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.9,"resetsAt":"2099-01-03T00:00:00Z","status":"LIMIT_STATUS_WARNING"}]
Status/GetStatus
  = {"status":"as told"}
Claude/ReadRunOutput {"tabId":"$a","runId":"none"}
  ! not_found: That run has no output to show
Claude/StopRun {"tabId":"$a","runId":"none"}
  ! failed_precondition: That run is not running
Claude/Send until=a:idle {"tabId":"$a","text":"past the limit","priority":"PRIORITY_NEXT"}
  $a item id 26 = {"id":"id 26","at":"<time>","userText":"past the limit"}
  $a item id 27 = {"id":"id 27","at":"<time>","interrupted":"Interrupted by the owner."}
  $a item id 26:90 = {"id":"id 26:90","at":"<time>","notice":"The turn ended with error during execution."}
  $a item worked:id 26 = {"id":"worked:id 26","at":"<time>","workedMs":"<a while>"}
  status.usage.sendsStoppedUntil = "2099-01-01T05:00:00Z"
  status.usage.windows = [{"kind":"five_hour","label":"5-hour limit","utilization":1,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_REACHED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.9,"resetsAt":"2099-01-03T00:00:00Z","status":"LIMIT_STATUS_WARNING"}]
Claude/Send {"tabId":"$a","text":"more","priority":"PRIORITY_NEXT"}
  ! failed_precondition: Limit reached, resets 2099-01-01T05:00:00.000Z
Status/GetStatus
  = {"status":"as told"}
Claude/History {"tabId":"$a"}
  = {"items":["id 4 as told","m1#0 as told","worked:id 4 as told","id 6 as told","m2#0 as told","t1 as told","t2 as told","m4#0 as told","worked:id 6 as told","id 7 as told","t3 as told","id 8 as told","m6#0 as told","worked:id 7 as told","id 9 as told","t4 as told","id 10 as told","m8#0 as told","worked:id 9 as told","id 11 as told","m9#0 as told","id 14 as told","id 11:58 as told","worked:id 11 as told","$one as told","m0#0 as told","worked:$one as told","id 15 as told","m0#1 as told","worked:id 15 as told","id 17 as told","m0#2 as told","worked:id 17 as told","id 25 as told","m10#0 as told","worked:id 25 as told","id 26 as told","id 27 as told","id 26:90 as told","worked:id 26 as told"],"state":"as told"}
Tabs/Close {"tabId":"$a","duringTurnConfirmed":true}
  workspace.projects[$project].focusedTab = "$b"
  workspace.projects[$project].tabs = ["$b"]
Tabs/Close {"tabId":"$a"}
  ! not_found: No such tab
Workspace/RemoveProject {"projectId":"$project"}
  workspace.projects is gone
Workspace/Get
  = {"workspace":"as told"}
