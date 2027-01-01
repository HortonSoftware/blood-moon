// Development only, never shipped, thrown away after one use. Answers questions 0.2, 0.3, 0.5 and 0.6 of docs/MACHOST.md in one
// sitting with the Mac's owner. docs/design-time/MAC-TRIAL.md is their sheet, mac_trial.sh builds, signs, starts and removes it.
//
// It looks at the screen in 160 by 100 points, where nothing can be read, notes how many pictures came, whether they are blank and
// whether one differs from the one before, and keeps none. It presses left Shift and right Control, which do nothing alone, and
// three times the letter x, only on a lock screen that the system has named in two ways. Nothing else, and no mouse.
//
// Roles: window  the person's side: puts the item into the Keychain, asks launchd for the host
//        host    started by launchd: asks for the permissions, looks, presses
//        helper  started by the host in a process group of its own: lets go of what is down when the host is gone
//        mate    the same without its own group, to compare. Presses nothing
//        ask     a new process that says what it may do
//        off     takes the host away from launchd, and the item out of the Keychain
//        report, selftest   no permission, nothing on the screen
// Everything that touches the computer is under "The computer", and has a made-up twin for `dry`, which is files in DIR/sim.
#import <AppKit/AppKit.h>
#import <ScreenCaptureKit/ScreenCaptureKit.h>
#import <ServiceManagement/ServiceManagement.h>
#import <IOKit/pwr_mgt/IOPMLib.h>
#import <Security/Security.h>
#include <pthread.h>
#include <spawn.h>
#include <sys/wait.h>
#include <poll.h>
#include <stdatomic.h>

#define ID @"com.hortonsoftware.bloodmoon.trial"
#define PLIST @"com.hortonsoftware.bloodmoon.trial.host.plist"
enum { SHIFT = 56, CONTROL = 62, LETTER_X = 7, AGAIN = 75, LONGEST = 600 };

static bool dry;
static NSString *dir, *job, *role;  // job: how launchd calls the host, DOMAIN/LABEL
static char **environ_of(void) { extern char **environ; return environ; }

// ---- Files: a log for people, facts for the report, and lines for the owner

