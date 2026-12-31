# Forks of a conversation, and going back in one.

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
Tabs/Open other=tabId {"projectId":"$project","newClaude":{},"placement":{"alone":{}}}
  = {"tabId":"$other"}
  $other = {"tabId":"$other","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$other"
  workspace.projects[$project].tabs = ["$a","$other"]
  workspace.projects[$project].tabs[$other] = {"id":"$other","projectId":"$project","name":"Claude","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE"}
  workspace.window.focusedTab = "$other"
  workspace.window.root.leaf = "$other"
Claude/Send until=a:idle {"tabId":"$a","text":"one","priority":"PRIORITY_NEXT"}
  $a item id 5 = {"id":"id 5","at":"<time>","userText":"one"}
  $a item m0#0 = {"id":"m0#0","at":"<time>","assistantText":"Yes."}
  $a item worked:id 5 = {"id":"worked:id 5","at":"<time>","workedMs":"<a while>"}
  $a notify {"tabId":"$a","title":"Claude","body":"Claude finished in work"}
  $a.context = {"usedTokens":"1234","maxTokens":"200000"}
  $a.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $a.sessionId = "id 6"
  $a.slashCommands = ["compact","cost"]
  $a.weekShare = 0.4
  workspace.projects[$project].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$a].attentionSince = "<time>"
  workspace.projects[$project].tabs[$a].name = "one"
  workspace.projects[$project].tabs[$a].sessionId = "id 6"
Claude/Send until=a:idle {"tabId":"$a","text":"two","priority":"PRIORITY_NEXT"}
  $a item id 7 = {"id":"id 7","at":"<time>","userText":"two"}
  $a item m0#1 = {"id":"m0#1","at":"<time>","assistantText":"Yes."}
  $a item worked:id 7 = {"id":"worked:id 7","at":"<time>","workedMs":"<a while>"}

# From before a message, which is in the input box of the fork.
fork b=tabId {"tabId":"$a","text":"two"}
  = {"tabId":"$b"}
  $b historyReset {"tabId":"$b"}
  $b = {"tabId":"$b","sessionId":"id 6","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{"text":"two"}}
  workspace.projects[$project].focusedTab = "$b"
  workspace.projects[$project].tabs = ["$a","$b","$other"]
  workspace.projects[$project].tabs[$b] = {"id":"$b","projectId":"$project","name":"one","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","sessionId":"id 6","activity":"ACTIVITY_IDLE","kept":true,"forkedFrom":"$a"}
  workspace.window.focusedTab = "$b"
  workspace.window.root.leaf = "$b"
Claude/History {"tabId":"$b"}
  = {"items":["id 5 as told","m0#0 as told","worked:id 5 as told",{"id":"id 9","at":"<time>","forkOrigin":{"tabId":"$a","tabName":"one"}}],"state":"as told"}
Claude/Send until=b:idle {"tabId":"$b","text":"what do you know","priority":"PRIORITY_NEXT"}
  $b item id 10 = {"id":"id 10","at":"<time>","userText":"what do you know"}
  $b item m43#0 = {"id":"m43#0","at":"<time>","assistantText":"I heard: one, what do you know"}
  $b item worked:id 10 = {"id":"worked:id 10","at":"<time>","workedMs":"<a while>"}
  $b notify {"tabId":"$b","title":"one","body":"Claude finished in work"}
  $b.context = {"usedTokens":"1234","maxTokens":"200000"}
  $b.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $b.sessionId = "id 11"
  $b.slashCommands = ["compact","cost"]
  workspace.projects[$project].tabs[$b].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$b].attentionSince = "<time>"
  workspace.projects[$project].tabs[$b].sessionId = "id 11"
fork {"tabId":"$a","text":"never said"}
  ! not_found: That message is not in the conversation any more
Tabs/Fork {"tabId":"none"}
  ! not_found: Not a Claude tab

# From the last turn that is over, while another one runs.
Claude/Send until=a:working {"tabId":"$a","text":"take a moment","priority":"PRIORITY_NEXT"}
  $a item id 12 = {"id":"id 12","at":"<time>","userText":"take a moment"}
  $a item m30#0 = {"id":"m30#0","at":"<time>","assistantText":"Wait."}
  $a.liveness = {"turnStartedAt":"<time>","phase":"PHASE_STARTING","phaseStartedAt":"<time>"}
  $a.turn = "TURN_STATE_WORKING"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_WORKING"
  workspace.projects[$project].working = 1
