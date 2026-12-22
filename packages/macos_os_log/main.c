#include <err.h>
#include <os/log.h>
#include <stdio.h>
#include <unistd.h>

static void log_fd(int fd, const char *subsystem, const char *category, os_log_type_t type)
{
  int p[2];
  if (pipe(p) != 0) {
    err(1, "pipe");
  }

  pid_t pid = fork();
  if (pid < 0) {
    err(1, "fork");
  }

  if (pid == 0) {
    /* Put this child reader process into its own process group. */
    /* When launchd cleans up the job, this child reader process is not killed. */
    setpgid(0, 0);

    /* The child reader process does not write to the write end of the pipe. */
    close(p[1]);

    /* The child reader process does not read from stdin. */
    close(STDIN_FILENO);

    /* This function will be called twice. */
    /* When this function runs the first time, */
    /* fd 1 is the original stdout. */
    /* When this function runs the second time, */
    /* fd 1 points to the write end of the pipe created in the first call. */
    /* Close it so that whatever reads fd 1 can reach EOF. */
    close(STDOUT_FILENO);

    FILE *in = fdopen(p[0], "r");
    if (in == NULL) {
      warn("fdopen");
      _exit(1);
    }

    os_log_t log = os_log_create(subsystem, category);
    char *line = NULL;
    size_t cap = 0;
    ssize_t n;

    while ((n = getline(&line, &cap, in)) > 0) {
      if (line[n - 1] == '\n') {
        n--;
      }
      os_log_with_type(log, type, "%{public}.*s", (int)n, line);
    }
    _exit(0);
  }

  /* Point fd to the write end of the pipe */
  /* What fd points to previously will be closed by dup2. */
  if (dup2(p[1], fd) < 0) {
    err(1, "dup2");
  }
  /* The parent process does not read from the read end of the pipe. */
  close(p[0]);
  /* fd is now a copy of p[1]. */
  /* Close p[1] so that fd is the only write end. */
  /* Otherwise the reader forked by the next call of log_fd would inherit p[1]. */
  close(p[1]);
}

int main(int argc, char **argv)
{
  if (argc < 3) {
    fprintf(stderr, "usage: %s SUBSYSTEM PROGRAM [ARG...]\n", getprogname());
    return 2;
  }

  const char* subsystem = argv[1];
  const char* program = argv[2];

  log_fd(STDOUT_FILENO, subsystem, "stdout", OS_LOG_TYPE_DEFAULT);
  log_fd(STDERR_FILENO, subsystem, "stderr", OS_LOG_TYPE_ERROR);

  execvp(program, &argv[2]);
  err(127, "%s", program);
}
