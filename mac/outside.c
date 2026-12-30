// Programs run beside the app, pages fetched from the web, files dropped on a window and folders watched.
#include <CoreServices/CoreServices.h>
#include <errno.h>
#include <fcntl.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <spawn.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <unistd.h>
typedef unsigned long word;
void *objc_getClass(const char *);
void *sel_registerName(const char *);
void objc_msgSend(void);
#define SEND(type, ...) ((type(*)(__VA_ARGS__))objc_msgSend)
#define SEL_(name) sel_registerName(name)
static void *text(const char *s) { return SEND(void *, void *, void *, const char *)(objc_getClass("NSString"), SEL_("stringWithUTF8String:"), s); }
static void tell(void *target, const char *method, void *value) {
    SEND(void, void *, void *, void *, void *, signed char)(target, SEL_("performSelectorOnMainThread:withObject:waitUntilDone:"), SEL_(method), value, 0);
}

// Splits text at \x01 into a list that ends with 0. The pieces live in `copy`.
static char **parts(char *copy) {
    size_t n = 2;
    for (char *p = copy; *p; p++) n += *p == 1;
    char **out = calloc(n, sizeof *out);
    size_t k = 0;
    for (char *p = copy; out && *copy && p;) {
        out[k++] = p;
        p = strchr(p, 1);
        if (p) *p++ = 0;
    }
    return out;
}
// Starts a program with its output and errors on one pipe. The process in the high half and the pipe in the low half, or 0.
word bl_start(const char *line, const char *environment, word apart) {
    int ends[2];
    if (pipe(ends) != 0) return 0;
    fcntl(ends[0], F_SETFD, FD_CLOEXEC);
    char *a = strdup(line), *e = strdup(environment);
    char **args = parts(a), **env = parts(e);
    posix_spawn_file_actions_t to;
    posix_spawnattr_t how;
    posix_spawn_file_actions_init(&to);
    posix_spawnattr_init(&how);
    posix_spawn_file_actions_addopen(&to, 0, "/dev/null", O_RDONLY, 0);
    posix_spawn_file_actions_adddup2(&to, ends[1], 1);
    posix_spawn_file_actions_adddup2(&to, ends[1], 2);
    // A group of its own, so that stopping it stops what it started.
    posix_spawnattr_setflags(&how, POSIX_SPAWN_CLOEXEC_DEFAULT | (apart ? POSIX_SPAWN_SETSID : POSIX_SPAWN_SETPGROUP));
    pid_t pid = 0;
    int bad = args && env && args[0] ? posix_spawn(&pid, args[0], &to, &how, args, env) : EINVAL;
    posix_spawn_file_actions_destroy(&to);
    posix_spawnattr_destroy(&how);
    close(ends[1]);
    free(a), free(e), free(args), free(env);
    if (bad) { close(ends[0]); return 0; }
    return ((word)pid << 32) | (unsigned)ends[0];
}
// What it printed next, waiting at most `ms`. 0 at the end, empty when time ran out. Zero bytes become \x02.
// Letters cut in half by the pipe wait in `left` for the rest.
char *bl_hear(word run, int ms, char *left) {
    int fd = (int)(run & 0xffffffff);
    struct pollfd p = {fd, POLLIN, 0};
    int r;
    do r = poll(&p, 1, ms); while (r < 0 && errno == EINTR);
    if (r == 0) return strdup("");
    size_t kept = left[0], room = 65536;
    char *out = malloc(room + 8);
    if (!out) return 0;
    memcpy(out, left + 1, kept);
    ssize_t n;
    do n = read(fd, out + kept, room); while (n < 0 && errno == EINTR);
    if (n <= 0) { free(out); return 0; }
    size_t all = kept + (size_t)n, cut = all;
    for (size_t i = 0; i < all; i++) if (!out[i]) out[i] = 2;
    for (size_t back = 1; back <= 3 && back <= all; back++) {
        unsigned char b = (unsigned char)out[all - back];
        if ((b & 0xc0) == 0x80) continue;
        size_t want = b >= 0xf0 ? 4 : b >= 0xe0 ? 3 : b >= 0xc0 ? 2 : 1;
        if (want > back) cut = all - back;
        break;
    }
    left[0] = (char)(all - cut);
    memcpy(left + 1, out + cut, all - cut);
    out[cut] = 0;
    return out;
}
char *bl_left(void) { return calloc(8, 1); }
static void stop(pid_t pid, int with) { if (killpg(pid, with) != 0) kill(pid, with); }
// Waits for it to end, stopping it first when asked to. Its exit code, or -1 when it was stopped.
int bl_end(word run, word now) {
    pid_t pid = (pid_t)(run >> 32);
    int state = 0;
    if (now) stop(pid, SIGTERM);
    close((int)(run & 0xffffffff));
    for (int i = 0; now && i < 40; i++) {
        if (waitpid(pid, &state, WNOHANG) == pid) return -1;
        usleep(50000);
    }
    if (now) stop(pid, SIGKILL);
    while (waitpid(pid, &state, 0) < 0) if (errno != EINTR) return -1;
    return WIFEXITED(state) ? WEXITSTATUS(state) : -1;
}
// One package command at a time, and the wish to stop the one that is running.
static pthread_mutex_t turn = PTHREAD_MUTEX_INITIALIZER;
static volatile word stopping;
void bl_take_turn(void) { pthread_mutex_lock(&turn); }
void bl_give_turn(void) { pthread_mutex_unlock(&turn); }
void bl_set_stopping(word on) { stopping = on; }
word bl_stopping(void) { return stopping; }
// The run of the media tools that may go on.
static volatile word reel;
void bl_set_reel(word n) { reel = n; }
word bl_reel(void) { return reel; }
// The wallpaper page's search that may go on.
static volatile word wall;
void bl_set_wall(word n) { wall = n; }
word bl_wall(void) { return wall; }
// Something worked out once and kept.
static char *kept;
void bl_keep(const char *s) { free(kept); kept = strdup(s); }
const char *bl_kept(void) { return kept ? kept : ""; }

