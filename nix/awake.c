/* Lists the processes that one may look at: `pid parent R`, or `S` when no thread of it runs or wants to.
   Within a build on a Mac `ps` cannot tell that, since it needs a right that only the system's own has. */
#include <libproc.h>
#include <stdio.h>

int main(void) {
  static pid_t pids[1 << 16];
  int count = proc_listallpids(pids, sizeof pids);
  for (int at = 0; at < count; at++) {
    struct proc_taskallinfo info;
    if (proc_pidinfo(pids[at], PROC_PIDTASKALLINFO, 0, &info, sizeof info) == sizeof info) {
      printf("%d %u %c\n", pids[at], info.pbsd.pbi_ppid, info.ptinfo.pti_numrunning > 0 ? 'R' : 'S');
    }
  }
  return 0;
}
