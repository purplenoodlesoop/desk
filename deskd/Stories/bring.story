# The app brings a deskd, or home-manager does, while the one of the host runs.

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

# A newer one takes over from what the host has installed, in the middle of a turn, which ends whole.
Claude/Send until=a:working {"tabId":"$a","text":"work through","priority":"PRIORITY_NEXT"}
  $a item id 5 = {"id":"id 5","at":"<time>","userText":"work through"}
  $a item m41#0 = {"id":"m41#0","at":"<time>","assistantText":"It takes half a minute."}
  $a.context = {"usedTokens":"1234","maxTokens":"200000"}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $a.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $a.sessionId = "id 6"
  $a.slashCommands = ["compact","cost"]
  $a.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].tabs[$a].sessionId = "id 6"
  workspace.projects[$project].working = 1
bring seconds=240
  = "", and 200 runs
lets turn=through until=a:idle
  $a item m42#0 = {"id":"m42#0","at":"<time>","assistantText":"And it is whole."}
  $a item worked:id 5 = {"id":"worked:id 5","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"Claude","body":"Claude finished in work"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].tabs[$a].name = "work through"
  workspace.projects[$project].working is gone
running
  = ["a"]
Shell/Read {"tabId":"$s"}
  = {"data":"aGVsZA=="}

# An older one is left where it is.
bring seconds=240
  = "", and 200 runs

# One that does not start gives way to the one before, and is not tried a second time.
bring seconds=5
  = "The deskd of this version did not start, so the one before it goes on. The next version is tried again.", and 200 runs
  $a.slashCommands is gone
bring seconds=5
  = "The deskd of this version did not start, so the one before it goes on. The next version is tried again.", and 200 runs
Workspace/Get
  = {"workspace":"as told"}

# Nor does one that says nothing and does not end.
bring seconds=5
  = "The deskd of this version did not start, so the one before it goes on. The next version is tried again.", and 200 runs
running
  = ["a"]
Shell/Read {"tabId":"$s"}
  = {"data":"aGVsZA=="}

# The next good one has the place again.
bring seconds=240
  = "", and 500 runs
Claude/Send until=a:idle {"tabId":"$a","text":"look around","priority":"PRIORITY_NEXT"}
  $a item id 7 = {"id":"id 7","at":"<time>","userText":"look around"}
  $a item m2#0 = {"id":"m2#0","at":"<time>","assistantText":"I look."}
  $a item t1 = {"id":"t1","at":"<time>","toolCall":{"toolUseId":"t1","name":"Read","summary":"/work/a.txt","inputJson":"{\n  \"file_path\": \"/work/a.txt\"\n}"}}
  $a item t1.toolCall.done = true
  $a item t1.toolCall.result = "1\tfirst line"
  $a item t2 = {"id":"t2","at":"<time>","toolCall":{"toolUseId":"t2","name":"TodoWrite","inputJson":"{\n  \"todos\": [\n    {\n      \"content\": \"Read\",\n      \"status\": \"completed\",\n      \"activeForm\": \"Reading\"\n    },\n    {\n      \"content\": \"Write\",\n      \"status\": \"in_progress\",\n      \"activeForm\": \"Writing\"\n    }\n  ]\n}"}}
  $a item t2.toolCall.done = true
  $a item t2.toolCall.result = "ok"
  $a item m4#0 = {"id":"m4#0","at":"<time>","assistantText":"Done looking."}
  $a item worked:id 7 = {"id":"worked:id 7","at":"<time>","workedMs":"<a while>"}
  $a.slashCommands = ["compact","cost"]
  $a.tasks = [{"content":"Read","status":"TASK_STATUS_COMPLETED","activeForm":"Reading"},{"content":"Write","status":"TASK_STATUS_IN_PROGRESS","activeForm":"Writing"}]
