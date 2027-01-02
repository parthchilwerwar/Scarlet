/* A libpulse-simple.so.0 for the tests, whose microphone has the trouble that PRETEND asks for. test.py builds and uses it. */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static const char *pretend(void) {
  const char *p = getenv("PRETEND");
  return p ? p : "";
}

void *pa_simple_new(const char *server, const char *name, int dir, const char *dev, const char *stream, const void *spec, const void *map, const void *attr, int *error) {
  if (!strcmp(pretend(), "denied")) { *error = 1; return NULL; }
  if (!strcmp(pretend(), "none")) { *error = 5; return NULL; }
  if (!strcmp(pretend(), "busy")) { *error = 26; return NULL; }
  if (!strcmp(pretend(), "never-opens")) for (;;) sleep(1);
  return malloc(1);
}

int pa_simple_read(void *s, void *data, size_t bytes, int *error) {
  static int pieces;
  pieces++;
  if (!strcmp(pretend(), "gives-nothing") || (!strcmp(pretend(), "falls-silent") && pieces > 20)) for (;;) sleep(1);
  if (!strcmp(pretend(), "goes-away") && pieces > 20) { *error = 12; return -1; }
  usleep(bytes / 2 * 1000000 / 16000);
  for (size_t i = 0; i < bytes / 2; i++) ((int16_t *)data)[i] = (int16_t)(rand() % 200 - 100);
  return 0;
}

void pa_simple_free(void *s) { free(s); }
