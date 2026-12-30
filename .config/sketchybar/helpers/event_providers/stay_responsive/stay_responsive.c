// stay_responsive: keep clicks on the bar, desktops and shortcuts quick while a
// game runs.
//
// macOS's Game Mode (a full-screen game; Shadow PC and GeForce NOW count too)
// moves all other programs to background priority until some seconds after the
// game was left. On a busy Mac a click on a desktop then waits for seconds.
// Exempting a program lasts only until Game Mode starts the next time, so do it
// every second for the few small ones that must answer at once: the programs
// below, the bar's Lua process (the parent of this one) and this one.
//
// usage: stay_responsive [seconds=1]
#include <stdlib.h>
#include <string.h>
#include <sys/resource.h>
#include <sys/sysctl.h>
#include <unistd.h>

static const char* names[] = { "sketchybar", "yabai", "skhd", "borders" };

static void lift(pid_t pid) {
  setpriority(PRIO_DARWIN_PROCESS, pid, 0);  // what `taskpolicy -B -p` does
}

static void lift_all(void) {
  int mib[] = { CTL_KERN, KERN_PROC, KERN_PROC_UID, (int)getuid() };
  size_t size = 0;
  if (sysctl(mib, 4, NULL, &size, NULL, 0) != 0) return;
  size += size / 8;  // new processes since
  struct kinfo_proc* list = malloc(size);
  if (!list) return;
  if (sysctl(mib, 4, list, &size, NULL, 0) == 0) {
    for (size_t i = 0; i < size / sizeof(*list); i++) {
      if (list[i].kp_eproc.e_ppid != 1) continue;  // not `yabai -m ...`
      for (size_t n = 0; n < sizeof(names) / sizeof(*names); n++)
        if (strcmp(list[i].kp_proc.p_comm, names[n]) == 0)
          lift(list[i].kp_proc.p_pid);
    }
  }
  free(list);
}

int main(int argc, char** argv) {
  unsigned int seconds = argc > 1 ? (unsigned int)atoi(argv[1]) : 1;
  if (seconds < 1) seconds = 1;
  pid_t bar = getppid();
  while (getppid() == bar) {  // end with the bar
    lift(getpid());
    lift(bar);
    lift_all();
    sleep(seconds);
  }
  return 0;
}