// A page from the web as text, following at most five redirects to addresses the app allows, and giving up on answers that
// are too long. With `checked` 2 only the same site may answer, and it comes as Base64. Nothing is kept between fetches, and
// no cookies or passwords are sent. The status goes in `status`.
_Bool bl_allows(const char *url);
struct fetch { dispatch_semaphore_t done; char *data; size_t used, most; long status; int hops, checked, bad; };
static char tag;
void *objc_autoreleasePoolPush(void);
void objc_autoreleasePoolPop(void *);
void objc_setAssociatedObject(void *, const void *, void *, word);
void *objc_getAssociatedObject(void *, const void *);
void *objc_allocateClassPair(void *, const char *, word);
void objc_registerClassPair(void *);
signed char class_addMethod(void *, void *, void (*)(void), const char *);
static struct fetch *of(void *self) { return objc_getAssociatedObject(self, &tag); }
static long code(void *response) {
    signed char web = SEND(signed char, void *, void *, void *)(response, SEL_("isKindOfClass:"), objc_getClass("NSHTTPURLResponse"));
    return web ? SEND(long, void *, void *)(response, SEL_("statusCode")) : 0;
}
static void answered(void *self, void *cmd, void *session, void *task, void *response, void (^go)(long)) {
    struct fetch *f = of(self);
    f->status = code(response);
    long long size = SEND(long long, void *, void *)(response, SEL_("expectedContentLength"));
    if (f->status < 200 || f->status >= 300 || size > (long long)f->most) f->bad = 1;
    go(!f->bad);
}
static void arrived(void *self, void *cmd, void *session, void *task, void *data) {
    struct fetch *f = of(self);
    word n = SEND(word, void *, void *)(data, SEL_("length"));
    char *more = f->bad || n > f->most - f->used ? 0 : realloc(f->data, f->used + n + 1);
    if (!more) {
        f->bad = 1;
        SEND(void, void *, void *)(task, SEL_("cancel"));
        return;
    }
    f->data = more;
    memcpy(more + f->used, SEND(const void *, void *, void *)(data, SEL_("bytes")), n);
    f->used += n;
    more[f->used] = 0;
}
// Whether two addresses are on the same site: the same scheme, host and port.
static word port(void *url) {
    void *p = SEND(void *, void *, void *)(url, SEL_("port"));
    if (p) return SEND(word, void *, void *)(p, SEL_("unsignedIntegerValue"));
    void *s = SEND(void *, void *, void *)(url, SEL_("scheme"));
    return s && SEND(long, void *, void *, void *)(s, SEL_("caseInsensitiveCompare:"), text("https")) == 0 ? 443 : 80;
}
static int same_site(void *a, void *b) {
    if (!a || !b || port(a) != port(b)) return 0;
    const char *parts[] = {"scheme", "host"};
    for (int i = 0; i < 2; i++) {
        void *x = SEND(void *, void *, void *)(a, SEL_(parts[i])), *y = SEND(void *, void *, void *)(b, SEL_(parts[i]));
        if (!x || !y || SEND(long, void *, void *, void *)(x, SEL_("caseInsensitiveCompare:"), y) != 0) return 0;
    }
    return 1;
}
static void moved(void *self, void *cmd, void *session, void *task, void *response, void *request, void (^go)(void *)) {
    struct fetch *f = of(self);
    void *url = SEND(void *, void *, void *)(request, SEL_("URL"));
    void *words = SEND(void *, void *, void *)(url, SEL_("absoluteString"));
    const char *s = words ? SEND(const char *, void *, void *)(words, SEL_("UTF8String")) : 0;
    if (++f->hops > 5 || !s || (f->checked == 1 && !bl_allows(s)) || (f->checked == 2 && !same_site(SEND(void *, void *, void *)(response, SEL_("URL")), url))) { f->bad = 1; go(0); return; }
    go(SEND(void *, void *, void *, void *)(objc_getClass("NSURLRequest"), SEL_("requestWithURL:"), url));
}
static void over(void *self, void *cmd, void *session, void *task, void *error) {
    struct fetch *f = of(self);
    if (error) f->bad = 1;
    dispatch_semaphore_signal(f->done);
}
char *bl_fetch(const char *address, const char *agent, double wait, double most_time, word most, word checked, long *status) {
    void *c = objc_getClass("BLFetch");
    if (!c) {
        c = objc_allocateClassPair(objc_getClass("NSObject"), "BLFetch", 0);
        if (c) {
            class_addMethod(c, SEL_("URLSession:dataTask:didReceiveResponse:completionHandler:"), (void (*)(void))answered, "v@:@@@@?");
            class_addMethod(c, SEL_("URLSession:dataTask:didReceiveData:"), (void (*)(void))arrived, "v@:@@@");
            class_addMethod(c, SEL_("URLSession:task:willPerformHTTPRedirection:newRequest:completionHandler:"), (void (*)(void))moved, "v@:@@@@@?");
            class_addMethod(c, SEL_("URLSession:task:didCompleteWithError:"), (void (*)(void))over, "v@:@@@");
            objc_registerClassPair(c);
        } else c = objc_getClass("BLFetch");
    }
    struct fetch f = {dispatch_semaphore_create(0), 0, 0, most, 0, 0, (int)checked, 0};
    void *url = SEND(void *, void *, void *, void *)(objc_getClass("NSURL"), SEL_("URLWithString:"), text(address));
    void *self = SEND(void *, void *, void *)(SEND(void *, void *, void *)(c, SEL_("alloc")), SEL_("init"));
    void *how = SEND(void *, void *, void *)(objc_getClass("NSURLSessionConfiguration"), SEL_("ephemeralSessionConfiguration"));
    if (!url || !self || !how) return 0;
    objc_setAssociatedObject(self, &tag, &f, 0);
    SEND(void, void *, void *, double)(how, SEL_("setTimeoutIntervalForRequest:"), wait);
    SEND(void, void *, void *, double)(how, SEL_("setTimeoutIntervalForResource:"), most_time);
    SEND(void, void *, void *, void *)(how, SEL_("setURLCredentialStorage:"), 0);
    SEND(void, void *, void *, void *)(how, SEL_("setHTTPCookieStorage:"), 0);
    SEND(void, void *, void *, signed char)(how, SEL_("setHTTPShouldSetCookies:"), 0);
    SEND(void, void *, void *, word)(how, SEL_("setRequestCachePolicy:"), 1);
    if (agent[0]) SEND(void, void *, void *, void *)(how, SEL_("setHTTPAdditionalHeaders:"), SEND(void *, void *, void *, void *, void *)(objc_getClass("NSDictionary"), SEL_("dictionaryWithObject:forKey:"), text(agent), text("User-Agent")));
    void *session = SEND(void *, void *, void *, void *, void *, void *)(objc_getClass("NSURLSession"), SEL_("sessionWithConfiguration:delegate:delegateQueue:"), how, self, 0);
    SEND(void, void *, void *)(SEND(void *, void *, void *, void *)(session, SEL_("dataTaskWithURL:"), url), SEL_("resume"));
    SEND(void, void *, void *)(session, SEL_("finishTasksAndInvalidate"));
    dispatch_semaphore_wait(f.done, DISPATCH_TIME_FOREVER);
    dispatch_release(f.done);
    SEND(void, void *, void *)(self, SEL_("release"));
    *status = f.status;
    if (f.bad) { free(f.data); return 0; }
    // A picture has to cross as text.
    if (checked == 2) {
        void *d = SEND(void *, void *, void *, const void *, word)(objc_getClass("NSData"), SEL_("dataWithBytes:length:"), f.data, f.used);
        free(f.data);
        return strdup(SEND(const char *, void *, void *)(SEND(void *, void *, void *, word)(d, SEL_("base64EncodedStringWithOptions:"), 0), SEL_("UTF8String")));
    }
    return f.data ? f.data : strdup("");
}

