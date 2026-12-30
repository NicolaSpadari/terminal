/* The folder of the program that runs in a terminal: the shells of macOS don't tell it to editors. */
#include <libproc.h>
#include <stdbool.h>
#include <string.h>
#include <sys/sysctl.h>
#include <termios.h>
#include <unistd.h>

size_t term_cwd(int terminal, uint8_t *out, size_t room) {
  struct proc_vnodepathinfo info;
  pid_t pid = tcgetpgrp(terminal);
  if (pid <= 0 || proc_pidinfo(pid, PROC_PIDVNODEPATHINFO, 0, &info, sizeof info) != sizeof info) return 0;
  size_t len = strnlen(info.pvi_cdir.vip_path, sizeof info.pvi_cdir.vip_path);
  if (len > room) return 0;
  memcpy(out, info.pvi_cdir.vip_path, len);
  return len;
}

/* The number of its first program, the shell. */
int32_t term_shell(int terminal) { return tcgetsid(terminal); }

/* Its name. */
size_t term_job(int terminal, uint8_t *out, uint32_t room) {
  pid_t pid = tcgetpgrp(terminal);
  int len = pid > 0 ? proc_name(pid, out, room) : 0;
  return len > 0 ? (size_t)len : 0;
}

/* The line that started it, its words one after the other. */
size_t term_line(int terminal, uint8_t *out, size_t room) {
  pid_t pid = tcgetpgrp(terminal);
  int what[3] = {CTL_KERN, KERN_PROCARGS2, pid};
  static char all[256 * 1024];
  size_t len = sizeof all;
  if (pid <= 0 || sysctl(what, 3, all, &len, NULL, 0) != 0 || len < sizeof(int)) return 0;
  int words;
  memcpy(&words, all, sizeof words);
  char *at = all + sizeof words, *end = all + len;
  at += strnlen(at, (size_t)(end - at));
  while (at < end && !*at) at++;
  size_t n = 0;
  for (int i = 0; i < words && at < end; i++) {
    size_t w = strnlen(at, (size_t)(end - at));
    if (n + w + 1 > room) break;
    if (i > 0) out[n++] = ' ';
    memcpy(out + n, at, w);
    n += w;
    at += w + 1;
  }
  return n;
}

/* Whether another program than the shell is in front. */
bool term_busy(int terminal) { pid_t front = tcgetpgrp(terminal); return front > 0 && front != tcgetsid(terminal); }
