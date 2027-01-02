// mac-hand STEP...: a hand for `tools/try-mac.sh`. It presses keys and the mouse as a person would, through the system and not
// through the program that is tried.      clang -O2 -Wall -framework ApplicationServices -framework Carbon -o mac-hand tools/mac-hand.c
//   "press cmd+shift+p"  "hold a 9" "type some words"  "move X Y"  "click X Y [TIMES [MS]]"  "cmd-click X Y"  "right X Y"  "drag X Y TO_X TO_Y"  "wheel DY [DX]"  "pull DY [DX]": two fingers
//   "sleep MS"     "keyboard com.apple.keylayout.German"
//   "window PID"   says where the largest window of that program is: its number, X, Y, width, height
//   "on PID TEXT"  clicks in the middle of what a screen reader finds with that in its name ("=TEXT": that is its name); "names PID" says all that it finds
#include <ApplicationServices/ApplicationServices.h>
#include <Carbon/Carbon.h>
#include <stdio.h>
#include <time.h>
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
// Held down until it has come so many times more.
static int hold(const char *name, int times) {
    for (size_t i = 0; i < sizeof KEYS / sizeof *KEYS; i++) if (strcmp(name, KEYS[i].name) == 0) {
        key(KEYS[i].code, true, 0);
        usleep(600000);
        for (int j = 0; j < times; j++) {
            CGEventRef e = CGEventCreateKeyboardEvent(NULL, KEYS[i].code, true);
            CGEventSetIntegerValueField(e, kCGKeyboardEventAutorepeat, 1);
            post(e);
            usleep(60000);
        }
        key(KEYS[i].code, false, 0);
        return 1;
    }
    return 0;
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
static CGEventFlags g_held;
static void mouse(CGEventType t, double x, double y, CGMouseButton b, int nth) {
    CGEventRef e = CGEventCreateMouseEvent(NULL, t, CGPointMake(x, y), b);
    if (nth > 0) CGEventSetIntegerValueField(e, kCGMouseEventClickState, nth);
    CGEventSetFlags(e, g_held);
    post(e);
}
// `rest`: for how many milliseconds more the button stays down, and up before the next.
static void click(double x, double y, int times, int rest) {
    mouse(kCGEventMouseMoved, x, y, kCGMouseButtonLeft, 0);
    for (int j = 1; j <= times; j++) {
        mouse(kCGEventLeftMouseDown, x, y, kCGMouseButtonLeft, j); usleep((useconds_t)rest * 1000);
        mouse(kCGEventLeftMouseUp, x, y, kCGMouseButtonLeft, j); usleep((useconds_t)rest * 1000);
    }
}
// Chooses another keyboard, as in the menu at the top of the screen. One that is a part of another program for writing needs that, too.
static int keyboard(const char *name) {
    CFArrayRef every = TISCreateInputSourceList(NULL, true);
    for (CFIndex i = 0; every != NULL && i < CFArrayGetCount(every); i++) {
        TISInputSourceRef s = (TISInputSourceRef)CFArrayGetValueAtIndex(every, i);
        char one[300] = "";
        CFStringGetCString(TISGetInputSourceProperty(s, kTISPropertyInputSourceID), one, sizeof one, kCFStringEncodingUTF8);
        if (strncmp(name, one, strlen(one)) == 0) { OSStatus e = TISEnableInputSource(s); printf("%s: %d\n", one, (int)e); }
    }
    usleep(500000);
    CFStringRef id = CFStringCreateWithCString(NULL, name, kCFStringEncodingUTF8);
    const void *k[] = {kTISPropertyInputSourceID}, *v[] = {id};
    CFDictionaryRef want = CFDictionaryCreate(NULL, k, v, 1, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    CFArrayRef all = TISCreateInputSourceList(want, true);
    if (all == NULL || CFArrayGetCount(all) == 0) return 0;
    TISInputSourceRef s = (TISInputSourceRef)CFArrayGetValueAtIndex(all, 0);
    OSStatus e = TISSelectInputSource(s);
    if (e != noErr) printf("%s can't be chosen: %d\n", name, (int)e);
    return e == noErr;
}
static CFTypeRef part_of(AXUIElementRef e, CFStringRef what) { CFTypeRef v = NULL; return AXUIElementCopyAttributeValue(e, what, &v) == kAXErrorSuccess ? v : NULL; }
static int words_of(AXUIElementRef e, CFStringRef what, char *out, size_t n) {
    CFTypeRef v = part_of(e, what);
    int ok = v != NULL && CFGetTypeID(v) == CFStringGetTypeID() && CFStringGetLength(v) > 0 && CFStringGetCString(v, out, (CFIndex)n, kCFStringEncodingUTF8);
    if (v != NULL) CFRelease(v);
    return ok;
}
// `want` NULL: says all. Otherwise it clicks the first with that in its name; 1 when there was one.
static int look_for(AXUIElementRef e, const char *want, int deep) {
    char role[200] = "", name[4000] = "";
    words_of(e, kAXRoleAttribute, role, sizeof role);
    if (!words_of(e, kAXTitleAttribute, name, sizeof name) && !words_of(e, kAXDescriptionAttribute, name, sizeof name)) words_of(e, kAXValueAttribute, name, sizeof name);
    if (want == NULL && name[0]) printf("%*s%s: %.150s\n", deep * 2, "", role, name);
    if (want != NULL && (want[0] == '=' ? strcmp(name, want + 1) == 0 : strstr(name, want) != NULL) && strcmp(role, "AXWindow") != 0) {
        CFTypeRef p = part_of(e, kAXPositionAttribute), s = part_of(e, kAXSizeAttribute);
        CGPoint at; CGSize size;
        if (p != NULL && s != NULL && AXValueGetValue(p, kAXValueTypeCGPoint, &at) && AXValueGetValue(s, kAXValueTypeCGSize, &size) && size.width > 0) { click(at.x + size.width / 2, at.y + size.height / 2, 1, 0); return 1; }
    }
    CFTypeRef all = deep < 40 ? part_of(e, kAXChildrenAttribute) : NULL;
    int found = 0;
    for (CFIndex i = 0; all != NULL && !found && i < CFArrayGetCount(all); i++) found = look_for(CFArrayGetValueAtIndex(all, i), want, deep + 1);
    return found;
}
static int reader(int pid, const char *want) {
    AXUIElementRef a = AXUIElementCreateApplication(pid);
    CFTypeRef all = part_of(a, kAXWindowsAttribute);
    int found = 0;
    for (CFIndex i = 0; all != NULL && !found && i < CFArrayGetCount(all); i++) found = look_for(CFArrayGetValueAtIndex(all, i), want, 0);
    return found || want == NULL;
}
static CGRect bounds(int pid, int *number) {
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
    if (all != NULL) CFRelease(all);
    *number = id;
    return best;
}
static int window(int pid) {
    int id = 0;
    CGRect r = bounds(pid, &id);
    if (id != 0) printf("%d %g %g %g %g\n", id, r.origin.x, r.origin.y, r.size.width, r.size.height);
    return id != 0;
}
// Each place and size that the window has in so many milliseconds, and when.
static void course(int pid, int ms) {
    CGRect was = CGRectNull;
    uint64_t from = clock_gettime_nsec_np(CLOCK_UPTIME_RAW), now = from;
    for (int id = 0; now - from < (uint64_t)ms * 1000000; usleep(5000), now = clock_gettime_nsec_np(CLOCK_UPTIME_RAW)) {
        CGRect r = bounds(pid, &id);
        if (id == 0 || CGRectEqualToRect(r, was)) continue;
        was = r;
        printf("%llu: %g %g %g %g\n", (unsigned long long)((now - from) / 1000000), r.origin.x, r.origin.y, r.size.width, r.size.height);
    }
}

int main(int n, char **v) {
    for (int i = 1; i < n; i++) {
        double a = 0, b = 0, c = 0, d = 0;
        int k = 1, ok = 1;
        char name[40];
        if (strncmp(v[i], "press ", 6) == 0) ok = press(v[i] + 6);
        else if (sscanf(v[i], "hold %39s %d", name, &k) == 2) ok = hold(name, k);
        else if (strncmp(v[i], "type ", 5) == 0) type(v[i] + 5);
        else if (sscanf(v[i], "sleep %lf", &a) == 1) usleep((useconds_t)(a * 1000));
        else if (sscanf(v[i], "window %lf", &a) == 1) ok = window((int)a);
        else if (sscanf(v[i], "course %lf %lf", &a, &b) == 2) course((int)a, (int)b);
        else if (sscanf(v[i], "move %lf %lf", &a, &b) == 2) mouse(kCGEventMouseMoved, a, b, kCGMouseButtonLeft, 0);
        else if (sscanf(v[i], "click %lf %lf %d %lf", &a, &b, &k, &c) >= 2) {
            click(a, b, k, (int)c);
        } else if (sscanf(v[i], "cmd-click %lf %lf", &a, &b) == 2) {
            g_held = kCGEventFlagMaskCommand;
            key(55, true, g_held);
            click(a, b, 1, 0);
            g_held = 0;
            key(55, false, 0);
        } else if (strncmp(v[i], "keyboard ", 9) == 0) ok = keyboard(v[i] + 9);
        else if (sscanf(v[i], "names %lf", &a) == 1) ok = reader((int)a, NULL);
        else if (strncmp(v[i], "on ", 3) == 0 && sscanf(v[i], "on %lf %n", &a, &k) == 1) ok = reader((int)a, v[i] + k);
        else if (sscanf(v[i], "right %lf %lf", &a, &b) == 2) {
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
        } else if (sscanf(v[i], "pull %lf %lf", &a, &b) >= 1) {
            // Begins, goes on, ends: as the system tells it of a trackpad.
            for (int j = 0; j <= 10; j++) {
                CGEventRef e = CGEventCreateScrollWheelEvent(NULL, kCGScrollEventUnitPixel, 2, j == 10 ? 0 : (int32_t)(a / 10), j == 10 ? 0 : (int32_t)(b / 10));
                CGEventSetIntegerValueField(e, kCGScrollWheelEventIsContinuous, 1);
                CGEventSetIntegerValueField(e, kCGScrollWheelEventScrollPhase, j == 0 ? 1 : j == 10 ? 4 : 2);
                post(e);
            }
        } else ok = 0;
        if (!ok) { fprintf(stderr, "mac-hand: %s\n", v[i]); return 1; }
    }
    return 0;
}