// Several pages at once, six at a time. `start` gives back a number for `end`, which waits.
struct page { dispatch_semaphore_t done; char *address, *agent, *data; long status; };
word bl_fetch_start(const char *address, const char *agent, double wait, double most_time, word most, word checked) {
    static dispatch_semaphore_t room;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ room = dispatch_semaphore_create(6); });
    struct page *p = calloc(1, sizeof *p);
    if (!p) return 0;
    p->done = dispatch_semaphore_create(0);
    p->address = strdup(address);
    p->agent = strdup(agent);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        dispatch_semaphore_wait(room, DISPATCH_TIME_FOREVER);
        void *pool = objc_autoreleasePoolPush();
        p->data = bl_fetch(p->address, p->agent, wait, most_time, most, checked, &p->status);
        objc_autoreleasePoolPop(pool);
        dispatch_semaphore_signal(room);
        dispatch_semaphore_signal(p->done);
    });
    return (word)p;
}
char *bl_fetch_end(word page, long *status) {
    struct page *p = (struct page *)page;
    dispatch_semaphore_wait(p->done, DISPATCH_TIME_FOREVER);
    dispatch_release(p->done);
    char *data = p->data;
    *status = p->status;
    free(p->address);
    free(p->agent);
    free(p);
    return data;
}

