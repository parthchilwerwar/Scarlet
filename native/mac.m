// What the window toolkit leaves out on a Mac: the bar at the top of the screen, the strip at the top of our window, the window for choosing a
// folder, and a few things that the program wants to know of the system. All of it runs on the thread of the window, but for what says
// otherwise. Menus and the strip follow Bloodify's `mac/bloodify.m` (MIT, see licenses/bloodify).
#import <Cocoa/Cocoa.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#include <copyfile.h>
#include <malloc/malloc.h>
#include <mach/mach.h>
#include <pwd.h>
#include <stdint.h>
#include <sys/attr.h>
#include <sys/stat.h>
#include <xlocale.h>

// The toolkit's.
uint64_t blood_ui_post_event(uint64_t host, uint64_t kind, uint64_t mods, int64_t a, int64_t b);
void *blood_mac_nswindow(uint64_t host);
enum { EV_TICK = 1, EV_DOWN = 4, EV_UP = 5, EV_KEY = 7, CMD = 1, SHIFT = 2, OPT = 4, CTRL = 8, RIGHT_BUTTON = 1 << 16 };

static uint64_t g_host;
static NSWindow *g_window;
static NSMutableArray<NSString *> *g_opened;
static NSEvent *g_press;

static NSString *text_of(const uint8_t *s, size_t n) { return [[NSString alloc] initWithBytes:s length:n encoding:NSUTF8StringEncoding] ?: @""; }
// Puts `s` into `out`. 0 when it isn't there or has no room.
static uint64_t give(NSString *s, uint8_t *out, size_t room) {
    NSData *d = [s dataUsingEncoding:NSUTF8StringEncoding];
    if (d == nil || d.length > room) return 0;
    memcpy(out, d.bytes, d.length);
    return d.length;
}

// ---- the bar at the top of the screen

// A line does what its key does: it sends that key to the window, as if it had been pressed.
@interface ScarletBar : NSObject
@end
@implementation ScarletBar
- (void)press:(NSMenuItem *)i {
    NSArray<NSNumber *> *k = i.representedObject;
    [g_window makeKeyAndOrderFront:nil];
    blood_ui_post_event(g_host, EV_KEY, k[1].unsignedLongLongValue, k[0].longLongValue, 0);
}
- (void)licences:(id)from {
    (void)from;
    NSURL *u = [NSBundle.mainBundle URLForResource:@"licenses" withExtension:nil];
    if (u) [NSWorkspace.sharedWorkspace openURL:u];
}
@end
static ScarletBar *g_bar;
// Ours among the toolkit's: they go when the bar is made anew, in another language.
static NSMutableArray<NSMenuItem *> *g_ours;