fork c=tabId {"tabId":"$a"}
  = {"tabId":"$c"}
  $c historyReset {"tabId":"$c"}
  $c = {"tabId":"$c","sessionId":"id 6","turn":"TURN_STATE_IDLE","model":"claude-opus-5-6","effort":"high","permissionMode":"auto","draft":{}}
  workspace.projects[$project].focusedTab = "$c"
  workspace.projects[$project].tabs = ["$a","$c","$b","$other"]
  workspace.projects[$project].tabs[$c] = {"id":"$c","projectId":"$project","name":"one","kind":"TAB_KIND_CLAUDE","attention":"ATTENTION_NONE","sessionId":"id 6","activity":"ACTIVITY_IDLE","kept":true,"forkedFrom":"$a"}
  workspace.window.focusedTab = "$c"
  workspace.window.root.leaf = "$c"
Claude/Send until=c:idle {"tabId":"$c","text":"what do you know","priority":"PRIORITY_NEXT"}
  $c item id 14 = {"id":"id 14","at":"<time>","userText":"what do you know"}
  $c item m43#0 = {"id":"m43#0","at":"<time>","assistantText":"I heard: one, two, what do you know"}
  $c item worked:id 14 = {"id":"worked:id 14","at":"<time>","workedMs":"<a while>"}
  $c notify {"tabId":"$c","title":"one","body":"Claude finished in work"}
  $c.context = {"usedTokens":"1234","maxTokens":"200000"}
  $c.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $c.sessionId = "id 15"
  $c.slashCommands = ["compact","cost"]
  workspace.projects[$project].tabs[$c].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$c].attentionSince = "<time>"
  workspace.projects[$project].tabs[$c].sessionId = "id 15"
lets turn=moment
  $a item m31#0 = {"id":"m31#0","at":"<time>","assistantText":"There it is."}
  $a item worked:id 12 = {"id":"worked:id 12","at":"<time>","workedMs":"<a while>"}
  $a.liveness is gone
  $a.turn = "TURN_STATE_IDLE"
  workspace.projects[$project].tabs[$a].activity = "ACTIVITY_IDLE"
  workspace.projects[$project].working is gone
Claude/Send until=a:idle {"tabId":"$a","text":"what do you know","priority":"PRIORITY_NEXT"}
  $a item id 16 = {"id":"id 16","at":"<time>","userText":"what do you know"}
  $a item m43#0 = {"id":"m43#0","at":"<time>","assistantText":"I heard: one, two, take a moment, what do you know"}
  $a item worked:id 16 = {"id":"worked:id 16","at":"<time>","workedMs":"<a while>"}

# Another agent goes on in a fork, forks its own session, and is told of what it had no part in.
Claude/SetAgent {"tabId":"$c","agentId":"mate"}
  $c historyReset {"tabId":"$c"}
  $c.context is gone
  $c.effort is gone
  $c.mcpServers is gone
  $c.model is gone
  $c.sessionId is gone
  $c.slashCommands is gone
  workspace.projects[$project].tabs[$c].agentId = "mate"
  workspace.projects[$project].tabs[$c].agentName = "Agent mate"
  workspace.projects[$project].tabs[$c].kind = "TAB_KIND_AGENT"
  workspace.projects[$project].tabs[$c].sessionId is gone
Claude/Send until=c:idle {"tabId":"$c","text":"three","priority":"PRIORITY_NEXT"}
  $c item id 17 = {"id":"id 17","at":"<time>","agentChange":{"agentId":"mate","agentName":"Agent mate","formerName":"Claude"}}
  $c item id 18 = {"id":"id 18","at":"<time>","userText":"three"}
  $c item id 20 line 1 = {"id":"id 20 line 1","at":"<time>","assistantText":"All right."}
  $c.model = "abliteration/abliterated-model"
  $c.provider = "abliteration"
  $c.sessionId = "id 19"
  workspace.projects[$project].tabs[$c].sessionId = "id 19"