// Apps leaving the Applications folders for the Trash. `renamed:` of the target gets "path\x01file\x01order", or nothing when
// macOS lost track.
static FSEventStreamRef stream;
static void happened(ConstFSEventStreamRef s, void *target, size_t n, void *paths, const FSEventStreamEventFlags *flags, const FSEventStreamEventId *ids) {
    CFArrayRef all = paths;
    for (size_t i = 0; i < n; i++) if (flags[i] & (kFSEventStreamEventFlagMustScanSubDirs | kFSEventStreamEventFlagUserDropped | kFSEventStreamEventFlagKernelDropped | kFSEventStreamEventFlagEventIdsWrapped)) {
        tell(target, "renamed:", text(""));
        return;
    }
    FSEventStreamEventFlags want = kFSEventStreamEventFlagItemRenamed | kFSEventStreamEventFlagItemIsDir;
    for (size_t i = 0; i < n; i++) if ((flags[i] & want) == want) {
        CFDictionaryRef d = CFArrayGetValueAtIndex(all, (CFIndex)i);
        CFStringRef path = CFDictionaryGetValue(d, kFSEventStreamEventExtendedDataPathKey);
        CFNumberRef file = CFDictionaryGetValue(d, kFSEventStreamEventExtendedFileIDKey);
        long long id = 0;
        char at[4200];
        if (!path || !file || !CFNumberGetValue(file, kCFNumberLongLongType, &id) || !CFStringGetCString(path, at, 4096, kCFStringEncodingUTF8)) continue;
        snprintf(at + strlen(at), 64, "\x01%lld\x01%llu", id, (unsigned long long)ids[i]);
        tell(target, "renamed:", text(at));
    }
}
word bl_watch_folders(void *target, void *folders) {
    if (stream) {
        FSEventStreamStop(stream);
        FSEventStreamInvalidate(stream);
        FSEventStreamRelease(stream);
        stream = 0;
    }
    if (!folders) return 0;
    FSEventStreamContext c = {0, target, 0, 0, 0};
    stream = FSEventStreamCreate(0, happened, &c, folders, kFSEventStreamEventIdSinceNow, 0.15, kFSEventStreamCreateFlagFileEvents | kFSEventStreamCreateFlagUseCFTypes | kFSEventStreamCreateFlagUseExtendedData);
    if (!stream) return 0;
    FSEventStreamSetDispatchQueue(stream, dispatch_get_main_queue());
    if (FSEventStreamStart(stream)) return 1;
    bl_watch_folders(target, 0);
    return 0;
}

