// The memory that Windows counts for this program, and how it is to paint letters. Nothing is kept here.
#include <windows.h>
#include <psapi.h>
#include <stdint.h>
#include <string.h>

// What Task Manager calls Memory. Windows before 2023 doesn't say that number: then it is all that is in use, shared or not. 0 when nobody knows.
uint64_t scarlet_memory(void) {
    // As in newer headers: PROCESS_MEMORY_COUNTERS_EX2.
    struct { PROCESS_MEMORY_COUNTERS_EX all; SIZE_T only_ours; ULONG64 shared; } m;
    memset(&m, 0, sizeof m);
    if (K32GetProcessMemoryInfo(GetCurrentProcess(), (PROCESS_MEMORY_COUNTERS *)&m, sizeof m) && m.only_ours != 0) return m.only_ours;
    memset(&m, 0, sizeof m);
    return K32GetProcessMemoryInfo(GetCurrentProcess(), (PROCESS_MEMORY_COUNTERS *)&m, sizeof m.all) ? m.all.WorkingSetSize : 0;
}

// The toolkit's own switch, read when the window opens and when the person changes how Windows paints letters. Who set it before keeps it.
void scarlet_plain_letters(void) {
    if (GetEnvironmentVariableW(L"BLOOD_UI_CLEARTYPE", NULL, 0) == 0) SetEnvironmentVariableW(L"BLOOD_UI_CLEARTYPE", L"0");
}