Claude/Send until=c:idle {"tabId":"$c","text":"four","priority":"PRIORITY_NEXT"}
  $c item id 21 = {"id":"id 21","at":"<time>","userText":"four"}
  $c item id 20 line 2 = {"id":"id 20 line 2","at":"<time>","assistantText":"All right."}
fork d=tabId {"tabId":"$c","text":"four"}
  = {"tabId":"$d"}
  $d historyReset {"tabId":"$d"}
  $d = {"tabId":"$d","sessionId":"id 19","turn":"TURN_STATE_IDLE","permissionMode":"auto","draft":{"text":"four"}}
  workspace.projects[$project].focusedTab = "$d"
  workspace.projects[$project].tabs = ["$a","$c","$d","$b","$other"]
  workspace.projects[$project].tabs[$d] = {"id":"$d","projectId":"$project","name":"one","kind":"TAB_KIND_AGENT","attention":"ATTENTION_NONE","sessionId":"id 19","activity":"ACTIVITY_IDLE","agentId":"mate","agentName":"Agent mate","kept":true,"forkedFrom":"$c"}
  workspace.window.focusedTab = "$d"
  workspace.window.root.branch = {"id":"id 23","axis":"AXIS_ROW","ratio":0.5,"first":{"leaf":"$c"},"second":{"leaf":"$d"}}
  workspace.window.root.leaf is gone
Claude/Send until=d:idle {"tabId":"$d","text":"what do you know","priority":"PRIORITY_NEXT"}
  $d item id 24 = {"id":"id 24","at":"<time>","userText":"what do you know"}
  $d item id 26 line 1 = {"id":"id 26 line 1","at":"<time>","assistantText":"I heard: one, two, what do you know, three, what do you know"}
  $d notify {"tabId":"$d","title":"one","body":"Agent mate finished in work"}
  $d.model = "abliteration/abliterated-model"
  $d.provider = "abliteration"
  $d.sessionId = "id 25"
  workspace.projects[$project].tabs[$d].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$d].attentionSince = "<time>"
  workspace.projects[$project].tabs[$d].sessionId = "id 25"
fork e=tabId {"tabId":"$c","text":"two"}
  = {"tabId":"$e"}
  $e historyReset {"tabId":"$e"}
  $e = {"tabId":"$e","turn":"TURN_STATE_IDLE","permissionMode":"auto","draft":{"text":"two"}}
  workspace.projects[$project].focusedTab = "$e"
  workspace.projects[$project].tabs = ["$a","$c","$e","$d","$b","$other"]
  workspace.projects[$project].tabs[$e] = {"id":"$e","projectId":"$project","name":"one","kind":"TAB_KIND_AGENT","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE","agentId":"mate","agentName":"Agent mate","kept":true,"forkedFrom":"$c"}
  workspace.window.focusedTab = "$e"
  workspace.window.root.branch.first.branch = {"id":"id 28","axis":"AXIS_ROW","ratio":0.5,"first":{"leaf":"$c"},"second":{"leaf":"$e"}}
  workspace.window.root.branch.first.leaf is gone
Claude/Send until=e:idle {"tabId":"$e","text":"what do you know","priority":"PRIORITY_NEXT"}
  $e item id 29 = {"id":"id 29","at":"<time>","userText":"what do you know"}
  $e item id 31 line 1 = {"id":"id 31 line 1","at":"<time>","assistantText":"I heard: one, what do you know"}
  $e notify {"tabId":"$e","title":"one","body":"Agent mate finished in work"}
  $e.model = "abliteration/abliterated-model"
  $e.provider = "abliteration"
  $e.sessionId = "id 30"
  workspace.projects[$project].tabs[$e].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$e].attentionSince = "<time>"
  workspace.projects[$project].tabs[$e].sessionId = "id 30"

# Going back is the same in one tab.
back {"tabId":"$c","text":"four"}
  $c historyReset {"tabId":"$c"}
  $c.canBringBack = true
  $c.model is gone
  $c.provider is gone
