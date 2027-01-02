// mac-hand STEP...: a hand for `tools/try-mac.sh`. It presses keys and the mouse as a person would, through the system and not
// through the program that is tried.      clang -O2 -Wall -framework ApplicationServices -o mac-hand tools/mac-hand.c
//   "press cmd+shift+p"  "type some words"  "move X Y"  "click X Y [TIMES]"  "right X Y"  "drag X Y TO_X TO_Y"  "wheel DY [DX]"  "sleep MS"
//   "window PID"   says where the largest window of that program is: its number, X, Y, width, height
#include <ApplicationServices/ApplicationServices.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static const struct { const char *name; CGKeyCode code; } KEYS[] = {
    {"a", 0}, {"s", 1}, {"d", 2}, {"f", 3}, {"h", 4}, {"g", 5}, {"z", 6}, {"x", 7}, {"c", 8}, {"v", 9}, {"b", 11}, {"q", 12}, {"w", 13}, {"e", 14}, {"r", 15}, {"y", 16}, {"t", 17},
    {"1", 18}, {"2", 19}, {"3", 20}, {"4", 21}, {"6", 22}, {"5", 23}, {"=", 24}, {"9", 25}, {"7", 26}, {"-", 27}, {"8", 28}, {"0", 29}, {"]", 30}, {"o", 31}, {"u", 32}, {"[", 33}, {"i", 34},
    {"p", 35}, {"enter", 36}, {"l", 37}, {"j", 38}, {"'", 39}, {"k", 40}, {";", 41}, {"\\", 42}, {",", 43}, {"/", 44}, {"n", 45}, {"m", 46}, {".", 47}, {"tab", 48}, {"space", 49}, {"`", 50},
    {"backspace", 51}, {"escape", 53}, {"f5", 96}, {"f7", 98}, {"f3", 99}, {"f8", 100}, {"home", 115}, {"pageup", 116}, {"delete", 117}, {"end", 119}, {"pagedown", 121}, {"f12", 111}, {"f2", 120},
    {"left", 123}, {"right", 124}, {"down", 125}, {"up", 126},
};
static void post(CGEventRef e) { CGEventPost(kCGHIDEventTap, e); CFRelease(e); usleep(12000); }
// What is held is pressed by itself, as by a hand, so that no program sees it before or after.
static const struct { const char *name; CGKeyCode code; CGEventFlags flag; } HELD[] = {
    {"ctrl", 59, kCGEventFlagMaskControl}, {"opt", 58, kCGEventFlagMaskAlternate}, {"shift", 56, kCGEventFlagMaskShift}, {"cmd", 55, kCGEventFlagMaskCommand},
};
static void key(CGKeyCode k, bool down, CGEventFlags f) {
    CGEventRef e = CGEventCreateKeyboardEvent(NULL, k, down);
    // Arrows and the like say that they are some.
    if (k >= 114 || (k >= 96 && k <= 111)) f |= kCGEventFlagMaskSecondaryFn;
    if (k >= 123 && k <= 126) f |= kCGEventFlagMaskNumericPad;
    CGEventSetFlags(e, f);
    post(e);
}
static int press(char *what) {
    CGEventFlags f = 0;
    char *last = what, *plus;
    while ((plus = strchr(last, '+')) != NULL && plus[1] != 0) {
        *plus = 0;
        for (size_t i = 0; i < 4; i++) if (strcmp(last, HELD[i].name) == 0) { f |= HELD[i].flag; key(HELD[i].code, true, f); }
        last = plus + 1;
    }
    int found = 0;
    for (size_t i = 0; i < sizeof KEYS / sizeof *KEYS; i++) if (strcmp(last, KEYS[i].name) == 0) {
        key(KEYS[i].code, true, f);
        key(KEYS[i].code, false, f);
        found = 1;
    }
    for (size_t i = 4; i-- > 0;) if (f & HELD[i].flag) { f &= ~HELD[i].flag; key(HELD[i].code, false, f); }
    return found;
}
static void type(const char *words) {
    CFStringRef s = CFStringCreateWithCString(NULL, words, kCFStringEncodingUTF8);
    for (CFIndex i = 0; s != NULL && i < CFStringGetLength(s);) {
        CFRange r = CFStringGetRangeOfComposedCharactersAtIndex(s, i);
        UniChar c[32];
        if (r.length > 32) r.length = 32;
        CFStringGetCharacters(s, r, c);
        for (int down = 1; down >= 0; down--) {
            CGEventRef e = CGEventCreateKeyboardEvent(NULL, 0, down);
            CGEventSetFlags(e, 0);
            CGEventKeyboardSetUnicodeString(e, (UniCharCount)r.length, c);
            post(e);
        }
        i = r.location + r.length;
    }
    if (s != NULL) CFRelease(s);
}
static void mouse(CGEventType t, double x, double y, CGMouseButton b, int nth) {
    CGEventRef e = CGEventCreateMouseEvent(NULL, t, CGPointMake(x, y), b);
    if (nth > 0) CGEventSetIntegerValueField(e, kCGMouseEventClickState, nth);
    CGEventSetFlags(e, 0);
    post(e);
}
static int window(int pid) {
    CFArrayRef all = CGWindowListCopyWindowInfo(kCGWindowListOptionOnScreenOnly | kCGWindowListExcludeDesktopElements, kCGNullWindowID);
    CGRect best = CGRectZero;
    int id = 0;
    for (CFIndex i = 0; all != NULL && i < CFArrayGetCount(all); i++) {
        CFDictionaryRef w = CFArrayGetValueAtIndex(all, i);
        int p = 0, n = 0, layer = 0;
        CGRect r;
        CFNumberGetValue(CFDictionaryGetValue(w, kCGWindowOwnerPID), kCFNumberIntType, &p);
        CFNumberGetValue(CFDictionaryGetValue(w, kCGWindowNumber), kCFNumberIntType, &n);
        CFNumberGetValue(CFDictionaryGetValue(w, kCGWindowLayer), kCFNumberIntType, &layer);
        if (p != pid || layer != 0 || !CGRectMakeWithDictionaryRepresentation(CFDictionaryGetValue(w, kCGWindowBounds), &r)) continue;
        if (r.size.width * r.size.height > best.size.width * best.size.height) { best = r; id = n; }
    }
    if (id == 0) return 0;
    printf("%d %g %g %g %g\n", id, best.origin.x, best.origin.y, best.size.width, best.size.height);
    return 1;
}