// The sign for a key of the toolkit, as a menu wants it.
static NSString *sign_for(long code) {
    switch (code) {
        case 9: return @"\t";
        case 32: return @" ";
        default: break;
    }
    if (code > 32 && code < 127) return [NSString stringWithFormat:@"%c", (char)code];
    return nil;
}
// `f1` is the toolkit's number for the key F1.
static NSMenuItem *line_for(NSString *title, long code, unsigned long mods, long f1) {
    NSString *k = sign_for(code) ?: (code >= f1 && code < f1 + 12 ? [NSString stringWithFormat:@"%C", (unichar)(NSF1FunctionKey + code - f1)] : @"");
    NSMenuItem *i = [[NSMenuItem alloc] initWithTitle:title action:@selector(press:) keyEquivalent:k];
    i.target = g_bar;
    i.representedObject = @[@(code), @(mods)];
    i.keyEquivalentModifierMask = (mods & CMD ? NSEventModifierFlagCommand : 0) | (mods & SHIFT ? NSEventModifierFlagShift : 0) | (mods & OPT ? NSEventModifierFlagOption : 0) | (mods & CTRL ? NSEventModifierFlagControl : 0);
    return i;
}
// By its name in English, which its line in the bar keeps when the menu is called something else. The first one is the program's, and macOS names it.
static NSMenu *menu_named(NSString *name) {
    for (NSMenuItem *i in NSApp.mainMenu.itemArray) {
        if (i.representedObject == nil) i.representedObject = i.submenu.title;
        if ([i.representedObject isEqual:name]) return i.submenu;
    }
    return nil;
}
// Each line of `text`: the menu's name, what it is called, the line's name, its key, and what is held with it; see `State.mac_bar`.
void scarlet_mac_bar(const uint8_t *s, size_t n, int64_t f1) {
    @autoreleasepool {
        if (g_bar == nil) { g_bar = [[ScarletBar alloc] init]; g_ours = [NSMutableArray array]; }
        for (NSMenuItem *i in g_ours) [i.menu removeItem:i];
        [g_ours removeAllObjects];
        NSMenu *bar = NSApp.mainMenu;
        NSMenu *app = bar.itemArray.firstObject.submenu;
        if (app == nil) return;
        NSMutableDictionary<NSString *, NSNumber *> *at = [NSMutableDictionary dictionary];
        void (^put)(NSMenu *, NSString *, NSMenuItem *) = ^(NSMenu *m, NSString *name, NSMenuItem *i) {
            long k = at[name].longValue;
            [m insertItem:i atIndex:k];
            [g_ours addObject:i];
            at[name] = @(k + 1);
        };
        put(app, @"Scarlet", [[NSMenuItem alloc] initWithTitle:@"About Scarlet" action:@selector(orderFrontStandardAboutPanel:) keyEquivalent:@""]);
        if ([NSBundle.mainBundle URLForResource:@"licenses" withExtension:nil]) {
            NSMenuItem *l = [[NSMenuItem alloc] initWithTitle:@"Licences" action:@selector(licences:) keyEquivalent:@""];
            l.target = g_bar;
            put(app, @"Scarlet", l);
        }
        put(app, @"Scarlet", [NSMenuItem separatorItem]);
        for (NSString *line in [text_of(s, n) componentsSeparatedByString:@"\n"]) {
            NSArray<NSString *> *w = [line componentsSeparatedByString:@"\t"];
            if (w.count < 5) continue;
            NSMenu *m = [w[0] isEqualToString:@"Scarlet"] ? app : menu_named(w[0]);
            if (m == nil) {
                // New ones stand where they come: File before Edit, the others before Window.
                m = [[NSMenu alloc] initWithTitle:w[0]];
                NSMenuItem *top = [[NSMenuItem alloc] init];
                top.submenu = m;
                top.representedObject = w[0];
                [bar insertItem:top atIndex:[w[0] isEqualToString:@"File"] ? 1 : bar.numberOfItems - 1];
                [g_ours addObject:top];
            }
            if (m != app && w[1].length > 0) m.title = w[1];
            if ([w[0] isEqualToString:@"Edit"] && at[w[0]] == nil) {
                at[w[0]] = @(m.numberOfItems);
                // macOS puts lines of its own at the end of this one.
                for (long i = 0; i < m.numberOfItems; i++) if ([m itemAtIndex:i].action == @selector(selectAll:)) at[w[0]] = @(i + 1);
                put(m, w[0], [NSMenuItem separatorItem]);
            }
            put(m, w[0], w[2].length == 0 ? [NSMenuItem separatorItem] : line_for(w[2], w[3].integerValue, (unsigned long)w[4].integerValue, f1));
        }
        for (NSString *name in @[@"Scarlet", @"View"]) {
            NSMenu *m = [name isEqualToString:@"Scarlet"] ? app : menu_named(name);
            if (at[name] != nil && at[name].longValue < m.numberOfItems) put(m, name, [NSMenuItem separatorItem]);
        }
    }
}

// ---- the strip at the top of the window

static BOOL not_by_itself(id self, SEL _cmd) { (void)self; (void)_cmd; return NO; }

// The toolkit's own way of taking a press, and ours before it: it keeps the press for `scarlet_mac_drag`, and makes of one with ⌃ that of the other button, as
// every program on a Mac does.
static void (*g_down)(id, SEL, NSEvent *), (*g_right)(id, SEL, NSEvent *);
static void press(NSView *v, SEL c, NSEvent *e) {
    if ((e.modifierFlags & NSEventModifierFlagControl) && !(e.modifierFlags & NSEventModifierFlagCommand) && g_right != NULL) {
        g_right(v, @selector(rightMouseDown:), e);
        // The hand lets go of the left one.
        blood_ui_post_event(g_host, EV_UP, RIGHT_BUTTON, -16, -16);
        return;
    }
    g_press = e;
    g_down(v, c, e);
}