static double wall(void) { return [NSDate date].timeIntervalSince1970; }
static double ms(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW) / 1e6; }
static NSString *in_dir(NSString *name) { return [dir stringByAppendingPathComponent:name]; }
static bool there(NSString *name) { return access(in_dir(name).fileSystemRepresentation, F_OK) == 0; }
static void touch(NSString *name) { [NSData.data writeToFile:in_dir(name) atomically:NO]; }
static void gone(NSString *name) { unlink(in_dir(name).fileSystemRepresentation); }
static void add(NSString *name, NSString *line) {
    int f = open(in_dir(name).fileSystemRepresentation, O_WRONLY | O_APPEND | O_CREAT, 0600);
    if (f < 0) return;
    NSData *d = [[line stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    write(f, d.bytes, d.length);
    close(f);
}
static void note(NSString *fmt, ...) NS_FORMAT_FUNCTION(1, 2);
static void note(NSString *fmt, ...) {
    va_list a; va_start(a, fmt);
    NSString *s = [[NSString alloc] initWithFormat:fmt arguments:a];
    va_end(a);
    double t = wall(); time_t sec = (time_t)t; struct tm tm; localtime_r(&sec, &tm);
    add(@"log.txt", [NSString stringWithFormat:@"%02d:%02d:%02d.%03d %@[%d] %@", tm.tm_hour, tm.tm_min, tm.tm_sec, (int)((t - sec) * 1000), role, getpid(), s]);
}
static void fact(NSString *key, NSString *value) { note(@"%@ = %@", key, value); add(@"facts.txt", [NSString stringWithFormat:@"%@=%@", key, value]); }
static NSDictionary<NSString *, NSString *> *read_facts(NSString *path) {
    NSMutableDictionary *all = [NSMutableDictionary dictionary];
    for (NSString *line in [[NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:nil] componentsSeparatedByString:@"\n"]) {
        NSRange r = [line rangeOfString:@"="];
        if (r.location != NSNotFound) all[[line substringToIndex:r.location]] = [line substringFromIndex:r.location + 1];
    }
    return all;
}
static NSString *get(NSString *key) { return read_facts(in_dir(@"facts.txt"))[key]; }
static void say(NSString *line) { note(@"to the owner: %@", line); add(@"say.txt", line); }
static NSString *yes(bool b) { return b ? @"yes" : @"no"; }

/// Seconds left. Without a start by the owner's own command, or with an end further away than it may be, none.
static double left(void) {
    double end = [NSString stringWithContentsOfFile:in_dir(@"deadline") encoding:NSUTF8StringEncoding error:nil].doubleValue, n = end - wall();
    return n > LONGEST ? 0 : n;
}
static bool over(void) { return left() <= 0 || there(@"stop"); }
static bool until(double seconds, bool (^so)(void)) {
    double end = ms() + seconds * 1000;
    for (;;) { if (so()) return true; if (ms() >= end || over()) return false; usleep(50000); }
}
static void rest(double seconds) { until(seconds, ^bool { return false; }); }

static pid_t begin(NSArray<NSString *> *words, int in, bool own_group) {
    const char *argv[16]; int n = 0;
    for (NSString *w in words) argv[n++] = w.UTF8String;
    argv[n] = NULL;
    posix_spawn_file_actions_t f; posix_spawn_file_actions_init(&f);
    if (in >= 0) posix_spawn_file_actions_adddup2(&f, in, 0); else posix_spawn_file_actions_addopen(&f, 0, "/dev/null", O_RDONLY, 0);
    posix_spawn_file_actions_addopen(&f, 1, "/dev/null", O_WRONLY, 0);
    posix_spawn_file_actions_addopen(&f, 2, "/dev/null", O_WRONLY, 0);
    posix_spawnattr_t a; posix_spawnattr_init(&a);
    sigset_t none, all; sigemptyset(&none); sigfillset(&all);
    posix_spawnattr_setsigmask(&a, &none); posix_spawnattr_setsigdefault(&a, &all); posix_spawnattr_setpgroup(&a, 0);
    posix_spawnattr_setflags(&a, POSIX_SPAWN_CLOEXEC_DEFAULT | POSIX_SPAWN_SETSIGMASK | POSIX_SPAWN_SETSIGDEF | (own_group ? POSIX_SPAWN_SETPGROUP : 0));
    pid_t p = 0;
    int e = posix_spawn(&p, argv[0], &f, &a, (char **)argv, environ_of());
    posix_spawn_file_actions_destroy(&f); posix_spawnattr_destroy(&a);
    if (e) note(@"%@ didn't start: %s", words[0], strerror(e));
    return e ? 0 : p;
}
static int run(NSArray<NSString *> *words) {
    pid_t p = begin(words, -1, false);
    int st = 0;
    if (!p || waitpid(p, &st, 0) != p) return -1;
    return WIFEXITED(st) ? WEXITSTATUS(st) : -1;
}
static NSArray<NSString *> *myself(NSString *as) {
    NSArray *w = @[NSBundle.mainBundle.executablePath, as, dir, job];
    return dry ? [w arrayByAddingObject:@"dry"] : w;
}

// ---- The computer

static bool can_see(void) { return dry ? there(@"sim/screen") : CGPreflightScreenCaptureAccess(); }
static bool can_type(void) { return dry ? there(@"sim/post") : CGPreflightPostEventAccess(); }
/// What a new process may do: 1 the screen, 2 keys. -1 when it didn't say.
static int asked_anew(void) { int n = run(myself(@"ask")); return n >= 64 && n < 68 ? n - 64 : -1; }

static bool key_down(CGEventSourceStateID where, int key) {
    return dry ? there([NSString stringWithFormat:@"sim/key-%d", key]) : CGEventSourceKeyState(where, (CGKeyCode)key);
}
static bool is_down(int key) { return !(dry && there(@"sim/blind")) && key_down(kCGEventSourceStateCombinedSessionState, key); }
/// The only place that presses. Left Shift, right Control, x and nothing else.
static CGEventRef key_event(int key, bool down) {
    if (key != SHIFT && key != CONTROL && key != LETTER_X) return NULL;
    static CGEventSourceRef own;
    if (!own) own = CGEventSourceCreate(kCGEventSourceStatePrivate);
    CGEventRef e = CGEventCreateKeyboardEvent(own, (CGKeyCode)key, down);
    if (e) CGEventSetFlags(e, !down || key == LETTER_X ? 0 : key == SHIFT ? kCGEventFlagMaskShift | 0x2 : kCGEventFlagMaskControl | 0x2000);
    return e;
}
static void post(int key, bool down) {
    if (dry) {
        NSString *k = [NSString stringWithFormat:@"sim/key-%d", key];
        if (key != SHIFT && key != CONTROL && key != LETTER_X) return;
        if (can_type()) { if (down) touch(k); else gone(k); }
        add(@"sim/posted", [NSString stringWithFormat:@"%d %@", key, down ? @"down" : @"up"]);
        return;
    }
    CGEventRef e = key_event(key, down);
    if (e) { CGEventPost(kCGSessionEventTap, e); CFRelease(e); }
}
static NSString *where_down(int key) {
    uint64_t mask = key == SHIFT ? kCGEventFlagMaskShift : kCGEventFlagMaskControl;
    uint64_t s = dry ? 0 : CGEventSourceFlagsState(kCGEventSourceStateCombinedSessionState), h = dry ? 0 : CGEventSourceFlagsState(kCGEventSourceStateHIDSystemState);
    return [NSString stringWithFormat:@"session %@ (flag %@), keyboard %@ (flag %@)", is_down(key) ? @"down" : @"up", s & mask ? @"on" : @"off",
            key_down(kCGEventSourceStateHIDSystemState, key) ? @"down" : @"up", h & mask ? @"on" : @"off"];
}

static atomic_bool told_locked;
typedef struct { bool there, on_console, login_done, mine, lock_key, told; } Signs;
static Signs signs(NSArray **names) {
    if (dry) { bool l = there(@"sim/locked"); return (Signs){true, !there(@"sim/switched"), true, true, l, l}; }
    NSDictionary *d = CFBridgingRelease(CGSessionCopyCurrentDictionary());
    if (names) *names = [d.allKeys sortedArrayUsingSelector:@selector(compare:)];  // the names of the signs, never what they say
    id u = d[(__bridge id)kCGSessionUserIDKey];
    return (Signs){d != nil, [d[(__bridge id)kCGSessionOnConsoleKey] boolValue], [d[(__bridge id)kCGSessionLoginDoneKey] boolValue], u && [u unsignedIntValue] == getuid(),
                   [d[@"CGSSessionScreenIsLocked"] boolValue], atomic_load(&told_locked)};
}
static bool may_be_seen(Signs s) { return s.there && s.on_console && s.login_done && s.mine && !s.lock_key && !s.told; }
/// For typing, both signs have to be there. One alone isn't enough.
static bool surely_locked(Signs s) { return s.there && s.on_console && s.mine && s.lock_key && s.told; }
static bool seen_now(void) { return may_be_seen(signs(NULL)); }
static NSString *signs_text(Signs s) {
    return s.there ? [NSString stringWithFormat:@"console %@, signed in %@, our person %@, lock key %@, told of a lock %@", yes(s.on_console), yes(s.login_done), yes(s.mine), yes(s.lock_key), yes(s.told)] : @"no dictionary";
}

static bool dark(void) { return dry ? there(@"sim/asleep") : CGDisplayIsAsleep(CGMainDisplayID()); }
static void make_dark(void) { if (dry) touch(@"sim/asleep"); else note(@"pmset displaysleepnow ended with %d", run(@[@"/usr/bin/pmset", @"displaysleepnow"])); }
static int wake_display(void) {
    if (dry) { gone(@"sim/asleep"); return 0; }
    IOPMAssertionID a = kIOPMNullAssertionID;
    int e = IOPMAssertionDeclareUserActivity(CFSTR("Blood Moon trial"), kIOPMUserActiveLocal, &a);
    if (a != kIOPMNullAssertionID) IOPMAssertionRelease(a);
    return e;
}
static double untouched(void) {
    if (dry) return 1000;
    double k = CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateHIDSystemState, kCGEventKeyDown), f = CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateHIDSystemState, kCGEventFlagsChanged);
    return fmin(k, f);
}
/// For the display: the mouse wakes it as well.
static double nobody_here(void) {
    double least = untouched();
    if (dry) return least;
    for (NSNumber *t in @[@(kCGEventMouseMoved), @(kCGEventLeftMouseDown), @(kCGEventLeftMouseDragged), @(kCGEventRightMouseDown), @(kCGEventOtherMouseDown), @(kCGEventScrollWheel)])
        least = fmin(least, CGEventSourceSecondsSinceLastEventType(kCGEventSourceStateHIDSystemState, t.unsignedIntValue));
    return least;
}