Claude/Send until=c:idle {"tabId":"$c","text":"what do you know","priority":"PRIORITY_NEXT"}
  $c item id 32 = {"id":"id 32","at":"<time>","userText":"what do you know"}
  $c item id 34 line 1 = {"id":"id 34 line 1","at":"<time>","assistantText":"I heard: one, two, what do you know, three, what do you know"}
  $c.canBringBack is gone
  $c.model = "abliteration/abliterated-model"
  $c.provider = "abliteration"
  $c.sessionId = "id 33"
  workspace.projects[$project].tabs[$c].sessionId = "id 33"
back {"tabId":"$c","text":"one"}
  $c historyReset {"tabId":"$c"}
  $c.canBringBack = true
  $c.model is gone
  $c.provider is gone
  $c.sessionId is gone
  workspace.projects[$project].tabs[$c].sessionId is gone
Claude/Send until=c:idle {"tabId":"$c","text":"what do you know","priority":"PRIORITY_NEXT"}
  $c item id 35 = {"id":"id 35","at":"<time>","userText":"what do you know"}
  $c item id 37 line 1 = {"id":"id 37 line 1","at":"<time>","assistantText":"I heard: what do you know"}
  $c.canBringBack is gone
  $c.model = "abliteration/abliterated-model"
  $c.provider = "abliteration"
  $c.sessionId = "id 36"
  workspace.projects[$project].tabs[$c].sessionId = "id 36"

# What a tab went back behind is there until something new has been said.
back {"tabId":"$c","text":"what do you know"}
  $c historyReset {"tabId":"$c"}
  $c.canBringBack = true
  $c.model is gone
  $c.provider is gone
  $c.sessionId is gone
  workspace.projects[$project].tabs[$c].sessionId is gone
Claude/Rewind {"tabId":"$c"}
  $c historyReset {"tabId":"$c"}
  $c.canBringBack is gone
Claude/Send until=c:idle {"tabId":"$c","text":"what do you know","priority":"PRIORITY_NEXT"}
  $c item id 38 = {"id":"id 38","at":"<time>","userText":"what do you know"}
  $c item id 40 line 1 = {"id":"id 40 line 1","at":"<time>","assistantText":"I heard: what do you know, what do you know"}
  $c.model = "abliteration/abliterated-model"
  $c.provider = "abliteration"
  $c.sessionId = "id 39"
  workspace.projects[$project].tabs[$c].sessionId = "id 39"
Claude/Rewind {"tabId":"$c"}
  ! not_found: Nothing was gone back behind

# An agent that comes back is told what it missed, and so is a fork from before the message that told it.
Claude/SetAgent {"tabId":"$c","agentId":"claude"}
  $c historyReset {"tabId":"$c"}
  $c.effort = "high"
  $c.model = "claude-opus-5-6"
  $c.provider is gone
  $c.sessionId is gone
  workspace.projects[$project].tabs[$c].agentId is gone
  workspace.projects[$project].tabs[$c].agentName is gone
  workspace.projects[$project].tabs[$c].kind = "TAB_KIND_CLAUDE"
  workspace.projects[$project].tabs[$c].sessionId is gone
Claude/Send until=c:idle {"tabId":"$c","text":"hello","priority":"PRIORITY_NEXT"}
  $c item id 41 = {"id":"id 41","at":"<time>","agentChange":{"agentId":"claude","agentName":"Claude","formerName":"Agent mate"}}
  $c item id 42 = {"id":"id 42","at":"<time>","userText":"hello"}
  $c item m1#0 = {"id":"m1#0","at":"<time>","assistantText":""}
  $c item m1#0 goes on: "Good morning"
  $c item worked:id 42 = {"id":"worked:id 42","at":"<time>","workedMs":"<a while>"}
  $c.context = {"usedTokens":"1234","maxTokens":"200000"}
  $c.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $c.sessionId = "id 43"
  $c.slashCommands = ["compact","cost"]
  workspace.projects[$project].tabs[$c].sessionId = "id 43"
Claude/SetAgent {"tabId":"$c","agentId":"mate"}
  $c historyReset {"tabId":"$c"}
  $c.context is gone
  $c.effort is gone
  $c.mcpServers is gone
  $c.model is gone
  $c.sessionId = "id 39"
  $c.slashCommands is gone
  workspace.projects[$project].tabs[$c].agentId = "mate"
  workspace.projects[$project].tabs[$c].agentName = "Agent mate"
  workspace.projects[$project].tabs[$c].kind = "TAB_KIND_AGENT"
  workspace.projects[$project].tabs[$c].sessionId = "id 39"
