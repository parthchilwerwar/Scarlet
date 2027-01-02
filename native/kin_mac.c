// What a command started on a Mac, and what that started, wherever it went: a program can leave the group that it was started in, and lose its
// parent. But macOS gives each one a number that no other ever gets, and keeps in it the number of the one that started it, also when
// that has ended long ago. So whoever watches while the command runs knows them all, but for those whose parent came and went
// between two looks. These are known by the mark in their environment, which macOS shows of all programs but its own.
// One command runs at a time, and only its thread calls this.
#include <libproc.h>
#include <signal.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <sys/sysctl.h>
#include <unistd.h>

// `struct proc_uniqidentifierinfo` of xnu, which no header here has.
struct who { uint8_t uuid[16]; uint64_t id, parent; uint32_t more[2]; uint64_t rest[2]; };
enum { WHO = 17, MOST = 8000 };
struct kin { uint64_t id, parent; pid_t pid; int ours; };

// Those of them that run, as they were at the last look. One that has ended starts no others, so it can be forgotten.
static uint64_t g_kin[MOST];
static size_t g_n;

static int known(uint64_t id) {
    for (size_t i = 0; i < g_n; i++) if (g_kin[i] == id) return 1;
    return 0;
}
static int who_is(pid_t pid, struct who *w) { return proc_pidinfo(pid, WHO, 0, w, sizeof *w) == (int)sizeof *w; }
// All of this person; the caller frees it.
static struct kin *everyone(size_t *n) {
    *n = 0;
    int room = proc_listpids(PROC_UID_ONLY, geteuid(), NULL, 0);
    if (room <= 0) return NULL;
    room += 200 * (int)sizeof(pid_t);
    pid_t *all = malloc((size_t)room);
    struct kin *out = malloc((size_t)room / sizeof(pid_t) * sizeof *out);
    int got = all && out ? proc_listpids(PROC_UID_ONLY, geteuid(), all, room) : 0;
    for (int i = 0; i < got / (int)sizeof(pid_t); i++) {
        struct who w;
        if (all[i] > 0 && all[i] != getpid() && who_is(all[i], &w)) out[(*n)++] = (struct kin){ w.id, w.parent, all[i], 0 };
    }
    free(all);
    return out;
}
// Who of them is ours: also whoever was started by one of ours.
static void sort_out(struct kin *all, size_t n) {
    for (size_t i = 0; i < n; i++) all[i].ours = known(all[i].id) || known(all[i].parent);
    for (int more = 1; more;) {
        more = 0;
        for (size_t i = 0; i < n; i++) if (!all[i].ours)
            for (size_t j = 0; j < n; j++) if (all[j].ours && all[j].id == all[i].parent) { all[i].ours = more = 1; break; }
    }
}
static void keep(const struct kin *all, size_t n) {
    g_n = 0;
    for (size_t i = 0; i < n && g_n < MOST; i++) if (all[i].ours) g_kin[g_n++] = all[i].id;
}

// The command has just begun as `pid`.
void scarlet_kin_begin(uint32_t pid) {
    struct who w;
    g_n = 0;
    if (who_is((pid_t)pid, &w)) g_kin[g_n++] = w.id;
}
// Who came since the last time.
void scarlet_kin_look(void) {
    size_t n;
    struct kin *all = everyone(&n);
    if (all == NULL) return;
    sort_out(all, n);
    keep(all, n);
    free(all);
}

static char *g_room;
static size_t g_size;
// Whether its environment has the mark.
static int marked(pid_t pid, const uint8_t *mark, size_t n) {
    if (g_room == NULL) {
        int most = 0;
        size_t k = sizeof most;
        if (sysctl((int[]){ CTL_KERN, KERN_ARGMAX }, 2, &most, &k, NULL, 0) != 0 || most <= 0) return 0;
        g_size = (size_t)most;
        g_room = malloc(g_size);
        if (g_room == NULL) return 0;
    }
    size_t k = g_size;
    if (sysctl((int[]){ CTL_KERN, KERN_PROCARGS2, pid }, 3, g_room, &k, NULL, 0) != 0) return 0;
    return memmem(g_room, k, mark, n) != NULL;
}

// Ends all of them, as often as there are any, for some start others while they are looked for. How many were still there the last time.
uint32_t scarlet_kin_end(const uint8_t *mark, size_t mark_n) {
    uint32_t left = 0;
    for (int round = 0, clean = 0; round < 60 && clean < 2; round++) {
        size_t n;
        struct kin *all = everyone(&n);
        if (all == NULL) break;
        for (size_t i = 0; i < n; i++) all[i].ours = 0;
        sort_out(all, n);
        for (size_t i = 0; i < n; i++) if (!all[i].ours) all[i].ours = marked(all[i].pid, mark, mark_n);
        keep(all, n);
        left = 0;
        for (size_t i = 0; i < n; i++) {
            struct who w;
            // The number of a process may be given to another one as soon as it is free.
            if (!all[i].ours || !who_is(all[i].pid, &w) || w.id != all[i].id) continue;
            kill(all[i].pid, SIGKILL);
            left++;
        }
        free(all);
        clean = left == 0 ? clean + 1 : 0;
        if (clean < 2) usleep(10000);
    }
    g_n = 0;
    free(g_room);
    g_room = NULL;
    return left;
}
