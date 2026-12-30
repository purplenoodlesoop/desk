# Each new Claude Code is checked once, by a session of deskd's own. The next one here does not tell
# of timers any more, which the owner reads until it is dismissed.

set DESK_CHECK_AFTER=0
silence milliseconds=3000
start
  status = {"usage":{"windows":[{"kind":"five_hour","label":"5-hour limit","utilization":0.2,"resetsAt":"2099-01-01T05:00:00Z","status":"LIMIT_STATUS_ALLOWED"},{"kind":"seven_day","label":"Weekly limit","utilization":0.4,"resetsAt":"2099-01-05T00:00:00Z","status":"LIMIT_STATUS_ALLOWED"}],"known":true,"plan":"max"},"signIn":{"admitted":true,"expiresAt":"2099-01-10T08:26:25Z"},"claudeCheck":{"version":"2.1.0","checkedAt":"<time>","isAsExpected":true}}
  workspace = {"window":{},"sidebar":{},"agents":[{"id":"codex","name":"Codex","signIn":"codex login"},{"id":"opencode","name":"OpenCode","signIn":"opencode auth login"},{"id":"omp","name":"oh-my-pi","signIn":"omp login"},{"id":"kiro","name":"Agent kiro","available":true,"signIn":"agent login"},{"id":"turn","name":"Agent turn","available":true,"signIn":"agent login"},{"id":"permission","name":"Agent permission","available":true,"signIn":"agent login"},{"id":"live","name":"Agent live","available":true,"signIn":"agent login"},{"id":"mate","name":"Agent mate","available":true,"signIn":"agent login"},{"id":"cancel","name":"Agent cancel","available":true,"signIn":"agent login"},{"id":"auth","name":"Agent auth","available":true,"signIn":"agent login"},{"id":"folder","name":"Agent folder","available":true,"signIn":"agent login"},{"id":"env","name":"Agent env","available":true,"signIn":"agent login"},{"id":"command","name":"Agent command","available":true,"signIn":"agent login"}]}
stop
start
Status/TryClaudeNews {}
  status.claudeCheck.news = [{"id":"id 2","kind":"CLAUDE_NEWS_KIND_TRIAL","version":"2.1.0","since":"<time>","findings":["it doesn't say when a turn has ended"]}]
Status/GetStatus trial=status.claudeCheck.news.0.id {}
  = {"status":"as told"}
Status/DismissClaudeNews {"id":"$trial"}
  status.claudeCheck.news is gone
stop
set DESK_CHECK_AFTER=0 STAND_VERSION=2.2.0
start
  status.claudeCheck.isAsExpected is gone
  status.claudeCheck.news = [{"id":"id 3","kind":"CLAUDE_NEWS_KIND_DIFFERENT","version":"2.2.0","since":"<time>","findings":["at the end of a turn it doesn't say which timers are set"]}]
  status.claudeCheck.version = "2.2.0"
Status/GetStatus news=status.claudeCheck.news.0.id {}
  = {"status":"as told"}
stop
start
Status/DismissClaudeNews {"id":"$news"}
  status.claudeCheck.news is gone
stop
start
Status/GetStatus {}
  = {"status":"as told"}