Claude/Send until=c:idle {"tabId":"$c","text":"back again","priority":"PRIORITY_NEXT"}
  $c item id 44 = {"id":"id 44","at":"<time>","agentChange":{"agentId":"mate","agentName":"Agent mate","formerName":"Claude"}}
  $c item id 45 = {"id":"id 45","at":"<time>","userText":"back again"}
  $c item id 46 line 1 = {"id":"id 46 line 1","at":"<time>","assistantText":"All right."}
  $c.model = "abliteration/abliterated-model"
  $c.provider = "abliteration"
fork f=tabId {"tabId":"$c","text":"back again"}
  = {"tabId":"$f"}
  $f historyReset {"tabId":"$f"}
  $f = {"tabId":"$f","turn":"TURN_STATE_IDLE","permissionMode":"auto","draft":{"text":"back again"}}
  workspace.projects[$project].focusedTab = "$f"
  workspace.projects[$project].tabs = ["$a","$c","$f","$e","$d","$b","$other"]
  workspace.projects[$project].tabs[$f] = {"id":"$f","projectId":"$project","name":"one","kind":"TAB_KIND_AGENT","attention":"ATTENTION_NONE","activity":"ACTIVITY_IDLE","agentId":"mate","agentName":"Agent mate","kept":true,"forkedFrom":"$c"}
  workspace.window.focusedTab = "$f"
  workspace.window.root.branch.first.branch.first.branch = {"id":"id 48","axis":"AXIS_ROW","ratio":0.5,"first":{"leaf":"$c"},"second":{"leaf":"$f"}}
  workspace.window.root.branch.first.branch.first.leaf is gone
Claude/Send until=f:idle {"tabId":"$f","text":"what do you know","priority":"PRIORITY_NEXT"}
  $f item id 49 = {"id":"id 49","at":"<time>","userText":"what do you know"}
  $f item id 51 line 1 = {"id":"id 51 line 1","at":"<time>","assistantText":"I heard: what do you know, what do you know, hello, what do you know"}
  $f notify {"tabId":"$f","title":"one","body":"Agent mate finished in work"}
  $f.model = "abliteration/abliterated-model"
  $f.provider = "abliteration"
  $f.sessionId = "id 50"
  workspace.projects[$project].tabs[$f].attention = "ATTENTION_UNSEEN"
  workspace.projects[$project].tabs[$f].attentionSince = "<time>"
  workspace.projects[$project].tabs[$f].sessionId = "id 50"
Tabs/Close {"tabId":"$f"}
  workspace.projects[$project].focusedTab = "$c"
  workspace.projects[$project].tabs = ["$a","$c","$e","$d","$b","$other"]
  workspace.window.focusedTab = "$c"
  workspace.window.root.branch.first.branch.first.branch is gone
  workspace.window.root.branch.first.branch.first.leaf = "$c"

# What Claude has had since it came back stood only in its own file, and is laid aside and brought back as well.
Claude/SetAgent {"tabId":"$c","agentId":"claude"}
  $c historyReset {"tabId":"$c"}
  $c.effort = "high"
  $c.model = "claude-opus-5-6"
  $c.provider is gone
  $c.sessionId = "id 43"
  workspace.projects[$project].tabs[$c].agentId is gone
  workspace.projects[$project].tabs[$c].agentName is gone
  workspace.projects[$project].tabs[$c].kind = "TAB_KIND_CLAUDE"
  workspace.projects[$project].tabs[$c].sessionId = "id 43"
Claude/Send until=c:idle {"tabId":"$c","text":"what do you know","priority":"PRIORITY_NEXT"}
  $c item id 52 = {"id":"id 52","at":"<time>","agentChange":{"agentId":"claude","agentName":"Claude","formerName":"Agent mate"}}
  $c item id 53 = {"id":"id 53","at":"<time>","userText":"what do you know"}
  $c item m43#0.assistantText = "I heard: what do you know, what do you know, hello, back again, what do you know"
  $c item worked:id 53 = {"id":"worked:id 53","at":"<time>","workedMs":"<a while>"}
  $c.context = {"usedTokens":"1234","maxTokens":"200000"}
  $c.mcpServers = [{"name":"board","status":"MCP_STATUS_CONNECTED"},{"name":"mail","status":"MCP_STATUS_NEEDS_SIGN_IN"}]
  $c.slashCommands = ["compact","cost"]
