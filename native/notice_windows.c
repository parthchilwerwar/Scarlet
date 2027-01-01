// Flashes our button in the taskbar until the window comes to the front. Windows allows these calls from any thread. Nothing is said about
// what is in the window.
#include <windows.h>
#include <stdint.h>

static BOOL CALLBACK is_ours(HWND w, LPARAM found) {
    DWORD of = 0;
    GetWindowThreadProcessId(w, &of);
    if (of != GetCurrentProcessId() || !IsWindowVisible(w) || GetWindow(w, GW_OWNER) != NULL) return TRUE;
    *(HWND *)found = w;
    return FALSE;
}

// 0 when it flashes, 1 when there is no window.
int32_t scarlet_notice_flash(void) {
    HWND w = NULL;
    EnumWindows(is_ours, (LPARAM)&w);
    if (w == NULL) return 1;
    FLASHWINFO f = { sizeof f, w, FLASHW_TRAY | FLASHW_TIMERNOFG, 0, 0 };
    FlashWindowEx(&f);
    return 0;
}