// The three round buttons lie in the middle of our strip, which is higher than the bar that macOS thinks of.
static double g_strip;
static const double LIGHTS_LEFT = 14;
static void lay_lights(void) {
    if (g_window == nil || g_strip <= 0 || (g_window.styleMask & NSWindowStyleMaskFullScreen)) return;
    NSButton *first = [g_window standardWindowButton:NSWindowCloseButton];
    NSView *bar = first.superview, *box = bar.superview;
    if (box == nil) return;
    NSRect f = box.frame;
    f.size.height = g_strip;
    f.origin.y = g_window.frame.size.height - g_strip;
    if (!NSEqualRects(box.frame, f)) box.frame = f;
    double x = LIGHTS_LEFT;
    for (NSWindowButton b = NSWindowCloseButton; b <= NSWindowZoomButton; b++) {
        NSButton *v = [g_window standardWindowButton:b];
        NSPoint p = NSMakePoint(x, round((bar.frame.size.height - v.frame.size.height) / 2));
        if (!NSEqualPoints(v.frame.origin, p)) [v setFrameOrigin:p];
        x += v.frame.size.width + 6;
    }
}

// Dropped on our sign in the Dock, or opened with us in the Finder.
static void open_urls(id self, SEL _cmd, NSApplication *a, NSArray<NSURL *> *urls) {
    (void)self; (void)_cmd; (void)a;
    for (NSURL *u in urls) if (u.isFileURL) [g_opened addObject:u.path];
    if (g_host) blood_ui_post_event(g_host, EV_TICK, 0, 0, 0);
}
// Before the window is open, or the first of them would be missed.
void scarlet_mac_start(void) {
    // A key that is held types its letter again and again, as in every editor, and doesn't offer letters with marks. Who wants them sets this for
    // Scarlet, and that counts more.
    [NSUserDefaults.standardUserDefaults registerDefaults:@{@"ApplePressAndHoldEnabled": @NO}];
    g_opened = [NSMutableArray array];
    Class c = objc_getClass("UiAppDelegate");
    if (c != Nil) class_addMethod(c, @selector(application:openURLs:), (IMP)open_urls, "v@:@@");
}
// The next of them, 0 when there is none.
uint64_t scarlet_mac_opened(uint8_t *out, size_t room) {
    @autoreleasepool {
        if (g_opened.count == 0) return 0;
        uint64_t n = give(g_opened[0], out, room);
        [g_opened removeObjectAtIndex:0];
        return n;
    }
}

// The window is there. `strip` is how high our strip at its top is.
void scarlet_mac_window(uint64_t host, double strip) {
    @autoreleasepool {
        NSWindow *w = (__bridge NSWindow *)blood_mac_nswindow(host);
        if (w == nil) return;
        g_host = host;
        g_strip = strip;
        if (g_window != w) {
            g_window = w;
            // macOS would move the window by everything that lies in the strip, buttons and tabs too.
            for (NSView *v in w.contentView.subviews) {
                class_addMethod(v.class, @selector(mouseDownCanMoveWindow), (IMP)not_by_itself, "c@:");
                if (![v.layer isKindOfClass:CAMetalLayer.class] || g_down != NULL) continue;
                g_right = (void (*)(id, SEL, NSEvent *))class_getMethodImplementation(v.class, @selector(rightMouseDown:));
                g_down = (void (*)(id, SEL, NSEvent *))class_getMethodImplementation(v.class, @selector(mouseDown:));
                class_replaceMethod(v.class, @selector(mouseDown:), (IMP)press, "v@:@");
            }
            for (NSNotificationName n in @[NSWindowDidResizeNotification, NSWindowDidExitFullScreenNotification, NSWindowDidBecomeKeyNotification, NSWindowDidResignKeyNotification, NSWindowDidChangeBackingPropertiesNotification])
                [NSNotificationCenter.defaultCenter addObserverForName:n object:w queue:nil usingBlock:^(NSNotification *x) { (void)x; lay_lights(); }];
            // Nothing else would wake the program when these have come back or gone, and our words would lie under them.
            for (NSNotificationName n in @[NSWindowDidEnterFullScreenNotification, NSWindowDidExitFullScreenNotification])
                [NSNotificationCenter.defaultCenter addObserverForName:n object:w queue:nil usingBlock:^(NSNotification *x) { (void)x; lay_lights(); blood_ui_post_event(g_host, EV_TICK, 0, 0, 0); }];
        }
        lay_lights();
    }
}
// How far from the left the three round buttons reach; 0 when they aren't there.
double scarlet_mac_lights(void) {
    if (g_window == nil || (g_window.styleMask & NSWindowStyleMaskFullScreen)) return 0;
    return NSMaxX([g_window standardWindowButton:NSWindowZoomButton].frame);
}
// The strip was pressed where nothing of ours is: the window follows the hand, until it lets go. `twice`: what the person chose for that in the
// settings of the system.
void scarlet_mac_drag(int32_t twice) {
    @autoreleasepool {
        if (g_window == nil) return;
        if (twice) {
            NSString *what = [NSUserDefaults.standardUserDefaults stringForKey:@"AppleActionOnDoubleClick"] ?: @"Maximize";
            if ([what isEqualToString:@"Minimize"]) [g_window performMiniaturize:nil];
            else if (![what isEqualToString:@"None"]) [g_window performZoom:nil];
            return;
        }
        NSEvent *e = g_press;
        g_press = nil;
        if (e == nil || !(NSEvent.pressedMouseButtons & 1)) return;
        [g_window performWindowDragWithEvent:e];
    }
}