// Files dragged onto a window: `command:` of the target gets "drop|" and their paths, with \n between.
static word over_window(void *self, void *cmd, void *info) { return 1; }
static signed char dropped(void *self, void *cmd, void *info) {
    void *board = SEND(void *, void *, void *)(info, SEL_("draggingPasteboard"));
    void *kinds = SEND(void *, void *, void *, void *)(objc_getClass("NSArray"), SEL_("arrayWithObject:"), objc_getClass("NSURL"));
    void *urls = SEND(void *, void *, void *, void *, void *)(board, SEL_("readObjectsForClasses:options:"), kinds, 0);
    word n = SEND(word, void *, void *)(urls, SEL_("count"));
    void *line = SEND(void *, void *, void *, void *)(objc_getClass("NSMutableString"), SEL_("stringWithString:"), text("drop|"));
    int some = 0;
    for (word i = 0; i < n; i++) {
        void *p = SEND(void *, void *, void *)(SEND(void *, void *, void *, word)(urls, SEL_("objectAtIndex:"), i), SEL_("path"));
        if (!p) continue;
        if (some++) SEND(void, void *, void *, void *)(line, SEL_("appendString:"), text("\n"));
        SEND(void, void *, void *, void *)(line, SEL_("appendString:"), p);
    }
    if (!some) return 0;
    tell(objc_getAssociatedObject(self, &tag), "command:", line);
    return 1;
}
void bl_take_drops(void *window, void *target) {
    void *c = objc_getClass("BLDrops");
    if (!c) {
        c = objc_allocateClassPair(objc_getClass("NSObject"), "BLDrops", 0);
        class_addMethod(c, SEL_("draggingEntered:"), (void (*)(void))over_window, "Q@:@");
        class_addMethod(c, SEL_("draggingUpdated:"), (void (*)(void))over_window, "Q@:@");
        class_addMethod(c, SEL_("performDragOperation:"), (void (*)(void))dropped, "c@:@");
        objc_registerClassPair(c);
    }
    void *d = SEND(void *, void *, void *)(SEND(void *, void *, void *)(c, SEL_("alloc")), SEL_("init"));
    objc_setAssociatedObject(d, &tag, target, 0);
    SEND(void, void *, void *, void *)(window, SEL_("setDelegate:"), d);
    void *kinds = SEND(void *, void *, void *, void *)(objc_getClass("NSArray"), SEL_("arrayWithObject:"), text("public.file-url"));
    SEND(void, void *, void *, void *)(window, SEL_("registerForDraggedTypes:"), kinds);
}

#include <pwd.h>
// The shell this account logs in with.
const char *bl_login_shell(void) {
    struct passwd *p = getpwuid(getuid());
    return p && p->pw_shell ? p->pw_shell : "";
}
// The same address, as text.
const char *bl_as_text(const char *p) { return p; }