/// Reads a picture's brightness: whether it is all one tone, and a sum to compare it with the next. Nothing of it is kept.
static bool measure(CVPixelBufferRef b, bool *blank, uint64_t *sum) {
    if (CVPixelBufferLockBaseAddress(b, kCVPixelBufferLock_ReadOnly)) return false;
    const uint8_t *p = CVPixelBufferIsPlanar(b) ? CVPixelBufferGetBaseAddressOfPlane(b, 0) : NULL;
    size_t w = p ? CVPixelBufferGetWidthOfPlane(b, 0) : 0, h = p ? CVPixelBufferGetHeightOfPlane(b, 0) : 0, row = p ? CVPixelBufferGetBytesPerRowOfPlane(b, 0) : 0;
    uint8_t lo = 255, hi = 0; uint64_t n = 1469598103934665603ull;
    for (size_t y = 0; y < h; y++) for (size_t x = 0; x < w; x++) { uint8_t v = p[y * row + x]; if (v < lo) lo = v; if (v > hi) hi = v; n = (n ^ v) * 1099511628211ull; }
    CVPixelBufferUnlockBaseAddress(b, kCVPixelBufferLock_ReadOnly);
    *blank = hi - lo <= 4 || hi < lo; *sum = n;
    return p != NULL;
}

@interface Eye : NSObject <SCStreamOutput, SCStreamDelegate>
@end
@implementation Eye {
    SCStream *stream;
    int status[7], pictures, blanks, changes, over_code; size_t across, tall; uint64_t last; double since;
}
/// 0, or the system's error. Never called before the person has allowed it, so it never asks.
- (long)open {
    @synchronized (self) { memset(status, 0, sizeof status); pictures = blanks = changes = over_code = 0; since = ms(); }
    if (!can_see()) return -3801;
    if (dry) return 0;
    __block long err = -1; __block SCDisplay *d = nil;
    dispatch_semaphore_t s = dispatch_semaphore_create(0);
    [SCShareableContent getShareableContentWithCompletionHandler:^(SCShareableContent *c, NSError *e) {
        for (SCDisplay *one in c.displays) if (!d || one.displayID == CGMainDisplayID()) d = one;
        err = e ? e.code : d ? 0 : -2;
        dispatch_semaphore_signal(s);
    }];
    if (dispatch_semaphore_wait(s, dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC))) return -3;
    if (err) return err;
    SCStreamConfiguration *c = [SCStreamConfiguration new];
    c.width = 160; c.height = 100; c.pixelFormat = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange; c.showsCursor = NO; c.capturesAudio = NO; c.queueDepth = 4;
    c.minimumFrameInterval = CMTimeMake(1, 30);
    stream = [[SCStream alloc] initWithFilter:[[SCContentFilter alloc] initWithDisplay:d excludingWindows:@[]] configuration:c delegate:self];
    NSError *e = nil;
    if (![stream addStreamOutput:self type:SCStreamOutputTypeScreen sampleHandlerQueue:dispatch_queue_create("eye", 0) error:&e]) return e.code ?: -4;
    dispatch_semaphore_t started = dispatch_semaphore_create(0);
    [stream startCaptureWithCompletionHandler:^(NSError *e) { err = e.code; dispatch_semaphore_signal(started); }];
    if (dispatch_semaphore_wait(started, dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC))) return -5;
    return err;
}
- (void)close {
    if (!stream) return;
    dispatch_semaphore_t s = dispatch_semaphore_create(0);
    [stream stopCaptureWithCompletionHandler:^(NSError *e) { dispatch_semaphore_signal(s); }];
    dispatch_semaphore_wait(s, dispatch_time(DISPATCH_TIME_NOW, 3 * NSEC_PER_SEC));
    stream = nil;
}
- (void)stream:(SCStream *)s didStopWithError:(NSError *)e { @synchronized (self) { over_code = (int)e.code; } note(@"capture ended by itself, error %ld", (long)e.code); fact(@"capture_ended", @(e.code).stringValue); }
- (void)stream:(SCStream *)s didOutputSampleBuffer:(CMSampleBufferRef)b ofType:(SCStreamOutputType)t {
    NSArray *a = (__bridge NSArray *)CMSampleBufferGetSampleAttachmentsArray(b, false);
    id st = [a.firstObject objectForKey:SCStreamFrameInfoStatus];
    bool blank = false; uint64_t sum = 0;
    CVPixelBufferRef p = CMSampleBufferGetImageBuffer(b);
    bool got = p && measure(p, &blank, &sum);
    @synchronized (self) {
        int n = st ? [st intValue] : 6;
        status[n >= 0 && n < 6 ? n : 6]++;
        if (got) { pictures++; blanks += blank; changes += sum != last; last = sum; across = CVPixelBufferGetWidth(p); tall = CVPixelBufferGetHeight(p); }
    }
}
/// What came since the last time it was asked.
- (NSString *)count {
    @synchronized (self) {
        if (dry) { int n = (int)((ms() - since) / 100); if (dark() || !can_see()) status[2] = n; else status[0] = pictures = changes = n; across = 160; tall = 100; }
        NSString *s = [NSString stringWithFormat:@"%.1f s: %d pictures of %zux%zu, %d of them blank, %d unlike the one before; complete %d, idle %d, blank %d, suspended %d, started %d, stopped %d, unknown %d%@",
                       (ms() - since) / 1000, pictures, across, tall, blanks, changes, status[0], status[1], status[2], status[3], status[4], status[5], status[6], over_code ? [NSString stringWithFormat:@"; ended, error %d", over_code] : @""];
        memset(status, 0, sizeof status); pictures = blanks = changes = 0; since = ms();
        return s;
    }
}
@end

// ---- Keychain: one random number, in both kinds

static NSMutableDictionary *item(bool modern) {
    return [@{(id)kSecClass: (id)kSecClassGenericPassword, (id)kSecAttrService: ID, (id)kSecAttrAccount: modern ? @"modern" : @"login", (id)kSecUseDataProtectionKeychain: @(modern)} mutableCopy];
}
static void no_questions(void) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    SecKeychainSetUserInteractionAllowed(false);
#pragma clang diagnostic pop
}
static int put_item(bool modern, NSString *value) {
    SecItemDelete((__bridge CFDictionaryRef)item(modern));
    NSMutableDictionary *d = item(modern);
    d[(id)kSecValueData] = [value dataUsingEncoding:NSUTF8StringEncoding];
    return SecItemAdd((__bridge CFDictionaryRef)d, NULL);
}
static NSString *read_item(bool modern) {
    NSMutableDictionary *d = item(modern);
    d[(id)kSecReturnData] = @YES;
    CFTypeRef r = NULL;
    int e = SecItemCopyMatching((__bridge CFDictionaryRef)d, &r);
    NSData *v = CFBridgingRelease(r);
    if (e) return [NSString stringWithFormat:@"error %d", e];
    return [[[NSString alloc] initWithData:v encoding:NSUTF8StringEncoding] isEqual:get(@"item")] ? @"read" : @"another value";
}

// ---- What is down, and letting go of it

static pthread_mutex_t hand = PTHREAD_MUTEX_INITIALIZER;
static bool held[128], ending;
static int to_helper = -1, to_mate = -1;
/// False when the helper isn't there any more.
static bool tell(NSString *what) { return to_helper >= 0 && write(to_helper, what.UTF8String, what.length) == (ssize_t)what.length; }