back {"tabId":"$c","text":"back again"}
  $c historyReset {"tabId":"$c"}
  $c.canBringBack = true
  $c.context is gone
  $c.mcpServers is gone
  $c.sessionId is gone
  $c.slashCommands is gone
  workspace.projects[$project].tabs[$c].sessionId is gone
Claude/Rewind {"tabId":"$c"}
  $c historyReset {"tabId":"$c"}
  $c.canBringBack is gone
Claude/History {"tabId":"$c"}
  = {"items":["id 35 as told","id 37 line 1 as told","id 38 as told","id 40 line 1 as told","id 41 as told","id 42 as told","m1#0 as told","worked:id 42 as told","id 44 as told","id 45 as told","id 46 line 1 as told","id 52 as told","id 53 as told","m43#0 as told","worked:id 53 as told"],"state":"as told"}

# A fork is known by its origin when that is gone, also to the next deskd.
Tabs/Close {"tabId":"$a"}
  workspace.projects[$project].tabs = ["$c","$e","$d","$b","$other"]
stop
start
  $b item id 5 = {"id":"id 5","at":"<time>","userText":"one"}
  $b item m0#0 = {"id":"m0#0","at":"<time>","assistantText":"Yes."}
  $b item worked:id 5 = {"id":"worked:id 5","at":"<time>","workedMs":"<a while>"}
  $b item id 9 = {"id":"id 9","at":"<time>","forkOrigin":{"tabId":"$a","tabName":"one"}}
  $d item id 5 = {"id":"id 5","at":"<time>","userText":"one"}
  $d item m0#0 = {"id":"m0#0","at":"<time>","assistantText":"Yes."}
  $d item worked:id 5 = {"id":"worked:id 5","at":"<time>","workedMs":"<a while>"}
  $d item id 7 = {"id":"id 7","at":"<time>","userText":"two"}
  $d item m0#1 = {"id":"m0#1","at":"<time>","assistantText":"Yes."}
  $d item worked:id 7 = {"id":"worked:id 7","at":"<time>","workedMs":"<a while>"}
  $d item id 55 = {"id":"id 55","at":"<time>","forkOrigin":{"tabId":"$a","tabName":"one"}}
  $d item id 14 = {"id":"id 14","at":"<time>","userText":"what do you know"}
  $d item m43#0 = {"id":"m43#0","at":"<time>","assistantText":"I heard: one, two, what do you know"}
  $d item worked:id 14 = {"id":"worked:id 14","at":"<time>","workedMs":"<a while>"}
  $d item id 17 = {"id":"id 17","at":"<time>","agentChange":{"agentId":"mate","agentName":"Agent mate","formerName":"Claude"}}
  $d item id 18 = {"id":"id 18","at":"<time>","userText":"three"}
  $d item id 20 line 1 = {"id":"id 20 line 1","at":"<time>","assistantText":"All right."}
  $d item id 56 = {"id":"id 56","at":"<time>","forkOrigin":{"tabId":"$c","tabName":"one"}}
  $e item id 5 = {"id":"id 5","at":"<time>","userText":"one"}
  $e item m0#0 = {"id":"m0#0","at":"<time>","assistantText":"Yes."}
  $e item worked:id 5 = {"id":"worked:id 5","at":"<time>","workedMs":"<a while>"}
  $e item id 54 = {"id":"id 54","at":"<time>","forkOrigin":{"tabId":"$c","tabName":"one"}}
  $b.slashCommands is gone
Claude/History {"tabId":"$b"}
  = {"items":["id 5 as told","m0#0 as told","worked:id 5 as told","id 9 as told","id 10 as told","m43#0 as told","worked:id 10 as told"],"state":"as told"}
Workspace/Get
  = {"workspace":"as told"}
stop