int main(int n, char **v) {
    for (int i = 1; i < n; i++) {
        double a = 0, b = 0, c = 0, d = 0;
        int k = 1, ok = 1;
        if (strncmp(v[i], "press ", 6) == 0) ok = press(v[i] + 6);
        else if (strncmp(v[i], "type ", 5) == 0) type(v[i] + 5);
        else if (sscanf(v[i], "sleep %lf", &a) == 1) usleep((useconds_t)(a * 1000));
        else if (sscanf(v[i], "window %lf", &a) == 1) ok = window((int)a);
        else if (sscanf(v[i], "move %lf %lf", &a, &b) == 2) mouse(kCGEventMouseMoved, a, b, kCGMouseButtonLeft, 0);
        else if (sscanf(v[i], "click %lf %lf %d", &a, &b, &k) >= 2) {
            mouse(kCGEventMouseMoved, a, b, kCGMouseButtonLeft, 0);
            for (int j = 1; j <= k; j++) { mouse(kCGEventLeftMouseDown, a, b, kCGMouseButtonLeft, j); mouse(kCGEventLeftMouseUp, a, b, kCGMouseButtonLeft, j); }
        } else if (sscanf(v[i], "right %lf %lf", &a, &b) == 2) {
            mouse(kCGEventMouseMoved, a, b, kCGMouseButtonLeft, 0);
            mouse(kCGEventRightMouseDown, a, b, kCGMouseButtonRight, 1);
            mouse(kCGEventRightMouseUp, a, b, kCGMouseButtonRight, 1);
        } else if (sscanf(v[i], "drag %lf %lf %lf %lf", &a, &b, &c, &d) == 4) {
            mouse(kCGEventMouseMoved, a, b, kCGMouseButtonLeft, 0);
            mouse(kCGEventLeftMouseDown, a, b, kCGMouseButtonLeft, 1);
            usleep(150000);
            for (int j = 1; j <= 20; j++) mouse(kCGEventLeftMouseDragged, a + (c - a) * j / 20, b + (d - b) * j / 20, kCGMouseButtonLeft, 1);
            usleep(100000);
            mouse(kCGEventLeftMouseUp, c, d, kCGMouseButtonLeft, 1);
        } else if (sscanf(v[i], "wheel %lf %lf", &a, &b) >= 1) {
            CGEventRef e = CGEventCreateScrollWheelEvent(NULL, kCGScrollEventUnitLine, 2, (int32_t)a, (int32_t)b);
            post(e);
        } else ok = 0;
        if (!ok) { fprintf(stderr, "mac-hand: %s\n", v[i]); return 1; }
    }
    return 0;
}