static bool press(int key) {
    pthread_mutex_lock(&hand);
    bool ok = !ending && tell([NSString stringWithFormat:@"d%03d", key]);  // nobody presses without somebody who lets go
    if (ok) { held[key] = true; post(key, true); }
    pthread_mutex_unlock(&hand);
    return ok;
}
/// Lets go once, and says whether the key is up now.
static bool let_go(int key) {
    pthread_mutex_lock(&hand);
    post(key, false);
    usleep(120000);
    bool up = !is_down(key);
    if (up) { held[key] = false; tell([NSString stringWithFormat:@"u%03d", key]); }
    pthread_mutex_unlock(&hand);
    return up;
}
/// It is let go of once more later, whatever the state says now.
static void still_owed(int key) {
    pthread_mutex_lock(&hand);
    held[key] = true; tell([NSString stringWithFormat:@"d%03d", key]);
    pthread_mutex_unlock(&hand);
}
static bool let_go_of_all(double seconds) {
    double end = ms() + seconds * 1000;
    for (;;) {
        bool all = true;
        for (int k = 0; k < 128; k++) if (held[k] && !let_go(k)) all = false;
        if (all || ms() >= end) return all;
        usleep(250000);
    }
}
static void end_host(int code, NSString *why) {
    pthread_mutex_lock(&hand); bool twice = ending; ending = true; pthread_mutex_unlock(&hand);
    if (twice) { pause(); return; }
    bool all = let_go_of_all(2);
    note(@"the host ends with %d: %@. Everything let go of: %@", code, why, yes(all));
    exit(code);
}

// ---- The helper

static void helper(bool mate) {
    pid_t host = getppid();
    signal(SIGTERM, SIG_IGN); signal(SIGHUP, SIG_IGN); signal(SIGINT, SIG_IGN);
    if (!mate) { fact(@"helper_screen", yes(can_see())); fact(@"helper_keys", yes(can_type())); }
    note(@"here, process group %d, the host's is %d", getpgrp(), getpgid(host));
    NSString *round = @"";
    double latest = ms() + fmax(left(), 0) * 1000 + 8000;
    char m[5] = {0}; size_t have = 0;
    for (;;) {
        struct pollfd p = {0, POLLIN, 0};
        int r = poll(&p, 1, 200);
        if (r > 0) {
            ssize_t z = read(0, m + have, 4 - have);
            if (z <= 0) break;
            if ((have += z) < 4) continue;
            have = 0;
            int key = atoi(m + 1) % 128;
            if (m[0] == 'd') held[key] = true;
            if (m[0] == 'u') held[key] = false;
            if (m[0] == 'r') round = [NSString stringWithFormat:@"_%d", key];
            if (m[0] == 'f') latest = fmin(latest, ms() + 45000);
        }
        if (ms() > latest && getppid() == host) {
            note(@"the host is still here after the end of its time, and is killed");
            if (!mate) kill(host, SIGKILL);
            latest = INFINITY;
        }
    }
    bool any = false;
    for (int k = 0; k < 128; k++) any |= held[k];
    note(@"the host is gone, something is down: %@", yes(any));
    if (mate) { usleep(3000000); fact([NSString stringWithFormat:@"mate_outlived%@", round], @"yes"); return; }
    usleep(300000);
    fact([NSString stringWithFormat:@"helper_outlived%@", round], @"yes");
    if (!any) return;
    if (round.length) fact([NSString stringWithFormat:@"helper_found%@", round], is_down(SHIFT) ? @"down" : @"up");
    bool all = let_go_of_all(1);
    if (round.length) fact([NSString stringWithFormat:@"helper_let_go%@", round], all ? @"up" : @"still down");
    if (!all) { all = let_go_of_all(90); note(@"after trying on for up to 90 seconds: %@", all ? @"up" : @"still down"); }
    if (!all) { fact(@"stuck", @"yes"); say(@"A key may still be down: press and let go of the left Shift and the Control key once."); }
}
static int start_helper(NSString *as, bool own_group) {
    int p[2];
    if (pipe(p)) return -1;
    fcntl(p[1], F_SETFD, FD_CLOEXEC);
    pid_t c = begin(myself(as), p[0], own_group);
    close(p[0]);
    if (!c) { close(p[1]); return -1; }
    return p[1];
}

// ---- The host's steps. Each is begun once, also when launchd starts the host again in the middle of it

static volatile sig_atomic_t term;
static bool frozen;
static bool first_time(NSString *step) {
    if (over() || get([@"step_" stringByAppendingString:step])) return false;
    fact([@"step_" stringByAppendingString:step], @"begun");
    return true;
}

static void permission(NSString *what, int bit, bool (*now)(void), NSString *words) {
    if (now()) { if (!get([what stringByAppendingString:@"_first"])) fact([what stringByAppendingString:@"_first"], @"already there"); return; }
    if (!get([what stringByAppendingString:@"_first"])) {
        fact([what stringByAppendingString:@"_first"], @"missing");
        say(words);
        bool r = dry ? false : bit == 1 ? CGRequestScreenCaptureAccess() : CGRequestPostEventAccess();
        fact([what stringByAppendingString:@"_request_said"], yes(r));
        fact(@"pane", what);
    } else if (get([what stringByAppendingString:@"_new_process"])) {
        fact([what stringByAppendingString:@"_after_restart"], @"still missing");
        return;
    }
    __block double next = 0;
    bool fresh = until(240, ^bool { if (now()) return true; if (ms() < next) return false; next = ms() + 1000; int n = asked_anew(); return n >= 0 && (n & bit); });
    if (over()) return;
    if (!fresh) { fact([what stringByAppendingString:@"_given"], @"no"); return; }
    fact([what stringByAppendingString:@"_given"], @"yes");
    fact([what stringByAppendingString:@"_new_process"], yes(asked_anew() & bit));
    fact([what stringByAppendingString:@"_running_process"], yes(until(3, ^bool { return now(); })));
}

