# Each new Claude Code is checked once, by a session of deskd's own. The next one here does not tell
# of timers any more, which the owner reads until it is dismissed.

set DESK_CHECK_AFTER=0
silence milliseconds=3000
start
stop
start
Status/TryClaudeNews {}
Status/GetStatus trial=status.claudeCheck.news.0.id {}
Status/DismissClaudeNews {"id":"$trial"}
stop
set DESK_CHECK_AFTER=0 STAND_VERSION=2.2.0
start
Status/GetStatus news=status.claudeCheck.news.0.id {}
stop
start
Status/DismissClaudeNews {"id":"$news"}
stop
start
Status/GetStatus {}