// ---- choosing a folder

// Ours waits meanwhile. 0: chosen, 1: closed, 2: it couldn't be shown.
int32_t scarlet_mac_folder(const uint8_t *from, size_t n, uint8_t *out, size_t room, uint64_t *len) {
    *len = 0;
    @autoreleasepool {
        NSOpenPanel *p = [NSOpenPanel openPanel];
        if (p == nil) return 2;
        p.canChooseDirectories = YES;
        p.canChooseFiles = NO;
        p.canCreateDirectories = YES;
        p.allowsMultipleSelection = NO;
        p.prompt = @"Open";
        p.message = @"Open folder";
        if (n > 0) p.directoryURL = [NSURL fileURLWithPath:text_of(from, n) isDirectory:YES];
        NSModalResponse r = [p runModal];
        [g_window makeKeyAndOrderFront:nil];
        if (r != NSModalResponseOK) return 1;
        *len = give(p.URL.path, out, room);
        return *len > 0 ? 0 : 2;
    }
}

// ---- what the system knows

// Our sign in the Dock jumps once, if somebody works in another program. From any thread.
void scarlet_mac_jump(void) { dispatch_async(dispatch_get_main_queue(), ^{ [NSApp requestUserAttention:NSInformationalRequest]; }); }

// What the Activity Monitor calls Memory, in bytes.
uint64_t scarlet_mac_memory(void) {
    task_vm_info_data_t i;
    mach_msg_type_number_t c = TASK_VM_INFO_COUNT;
    return task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&i, &c) == KERN_SUCCESS ? i.phys_footprint : 0;
}
// The file `from` takes the place of `to`: what a Mac keeps about that one beside its text goes over to it, as the colours and remarks of the Finder, who
// may do what with it, and when it was made.
void scarlet_mac_keep(const uint8_t *from, size_t n, const uint8_t *to, size_t m) {
    @autoreleasepool {
        const char *new = text_of(from, n).fileSystemRepresentation, *old = text_of(to, m).fileSystemRepresentation;
        struct stat st;
        if (n == 0 || m == 0 || lstat(old, &st) != 0 || !S_ISREG(st.st_mode)) return;
        copyfile(old, new, NULL, COPYFILE_XATTR | COPYFILE_NOFOLLOW);
        copyfile(old, new, NULL, COPYFILE_ACL | COPYFILE_NOFOLLOW);
        struct attrlist made = {.bitmapcount = ATTR_BIT_MAP_COUNT, .commonattr = ATTR_CMN_CRTIME};
        setattrlist(new, &made, &st.st_birthtimespec, sizeof st.st_birthtimespec, FSOPT_NOFOLLOW);
    }
}
// What was freed and is kept for later goes back to macOS.
void scarlet_mac_give_back(void) { malloc_zone_pressure_relief(NULL, 0); }

// Before there is a second thread: what every program gets to see that we start. Started from the Finder we have no language, and programs in the
// terminal would print question marks. `path` is where programs are, "" to leave that as it is.
void scarlet_mac_surroundings(const uint8_t *path, size_t n) {
    @autoreleasepool {
        if (n > 0) setenv("PATH", text_of(path, n).UTF8String, 1);
        if (getenv("LANG") != NULL || getenv("LC_ALL") != NULL || getenv("LC_CTYPE") != NULL) return;
        NSLocale *l = NSLocale.currentLocale;
        NSString *name = [NSString stringWithFormat:@"%@_%@.UTF-8", l.languageCode, l.countryCode];
        locale_t there = newlocale(LC_ALL_MASK, name.UTF8String, NULL);
        if (there != NULL) freelocale(there);
        setenv("LANG", there != NULL ? name.UTF8String : "en_US.UTF-8", 1);
    }
}
// The shell that the person has chosen for the terminal.
uint64_t scarlet_mac_shell(uint8_t *out, size_t room) {
    struct passwd *p = getpwuid(getuid());
    size_t n = p == NULL || p->pw_shell == NULL ? 0 : strlen(p->pw_shell);
    if (n == 0 || n > room) return 0;
    memcpy(out, p->pw_shell, n);
    return n;
}