static void step_state(void) {
    if (!can_type() || !first_time(@"state")) return;
    for (int i = 0; i < 2; i++) {
        int k = i ? CONTROL : SHIFT;
        if (!press(k)) return;
        usleep(200000);
        NSString *d = where_down(k);
        if (!i) fact(@"state_seen", yes(is_down(k)));
        bool up = let_go(k);
        fact(i ? @"state_control" : @"state_shift", [NSString stringWithFormat:@"pressed: %@; let go: %@", d, where_down(k)]);
        if (!up) fact(@"state_stuck", @"yes");
        rest(0.5);
    }
}
static void step_kill(void) {
    if (!can_type() || !first_time(@"kill")) return;
    tell(@"r001"); if (to_mate >= 0) write(to_mate, "r001", 4);
    press(SHIFT);
    usleep(300000);
    fact(@"kill_before", where_down(SHIFT));
    int r = run(@[@"/bin/launchctl", @"kill", @"SIGKILL", job]);
    sleep(5);
    fact(@"kill_failed", @(r).stringValue);
    let_go_of_all(1);
}
static void darkness(Eye *eye, NSString *name) {
    fact([name stringByAppendingString:@"_before"], [eye count]);
    double t = ms();
    make_dark();
    bool slept = until(6, ^bool { return dark(); });
    fact([name stringByAppendingString:@"_slept"], slept ? [NSString stringWithFormat:@"yes, after %.0f ms", ms() - t] : @"no");
    rest(1); [eye count]; rest(4);
    fact([name stringByAppendingString:@"_while"], [eye count]);
    bool still = dark();
    int e = wake_display();
    t = ms();
    bool woke = until(8, ^bool { return !dark(); });
    fact([name stringByAppendingString:@"_woke"], !slept || !still ? @"not tried: it wasn't dark" : woke ? [NSString stringWithFormat:@"yes, after %.0f ms", ms() - t] : [NSString stringWithFormat:@"no, the call gave %d", e]);
    fact([name stringByAppendingString:@"_untouched"], yes(nobody_here() > 5));
    rest(3);
    fact([name stringByAppendingString:@"_after"], [eye count]);
}
static void step_dark(void) {
    if (!can_see() || !first_time(@"dark")) return;
    say(@"If a question about recording the screen appears, allow it.");
    Eye *eye = [Eye new];
    long e = [eye open];
    for (int i = 0; e && i < 8 && !over(); i++) { note(@"capture didn't open: %ld. Once more", e); [eye close]; rest(4); e = [eye open]; }  // a question may be waiting for the owner
    fact(@"capture_open", @(e).stringValue);
    if (e) { [eye close]; return; }
    say(@"The screen goes dark for a few seconds and comes back by itself. Don't touch anything.");
    rest(5);
    darkness(eye, @"dark");
    [eye close];
    bool locked = !seen_now();
    fact(@"dark_locked", yes(locked));
    if (locked) { say(@"The Mac has locked itself. Please unlock it."); until(120, ^bool { return seen_now(); }); }
}
static void step_away(void) {
    if (!first_time(@"away")) return;
    bool change = there(@"switch");
    Eye *eye = [Eye new];
    long e = [eye open];
    fact(@"away_open", @(e).stringValue);
    bool hold = can_type() && press(CONTROL);
    say(change ? @"NOW: choose Login Window in the menu with your account's name. Wait 40 seconds, then sign in again."
               : @"NOW LOCK THE MAC: Control+Command+Q. Then hands off. Look at the password field. The screen goes dark once and comes back.\nAfter it came back (or after 40 seconds), empty the password field with Delete, and unlock.");
    [eye count];
    if (!until(150, ^bool { return !seen_now(); })) {
        fact(@"away", @"no"); let_go_of_all(2); [eye close]; return;
    }
    double t0 = ms();
    fact(@"away", @"yes");
    fact(@"away_signs_first", signs_text(signs(NULL)));
    [eye count];
    rest(3);
    NSArray *names = nil;
    Signs s = signs(&names);
    fact(@"away_signs", signs_text(s));
    note(@"names of the signs now: %@", [names componentsJoinedByString:@" "]);
    if (hold) fact(@"away_held", where_down(CONTROL));
    fact(@"away_pictures", [eye count]);
    if (hold) { bool up = let_go(CONTROL); fact(@"away_let_go", up ? @"up" : @"still down"); still_owed(CONTROL); }
    [eye close];
    e = [eye open];
    fact(@"away_open_again", @(e).stringValue);
    rest(2);
    fact(@"away_pictures_again", [eye count]);
    int typed = 0, seen = 0;
    double last = 0;
    for (int i = 0; i < 3 && can_type(); i++) {
        // Nobody may be typing a password: no key of a finger for 3 seconds, and none since our own last one.
        double quiet = untouched();
        if (!surely_locked(signs(NULL)) || (last ? quiet < (ms() - last) / 1000 - 0.05 : quiet < 3)) { note(@"no x: not surely locked, or a finger is typing"); break; }
        if (!press(LETTER_X)) break;
        usleep(60000);
        seen += is_down(LETTER_X);
        let_go(LETTER_X);
        last = ms(); typed++;
        rest(1);
    }
    fact(@"away_x", @(typed).stringValue);
    fact(@"away_x_in_state", @(seen).stringValue);
    fact(@"away_x_pictures", [eye count]);
    if (!change && !seen_now()) darkness(eye, @"away_dark");
    note(@"the steps under the lock took %.0f s", (ms() - t0) / 1000);
    bool back = until(180, ^bool { return seen_now(); });
    fact(@"back", yes(back));
    fact(@"back_signs", signs_text(signs(NULL)));
    if (hold) { fact(@"back_held", where_down(CONTROL)); fact(@"back_let_go", let_go_of_all(3) ? @"up" : @"still down"); }
    [eye count]; rest(2);
    fact(@"back_pictures", [eye count]);
    [eye close];
}
static void step_revoke(void) {
    if (!can_type() || !seen_now() || !first_time(@"revoke")) return;
    say(@"Now TURN OFF the switch of Bloodmoon Trial in the settings that open (Accessibility, or Device Control and Data Access).\nShift is held down meanwhile: use no shortcuts. If your password isn't taken, press the left Shift key once.");
    fact(@"pane", @"keys");
    rest(2);
    if (!press(SHIFT)) return;
    usleep(300000);
    fact(@"revoke_before", where_down(SHIFT));
    __block double next = 0; __block bool finger = false;
    bool (^touched)(void) = ^bool { if (!dry && key_down(kCGEventSourceStateHIDSystemState, SHIFT)) finger = true; return finger; };
    bool off = until(120, ^bool { touched(); if (!can_type()) return true; if (ms() < next) return false; next = ms() + 1000; int n = asked_anew(); return n >= 0 && !(n & 2); });
    if (!off) { fact(@"revoked", @"no"); let_go_of_all(3); return; }
    fact(@"revoked", @"yes");
    fact(@"revoke_running_process", yes(until(3, ^bool { return !can_type(); })));
    fact(@"revoke_state", where_down(SHIFT));
    fact(@"revoke_finger", yes(finger));
    fact(@"revoke_let_go_without", let_go(SHIFT) ? @"up" : @"still down");
    still_owed(SHIFT);
    say(@"Good. Now TURN IT ON again.");
    next = 0;
    bool on = until(120, ^bool { touched(); if (ms() < next) return false; next = ms() + 1000; int n = asked_anew(); return n >= 0 && (n & 2); });
    fact(@"given_back", yes(on));
    fact(@"given_finger", yes(finger));
    if (on) {
        fact(@"given_running_process", yes(until(3, ^bool { return can_type(); })));
        fact(@"given_state", where_down(SHIFT));
        fact(@"given_let_go", let_go(SHIFT) ? @"up" : @"still down");
    }
    let_go_of_all(2);
    if (held[SHIFT]) say(@"Press and let go of the left Shift key once, please.");
}
static void step_freeze(void) {
    if (!first_time(@"freeze")) return;
    tell(@"r002"); if (to_mate >= 0) write(to_mate, "r002", 4);
    if (can_type()) press(SHIFT);
    frozen = true;
    tell(@"f000");
    fact(@"finished", @"yes");  // mac_trial.sh now takes the host away from launchd
    for (;;) pause();
}