#include <sys/stat.h>
#include <fts.h>
// Every picture under a folder, with \x01 between. Hidden files, links and what is inside packages are left alone. Ends early
// when another search has started.
void *bl_pictures(const char *folder, word turn) {
    static const char *kinds[] = {"heic", "jpg", "jpeg", "png", "tif", "tiff", "gif", "bmp", "webp"};
    void *out = SEND(void *, void *, void *)(objc_getClass("NSMutableString"), SEL_("string"));
    char *paths[] = {(char *)folder, 0};
    FTS *f = fts_open(paths, FTS_PHYSICAL | FTS_COMFOLLOW | FTS_NOCHDIR, 0);
    if (!f) return out;
    void *finder = SEND(void *, void *, void *)(objc_getClass("NSWorkspace"), SEL_("sharedWorkspace"));
    for (FTSENT *e; (e = fts_read(f));) {
        if (bl_wall() != turn) { fts_close(f); return 0; }
        if (e->fts_level < 1 || e->fts_info == FTS_DP) continue;
        const char *dot = strrchr(e->fts_name, '.');
        if (e->fts_name[0] == '.' || (e->fts_statp && e->fts_statp->st_flags & UF_HIDDEN) || (e->fts_info == FTS_D && dot && SEND(signed char, void *, void *, void *)(finder, SEL_("isFilePackageAtPath:"), text(e->fts_path)))) {
            fts_set(f, e, FTS_SKIP);
            continue;
        }
        if (e->fts_info != FTS_F || !dot) continue;
        for (int i = 0; i < 9; i++) if (!strcasecmp(dot + 1, kinds[i])) {
            SEND(void, void *, void *, void *)(out, SEL_("appendString:"), text(e->fts_path));
            SEND(void, void *, void *, void *)(out, SEL_("appendString:"), text("\x01"));
            break;
        }
    }
    fts_close(f);
    return out;
}

#include <sys/mount.h>
#include <sys/fsgetpath.h>
#include <sys/param.h>
// Where the disk of `near` keeps a file now, by its number: its path, "-" when it is gone, "?" when the disk can't say because it
// has no such numbers, "" when it isn't known.
void *bl_whereabouts(const char *near, word id, word has) {
    struct statfs v;
    if (statfs(near, &v) != 0) return text("");
    char path[MAXPATHLEN] = "";
    if (fsgetpath(path, sizeof path, &v.f_fsid, has ? id : 0) >= 0) return text(has ? path : "");
    return text(errno == ENOENT && has ? "-" : errno == ENOTSUP ? "?" : "");
}
// Whether this is a plain file, not a link, with this number.
word bl_plain_file(const char *path, word id) {
    struct stat s;
    return lstat(path, &s) == 0 && S_ISREG(s.st_mode) && s.st_ino == id;
}

// A promised file: `bl_keep_promise` copies it while the sender's hands are still off it, and `command:` hears where it is.
void *bl_keep_promise(void *url, const char *folder, const char *store);
void bl_receive(void *receiver, const char *folder, const char *store, void *target, const char *command) {
    static void *queue;
    if (!queue) {
        queue = SEND(void *, void *, void *)(SEND(void *, void *, void *)(objc_getClass("NSOperationQueue"), SEL_("alloc")), SEL_("init"));
        SEND(void, void *, void *, long)(queue, SEL_("setMaxConcurrentOperationCount:"), 1);
        SEND(void, void *, void *, long)(queue, SEL_("setQualityOfService:"), 17);
    }
    char *f = strdup(folder), *s = strdup(store), *c = strdup(command);
    void *to = SEND(void *, void *, void *, void *, signed char)(objc_getClass("NSURL"), SEL_("fileURLWithPath:isDirectory:"), text(folder), 1);
    void *none = SEND(void *, void *, void *)(objc_getClass("NSDictionary"), SEL_("dictionary"));
    // Called once for each file, so the words stay for good.
    SEND(void, void *, void *, void *, void *, void *, void *)(receiver, SEL_("receivePromisedFilesAtDestination:options:operationQueue:reader:"), to, none, queue, (void *)^(void *url, void *bad) {
        void *line = SEND(void *, void *, void *, void *)(objc_getClass("NSMutableString"), SEL_("stringWithString:"), text(c));
        void *at = bad ? 0 : bl_keep_promise(url, f, s);
        if (at) SEND(void, void *, void *, void *)(line, SEL_("appendString:"), at);
        tell(target, "command:", line);
    });
}
// What a clipboard item holds for a type, if its app answers in time. At most two apps are waited for at once.
void *bl_data_soon(void *item, void *type, double seconds) {
    static dispatch_semaphore_t room;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ room = dispatch_semaphore_create(2); });
    if (seconds <= 0 || dispatch_semaphore_wait(room, DISPATCH_TIME_NOW)) return 0;
    struct got { void *data; dispatch_semaphore_t done; int users; pthread_mutex_t lock; } *g = calloc(1, sizeof *g);
    g->done = dispatch_semaphore_create(0);
    g->users = 2;
    pthread_mutex_init(&g->lock, 0);
    SEND(void *, void *, void *)(item, SEL_("retain"));
    SEND(void *, void *, void *)(type, SEL_("retain"));
    void (^leave)(void) = ^{
        pthread_mutex_lock(&g->lock);
        int left = --g->users;
        pthread_mutex_unlock(&g->lock);
        if (left) return;
        if (g->data) SEND(void, void *, void *)(g->data, SEL_("release"));
        dispatch_release(g->done);
        pthread_mutex_destroy(&g->lock);
        free(g);
    };
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
        void *pool = objc_autoreleasePoolPush();
        g->data = SEND(void *, void *, void *)(SEND(void *, void *, void *, void *)(item, SEL_("dataForType:"), type), SEL_("retain"));
        SEND(void, void *, void *)(item, SEL_("release"));
        SEND(void, void *, void *)(type, SEL_("release"));
        objc_autoreleasePoolPop(pool);
        dispatch_semaphore_signal(room);
        dispatch_semaphore_signal(g->done);
        leave();
    });
    void *data = 0;
    if (!dispatch_semaphore_wait(g->done, dispatch_time(DISPATCH_TIME_NOW, (long long)(seconds * 1e9))) && g->data) data = SEND(void *, void *, void *)(SEND(void *, void *, void *)(g->data, SEL_("retain")), SEL_("autorelease"));
    leave();
    return data;
}