static void *watch(void *none) {
    bool was_dark = false; NSString *was = @"";
    for (;;) @autoreleasepool {
        usleep(50000);
        NSString *s = signs_text(signs(NULL));
        if (![s isEqual:was]) { note(@"signs: %@", s); was = s; }
        if (dark() != was_dark) { was_dark = !was_dark; note(@"the display is %@", was_dark ? @"asleep" : @"awake"); }
        if (frozen) continue;  // plays a host that hangs. The helper ends it
        if (term) { fact(@"told_to_end", @"SIGTERM"); end_host(there(@"stop") ? 0 : AGAIN, @"SIGTERM"); }
        if (over()) { fact(@"finished", @"early"); end_host(0, there(@"stop") ? @"stopped" : @"time is over"); }
    }
    return NULL;
}
static void *steps(void *none) {
    @autoreleasepool {
        permission(@"screen", 1, can_see, @"Allow Bloodmoon Trial to record the screen: answer the question, and switch it on in the settings.\nIf macOS offers \"Quit & Reopen\", take it. If it isn't in the list, press + and take the app that is shown in the Finder.");
        permission(@"keys", 2, can_type, @"Allow Bloodmoon Trial to press keys: switch it on under Accessibility, or Device Control and Data Access.\nFrom macOS 27.3 on: System & App Protection Override, \"Bypass System Protections\". If it isn't in the list, press +.");
        if (!over() && !get(@"restarted")) { fact(@"restarted", [NSString stringWithFormat:@"%.3f", wall()]); end_host(AGAIN, @"a new process after the permissions"); }
        if (!get(@"restart_took")) {
            fact(@"restart_took", [NSString stringWithFormat:@"%.1f s", wall() - get(@"restarted").doubleValue]);
            fact(@"restart_screen", yes(can_see())); fact(@"restart_keys", yes(can_type()));
        }
        step_state();
        step_kill();
        step_dark();
        step_away();
        step_revoke();
        step_freeze();
    }
    return NULL;
}
static void on_term(int s) { term = 1; }
static int host(void) {
    signal(SIGTERM, on_term); signal(SIGINT, on_term); signal(SIGHUP, on_term); signal(SIGPIPE, SIG_IGN);
    if (over() || get(@"finished")) return 0;  // also at each later sign-in, if it wasn't removed
    int starts = get(@"starts").intValue + 1;
    if (starts > 12) return 0;
    fact(@"starts", @(starts).stringValue);
    NSOperatingSystemVersion v = NSProcessInfo.processInfo.operatingSystemVersion;
    fact(@"macos", [NSString stringWithFormat:@"%ld.%ld.%ld", (long)v.majorVersion, (long)v.minorVersion, (long)v.patchVersion]);
    fact(@"host", [NSString stringWithFormat:@"screen %@, keys %@, parent %d, process group %@", yes(can_see()), yes(can_type()), getppid(), getpgrp() == getpid() ? @"its own" : @"another's"]);
    if (starts == 1) {
        no_questions();
        fact(@"item_login", dry ? @"read" : read_item(false));
        fact(@"item_modern", dry ? @"read" : read_item(true));
        NSArray *names = nil; signs(&names);
        note(@"names of the signs, unlocked: %@", [names componentsJoinedByString:@" "]);
    }
    to_helper = start_helper(@"helper", true);
    to_mate = start_helper(@"mate", false);
    NSDistributedNotificationCenter *c = NSDistributedNotificationCenter.defaultCenter;
    if (!dry) {
        [c addObserverForName:@"com.apple.screenIsLocked" object:nil queue:nil usingBlock:^(NSNotification *n) { atomic_store(&told_locked, true); note(@"told: locked"); }];
        [c addObserverForName:@"com.apple.screenIsUnlocked" object:nil queue:nil usingBlock:^(NSNotification *n) { atomic_store(&told_locked, false); note(@"told: unlocked"); }];
        NSNotificationCenter *w = NSWorkspace.sharedWorkspace.notificationCenter;
        [w addObserverForName:NSWorkspaceSessionDidResignActiveNotification object:nil queue:nil usingBlock:^(NSNotification *n) { note(@"told: the session isn't in front any more"); }];
        [w addObserverForName:NSWorkspaceSessionDidBecomeActiveNotification object:nil queue:nil usingBlock:^(NSNotification *n) { note(@"told: the session is in front again"); }];
    }
    pthread_t a, b;
    pthread_create(&a, NULL, watch, NULL);
    pthread_create(&b, NULL, steps, NULL);
    for (;;) CFRunLoopRunInMode(kCFRunLoopDefaultMode, 3600, false), usleep(10000);
}

// ---- The person's side

static int window_or_off(bool on) {
    fact(on ? @"window" : @"window_after", [NSString stringWithFormat:@"screen %@, keys %@", yes(can_see()), yes(can_type())]);
    if (dry) return 0;
    SMAppService *s = [SMAppService agentServiceWithPlistName:PLIST];
    NSError *e = nil;
    if (on) {
        NSString *v = NSUUID.UUID.UUIDString;
        fact(@"item", v);
        no_questions();
        fact(@"item_login_put", @(put_item(false, v)).stringValue);
        fact(@"item_modern_put", @(put_item(true, v)).stringValue);
        bool ok = [s registerAndReturnError:&e];
        fact(@"register", ok ? @"yes" : [NSString stringWithFormat:@"no, error %ld", (long)e.code]);
        if (s.status == SMAppServiceStatusRequiresApproval) { say(@"Switch on Bloodmoon Trial under General, Login Items."); fact(@"pane", @"login"); }
    } else {
        double t = ms();
        bool ok = [s unregisterAndReturnError:&e];
        fact(@"unregister", [NSString stringWithFormat:@"%@, after %.1f s", ok ? @"yes" : [NSString stringWithFormat:@"no, error %ld", (long)e.code], (ms() - t) / 1000]);
        no_questions();
        for (int m = 0; m < 2; m++) SecItemDelete((__bridge CFDictionaryRef)item(m));
    }
    fact(on ? @"agent_status" : @"agent_status_after", @(s.status).stringValue);
    return 0;
}

// ---- The report: facts in, text out

static NSString *report(NSDictionary<NSString *, NSString *> *f) {
    NSMutableString *o = [NSMutableString string];
    NSString *(^g)(NSString *) = ^NSString *(NSString *k) { return f[k] ?: @"(not reached)"; };
    bool (^is)(NSString *, NSString *) = ^bool(NSString *k, NSString *v) { return [f[k] isEqual:v]; };
    int (^pictures)(NSString *) = ^int(NSString *k) { NSRange r = [f[k] rangeOfString:@": "]; return r.location == NSNotFound ? 0 : [f[k] substringFromIndex:NSMaxRange(r)].intValue; };
    int (^blanks)(NSString *) = ^int(NSString *k) { NSRange r = [f[k] rangeOfString:@", "]; return r.location == NSNotFound ? 0 : [f[k] substringFromIndex:NSMaxRange(r)].intValue; };
    void (^line)(NSString *, NSString *) = ^(NSString *what, NSString *k) { [o appendFormat:@"    %@: %@\n", what, g(k)]; };
    NSString *never = @"NOT ANSWERED, the step wasn't reached", *blind = @"NOT ANSWERED, the session's state doesn't show our keys";
    bool shift_shown = is(@"state_seen", @"yes"), control_shown = [f[@"state_control"] hasPrefix:@"pressed: session down"];  // else "up" says nothing
    [o appendFormat:@"macOS %@. Came to its end: %@\n\n", g(@"macos"), g(@"finished")];

    int seen = pictures(@"away_pictures") + pictures(@"away_pictures_again");
    bool away = is(@"away", @"yes");
    [o appendFormat:@"0.2 What does capture give while the Mac is locked?\n  ANSWER: %@\n", !away || !f[@"away_pictures_again"] ? never : !seen ? @"no pictures" : seen <= blanks(@"away_pictures") + blanks(@"away_pictures_again") ? @"blank pictures only" : @"PICTURES. Whether they show the lock screen: see \"unlike the one before\" when x was typed"];
    line(@"stream from before the lock", @"away_pictures"); line(@"stream opened under the lock, 0 is good", @"away_open_again"); line(@"its pictures", @"away_pictures_again");
    line(@"while x was typed", @"away_x_pictures"); line(@"after unlocking", @"back_pictures");
    NSString *dots = f[@"own_dots"];
    [o appendFormat:@"0.2 Do keys arrive on the lock screen?\n  ANSWER: %@\n", !away ? never : f[@"away_x"].intValue == 0 ? @"NOT ANSWERED, no x was typed" : [dots isEqual:@"y"] ? @"YES, the owner saw dots" : [dots isEqual:@"n"] ? @"NO, the owner saw no dots" : @"NOT ANSWERED, the owner didn't see"];
    line(@"x typed", @"away_x"); line(@"of them down in the session's state", @"away_x_in_state");
    [o appendFormat:@"0.2 A key that is held while it locks\n  ANSWER: %@\n", !f[@"away_held"] ? never : !control_shown ? blind : [f[@"away_held"] hasPrefix:@"session up"] ? @"the lock itself lets go of it" : is(@"away_let_go", @"up") ? @"stays down, and a release under the lock works" : is(@"back_let_go", @"up") ? @"stays down, and only a release after unlocking works" : @"stays down, and no release was seen to work"];
    line(@"under the lock", @"away_held"); line(@"after the release there", @"away_let_go"); line(@"after unlocking", @"back_held");
    [o appendFormat:@"0.2 The signs of section 9\n  ANSWER: %@\n", !away ? never : [f[@"away_signs"] containsString:@"lock key yes, told of a lock yes"] ? @"both signs of a lock came" : [f[@"away_signs"] containsString:@"console no"] ? @"the session isn't on the console" : @"ONLY SOME, see below"];
    line(@"first", @"away_signs_first"); line(@"3 seconds later", @"away_signs"); line(@"back", @"back_signs");

    [o appendFormat:@"\n0.3 For whom do the permissions count when launchd starts the bundle's own program?\n  ANSWER: %@\n", !f[@"restart_screen"] ? never : is(@"restart_screen", @"yes") && is(@"restart_keys", @"yes") ? @"for the host, after the owner's yes" : @"NOT for the host, or the owner didn't give them"];
    line(@"window before", @"window"); line(@"window after", @"window_after"); line(@"host at its last start", @"host");
    line(@"screen: a yes counts for the running process", @"screen_running_process"); line(@"keys: a yes counts for the running process", @"keys_running_process");
    line(@"launchd started the host again after code 75, after", @"restart_took"); line(@"macOS ended the host by itself", @"told_to_end");
    line(@"entries under Screen Recording, says the owner", @"own_screen_entries"); line(@"entries for pressing keys, says the owner", @"own_keys_entries"); line(@"had to be added with +", @"own_plus");
    [o appendFormat:@"0.3 Does the helper have them too?\n  ANSWER: %@\n", !f[@"restart_screen"] ? never : [NSString stringWithFormat:@"screen %@, keys %@", g(@"helper_screen"), g(@"helper_keys")]];
    NSString *(^outlived)(NSString *) = ^NSString *(NSString *n) { return [f[[@"helper_outlived_" stringByAppendingString:n]] isEqual:@"yes"] ? [NSString stringWithFormat:@"yes, and the key was then %@", !shift_shown ? @"let go of, but the state doesn't show our keys" : g([@"helper_let_go_" stringByAppendingString:n])] : @"NO"; };
    [o appendFormat:@"0.3 Does the helper outlive a host that launchd kills?\n  ANSWER: after a kill: %@. After unregistering a host that hangs: %@\n", f[@"step_kill"] ? (f[@"kill_failed"] ? @"NOT ANSWERED, launchd didn't kill" : outlived(@"1")) : never, f[@"step_freeze"] ? outlived(@"2") : never];
    [o appendFormat:@"    without a process group of its own: after a kill %@, after unregistering %@\n", !f[@"step_kill"] || f[@"kill_failed"] ? @"(not reached)" : f[@"mate_outlived_1"] ?: @"no", !f[@"step_freeze"] ? @"(not reached)" : f[@"mate_outlived_2"] ?: @"no"];
    line(@"unregistering", @"unregister");
    [o appendFormat:@"0.3 Can the agent read the window's Keychain item?\n  ANSWER: login Keychain: %@. Data protection Keychain: %@\n", g(@"item_login"), is(@"item_modern_put", @"-34018") ? @"NOT ANSWERED, our signature may not use it (-34018): it needs a provisioning profile" : g(@"item_modern")];
    line(@"written by the window, 0 is good: login", @"item_login_put"); line(@"data protection", @"item_modern_put");

    [o appendFormat:@"\n0.5 Does the session's state see our keys at all?\n  ANSWER: %@\n", f[@"state_seen"] ?: never];
    line(@"left Shift", @"state_shift"); line(@"right Control", @"state_control");
    bool r = is(@"revoked", @"yes");
    [o appendFormat:@"0.5 The permission is taken away while Shift is down: what stays down?\n  ANSWER: %@\n", !r ? never : !shift_shown ? blind : [f[@"revoke_state"] hasPrefix:@"session up"] ? (is(@"revoke_finger", @"yes") ? @"NOT ANSWERED, a finger pressed Shift" : @"nothing, macOS lets go of it") : is(@"revoke_let_go_without", @"up") ? @"it stays down, but a release without the permission works" : @"SHIFT STAYS DOWN, and without the permission it can't be let go of"];
    line(@"then", @"revoke_state"); line(@"after a release without the permission", @"revoke_let_go_without");
    [o appendFormat:@"0.5 What does CGPreflightPostEventAccess say in the running process?\n  ANSWER: %@\n", !r ? never : is(@"revoke_running_process", @"yes") ? @"it notices that the permission is gone" : @"IT STILL SAYS YES, only a new process notices"];
    line(@"and notices that it is back", @"given_running_process");
    [o appendFormat:@"0.5 Does a release help when it is given back?\n  ANSWER: %@\n", !is(@"given_back", @"yes") ? never : !shift_shown ? blind : is(@"given_finger", @"yes") ? @"NOT ANSWERED, a finger pressed Shift" : [f[@"given_state"] hasPrefix:@"session up"] ? @"not needed, it was up already" : is(@"given_let_go", @"up") ? @"yes" : @"NO"];
    line(@"before that release", @"given_state"); line(@"after it", @"given_let_go");

    for (NSArray *c in @[@[@"dark", @"unlocked, no password wanted yet"], @[@"away_dark", @"locked, a password is wanted"]]) {
        NSString *n = c[0], *(^k)(NSString *) = ^NSString *(NSString *e) { return [n stringByAppendingString:e]; };
        [o appendFormat:@"\n0.6 The display sleeps, %@\n  ANSWER: the call turns it on: %@%@\n", c[1], f[k(@"_woke")] ?: never, is(k(@"_untouched"), @"no") ? @" (but somebody touched the keyboard or the mouse)" : @""];
        line(@"went to sleep", k(@"_slept")); line(@"capture while dark", k(@"_while")); line(@"capture afterwards", k(@"_after"));
    }
    line(@"the dark locked the Mac by itself", @"dark_locked");
    [o appendString:@"\nNot answered by this sitting: macOS 15, 26 and 27.3, and another person's session (docs/design-time/MAC-TRIAL.md says how to get at them).\n"];
    return o;
}