// Only this queue replaces or removes the history. Drain it on clear and on quit.
static dispatch_queue_t clips(void) {
    static dispatch_queue_t queue;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ queue = dispatch_queue_create("Bloodissant.clipboard", DISPATCH_QUEUE_SERIAL); });
    return queue;
}
void bl_finish_clips(void) { dispatch_sync(clips(), ^{}); }

static const char history[] = "ClipboardHistory", pending[] = ".ClipboardHistory.new";
static void replace_clips(const char *folder, const char *s) {
    if (*s && mkdir(folder, 0700) && errno != EEXIST) return;
    int dir = open(folder, O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (dir < 0) return;
    unlinkat(dir, pending, 0);
    if (!*s) unlinkat(dir, history, 0);
    else if (!fchmod(dir, 0700)) {
        int fd = openat(dir, pending, O_WRONLY | O_CREAT | O_EXCL | O_CLOEXEC, 0600);
        if (fd >= 0) {
            size_t left = strlen(s);
            while (left) {
                ssize_t n = write(fd, s, left);
                if (n < 0 && errno == EINTR) continue;
                if (n <= 0) break;
                left -= n;
                s += n;
            }
            if (close(fd) || left || renameat(dir, pending, dir, history)) unlinkat(dir, pending, 0);
        }
    }
    close(dir);
}
void bl_save_clips(const char *folder, const char *s) {
    char *path = strdup(folder), *copy = strdup(s);
    dispatch_async(clips(), ^{
        if (path && copy) replace_clips(path, copy);
        free(path), free(copy);
    });
}

// Read at most the checked size, even if the file changes underneath us.
char *bl_read_clips(const char *folder, word cap) {
    int dir = open(folder, O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (dir < 0) return NULL;
    int fd = openat(dir, history, O_RDONLY | O_NONBLOCK | O_NOFOLLOW | O_CLOEXEC);
    close(dir);
    if (fd < 0) return NULL;
    struct stat st;
    char *s = NULL;
    if (!fstat(fd, &st) && S_ISREG(st.st_mode) && st.st_size > 0 && (word)st.st_size <= cap) {
        size_t size = st.st_size;
        s = malloc(size + 1);
        if (s && (read(fd, s, size) != (ssize_t)size || memchr(s, 0, size))) {
            free(s);
            s = NULL;
        }
        if (s) s[size] = 0;
    }
    close(fd);
    return s;
}

// The logs Claude Code and Codex keep of their sessions, changed since a time: "size\tpath\n" each.
struct words { char *p; size_t n, room; };
static void add(struct words *w, const char *s, size_t n) {
    if (w->n + n + 1 > w->room) {
        size_t room = (w->n + n + 1) * 2;
        char *p = realloc(w->p, room);
        if (!p) return;
        w->p = p;
        w->room = room;
    }
    memcpy(w->p + w->n, s, n);
    w->n += n;
    w->p[w->n] = 0;
}
char *bl_logs(const char *root, double since) {
    struct words out = {0};
    add(&out, "", 0);
    char *paths[] = {(char *)root, 0};
    FTS *f = fts_open(paths, FTS_PHYSICAL | FTS_COMFOLLOW | FTS_NOCHDIR, 0);
    if (!f) return out.p;
    for (FTSENT *e; (e = fts_read(f));) {
        if (e->fts_info != FTS_F || e->fts_namelen < 7 || strcmp(e->fts_name + e->fts_namelen - 6, ".jsonl") || strpbrk(e->fts_path, "\n\t")) continue;
        if ((double)e->fts_statp->st_mtime < since) continue;
        char size[32];
        add(&out, size, (size_t)snprintf(size, sizeof size, "%lld\t", (long long)e->fts_statp->st_size));
        add(&out, e->fts_path, e->fts_pathlen);
        add(&out, "\n", 1);
    }
    fts_close(f);
    return out.p;
}
static int has(const char *s, size_t n, const char *what) { return memmem(s, n, what, strlen(what)) != 0; }
// Whole lines from an offset on that say something about a turn; `next` is where to go on. A quote inside someone's words has a
// backslash before it, so these patterns only find what the tools themselves wrote. Long ones are cut down to what counts.
char *bl_log_lines(const char *path, word from, word codex, long *next) {
    struct words out = {0};
    add(&out, "", 0);
    *next = (long)from;
    int fd = open(path, O_RDONLY | O_CLOEXEC);
    if (fd < 0) return out.p;
    enum { STEP = 4 << 20, LONG = 16384 };
    size_t room = STEP, used = 0;
    char *b = malloc(room);
    off_t at = (off_t)from;
    while (b) {
        if (used == room) {
            char *more = room < (256u << 20) ? realloc(b, room * 2) : 0;
            if (!more) break;
            b = more;
            room *= 2;
        }
        ssize_t n = pread(fd, b + used, room - used, at + (off_t)used);
        if (n <= 0) break;
        used += (size_t)n;
        char *s = b, *end = b + used, *e;
        while ((e = memchr(s, '\n', (size_t)(end - s)))) {
            size_t len = (size_t)(e - s), top = len < 700 ? len : 700;
            if (codex) {
                if (has(s, top, "\"token_usage_record\"") || has(s, top, "\"turn_context\"") || has(s, top, "\"token_count\"") || has(s, top, "\"task_started\"") || has(s, top, "\"task_complete\"") || has(s, top, "\"turn_aborted\"") || has(s, top, "\"thread_settings_applied\"") || has(s, top, "\"session_meta\"")) add(&out, s, len + 1);
            } else if (has(s, len, "\"type\":\"assistant\"") && has(s, len, "\"usage\":")) add(&out, s, len + 1);
            else if (has(s, len, "\"type\":\"user\"") && !has(s, len, "\"isMeta\":true") && !has(s, len, "\"isCompactSummary\":true")) {
                if (len <= LONG) add(&out, s, len + 1);
                else if (!has(s, len, "\"isSidechain\":true")) {
                    const char *stamp = 0, *key = "\"timestamp\":\"";
                    for (const char *p = s; (p = memmem(p, (size_t)(e - p), key, strlen(key))); p++) stamp = p + strlen(key);
                    if (stamp && e - stamp > 24) {
                        char line[160];
                        add(&out, line, (size_t)snprintf(line, sizeof line, "{\"type\":\"user\",\"long\":%s,\"timestamp\":\"%.24s\"}\n", has(s, len, "\"tool_use_id\":") ? "true" : "false", stamp));
                    }
                }
            }
            s = e + 1;
        }
        size_t done = (size_t)(s - b);
        at += (off_t)done;
        used -= done;
        memmove(b, s, used);
    }
    free(b);
    close(fd);
    *next = (long)at;
    return out.p;
}