// ---- Without a permission

static int failed;
static void want(bool ok, NSString *what) { printf("%s  %s\n", ok ? "ok    " : "FAILED", what.UTF8String); failed += !ok; }
static CVPixelBufferRef tone(int step) {
    CVPixelBufferRef b = NULL;
    CVPixelBufferCreate(NULL, 160, 100, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, NULL, &b);
    CVPixelBufferLockBaseAddress(b, 0);
    uint8_t *p = CVPixelBufferGetBaseAddressOfPlane(b, 0);
    for (size_t y = 0; y < 100; y++) for (size_t x = 0; x < 160; x++) p[y * CVPixelBufferGetBytesPerRowOfPlane(b, 0) + x] = 16 + step * (x / 16);
    CVPixelBufferUnlockBaseAddress(b, 0);
    return b;
}
static int selftest(void) {
    bool blank; uint64_t a, b;
    want(measure(tone(0), &blank, &a) && blank, @"a picture of one tone is blank");
    want(measure(tone(9), &blank, &b) && !blank && a != b, @"a picture with something on it isn't, and is unlike the first");
    Signs open = {true, true, true, true, false, false}, s = open;
    want(may_be_seen(open) && !surely_locked(open), @"an open session is seen, and no x is typed into it");
    s.lock_key = true; want(!may_be_seen(s) && !surely_locked(s), @"one sign of a lock: not seen, and no x either");
    s.told = true; want(surely_locked(s), @"both signs: locked");
    s.on_console = false; want(!surely_locked(s), @"no x when another session is in front");
    want(key_event(0, true) == NULL && key_event(36, true) == NULL && key_event(51, true) == NULL, @"another key than the three isn't made");
    CGEventRef e = key_event(SHIFT, true), u = key_event(SHIFT, false);
    want(e && CGEventGetType(e) == kCGEventFlagsChanged && (CGEventGetFlags(e) & kCGEventFlagMaskShift), @"Shift is made as a change of the flags");
    want(u && !(CGEventGetFlags(u) & kCGEventFlagMaskShift), @"letting go of it has no flag");
    printf("        the signs as this session hears them: %s\n", signs_text(signs(NULL)).UTF8String);
    no_questions();
    int m = put_item(true, @"x");
    if (!m) SecItemDelete((__bridge CFDictionaryRef)item(true));
    printf("        an item in the data protection Keychain with this signature: %d\n", m);
    return failed != 0;
}

int main(int argc, char **argv) {
    @autoreleasepool {
        role = argc > 1 ? @(argv[1]) : @"";
        dir = argc > 2 ? @(argv[2]) : [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/bloodmoon-trial"];
        job = argc > 3 ? @(argv[3]) : [NSString stringWithFormat:@"gui/%d/%@.host", getuid(), ID];
        dry = argc > 4 && !strcmp(argv[4], "dry");
        if ([role isEqual:@"selftest"]) return selftest();
        if ([role isEqual:@"report"]) { printf("%s", report(read_facts(in_dir(@"facts.txt"))).UTF8String); return 0; }
        if (!there(@"deadline")) return 0;  // only mac_trial.sh start makes it
        if ([role isEqual:@"ask"]) return 64 + can_see() + 2 * can_type();
        if ([role isEqual:@"host"]) return host();
        if ([role isEqual:@"helper"] || [role isEqual:@"mate"]) { helper([role isEqual:@"mate"]); return 0; }
        if ([role isEqual:@"window"] || [role isEqual:@"off"]) {
            bool on = [role isEqual:@"window"];
            NSApplication *app = NSApplication.sharedApplication;  // no window: `open` waits for a program that says hello
            app.activationPolicy = NSApplicationActivationPolicyProhibited;
            dispatch_async(dispatch_get_global_queue(0, 0), ^{ exit(window_or_off(on)); });
            [app run];
        }
    }
    return 2;
}
