// Calls a function found with dlsym, which Blood can't do itself. Every argument is a plain integer or pointer.
typedef unsigned long word;
word bl_call(word (*f)(word, word, word, word, word, word), word a, word b, word c, word d, word e, word g) { return f(a, b, c, d, e, g); }

// CoreAudio wants a pointer to the value; Blood passes the value.
struct address { unsigned selector, scope, element; };
int AudioObjectSetPropertyData(unsigned object, const struct address *at, unsigned qualifier_size, const void *qualifier, unsigned size, const void *data);
int bl_set_word(unsigned object, const struct address *at, unsigned qualifier_size, const void *qualifier, unsigned size, unsigned v) { return AudioObjectSetPropertyData(object, at, qualifier_size, qualifier, size, &v); }
int bl_set_level(unsigned object, const struct address *at, unsigned qualifier_size, const void *qualifier, unsigned size, float v) { return AudioObjectSetPropertyData(object, at, qualifier_size, qualifier, size, &v); }

// A block that hands its argument to `method` of `target` on the main thread.
void *_Block_copy(const void *);
void bl_forward(void *target, void *method, void *value);
void *bl_block(void *target, void *method) { return _Block_copy((const void *)^(void *value) { bl_forward(target, method, value); }); }
void *sel_registerName(const char *);
void objc_msgSend(void);
void bl_forward(void *target, void *method, void *value) {
    ((void (*)(void *, void *, void *, void *, signed char))objc_msgSend)(target, sel_registerName("performSelectorOnMainThread:withObject:waitUntilDone:"), method, value, 0);
}

// The address of the trackpad callback, which is registered through a function found with dlsym.
int bl_touch(word device, word data, int count, double time, int frame, word user);
word bl_touch_address(void) { return (word)bl_touch; }

// Display brightness goes through functions found with dlsym that take a float. -1 when the display has none.
int bl_set_brightness(int (*f)(unsigned, float), unsigned display, float level) { return f(display, level); }
float bl_brightness(int (*f)(unsigned, float *), unsigned display) { float v = -1; return f(display, &v) == 0 ? v : -1; }

// A system shortcut's key in the low half and its modifiers in the high half. 0 when it has none.
word bl_symbolic(int (*f)(int, unsigned *, unsigned *, unsigned *), int id) {
    unsigned options = 0, key = 0, mods = 0;
    return f(id, &options, &key, &mods) == 0 && key != 0 ? ((word)mods << 32) | key : 0;
}

// When the Mac started, in seconds since 1970.
int sysctlbyname(const char *, void *, word *, void *, word);
word bl_boot(void) {
    struct { long seconds; int rest; } t = {0, 0};
    word size = sizeof t;
    return sysctlbyname("kern.boottime", &t, &size, 0, 0) == 0 ? (word)t.seconds : 0;
}

// Methods AppKit asks for an answer.
typedef signed char yes_no;
static yes_no yes(void *self, void *cmd) { return 1; }
void *bl_yes_address(void) { return (void *)yes; }
_Bool bl_takes_key(void *self, void *cmd, void *event);
void *bl_takes_key_address(void) { return (void *)bl_takes_key; }
_Bool bl_field_key(void *self, void *cmd, void *field, void *view, void *what);
void *bl_field_key_address(void) { return (void *)bl_field_key; }
void bl_pressed(void *self, void *cmd, void *event);
void *bl_pressed_address(void) { return (void *)bl_pressed; }

void bl_note_key(void *self, void *cmd, void *event);
void *bl_note_key_address(void) { return (void *)bl_note_key; }
void bl_note_put(void *self, void *cmd, void *what, word at, word len);
void *bl_note_put_address(void) { return (void *)bl_note_put; }
void bl_note_link(void *self, void *cmd, void *link, word at);
void *bl_note_link_address(void) { return (void *)bl_note_link; }
_Bool bl_note_window_key(void *self, void *cmd, void *event);
void *bl_note_window_key_address(void) { return (void *)bl_note_window_key; }

// For macOS calls that insist on being given a block to run afterwards.
void *bl_no_block(void) { return (void *)^{}; }

// Files: what is at a path, and how much room it takes. Folders are read many entries at a time, several folders at once.
#include <dirent.h>
#include <dispatch/dispatch.h>
#include <errno.h>
#include <fcntl.h>
#include <stdlib.h>
#include <string.h>
#include <sys/attr.h>
#include <sys/stat.h>
#include <sys/vnode.h>
#include <sys/xattr.h>
#include <unistd.h>
static volatile word turn; // A new search ends the one before it.
void bl_set_turn(word n) { turn = n; }
word bl_turn(void) { return turn; }

// 0 inode, 1 disk, 2 kind (0 nothing, 1 file, 2 folder, 3 link, 4 other, 5 can't tell), 3 made, 4 changed.
word bl_file(const char *path, word what) {
    struct stat s;
    if (!path) return what == 2 ? 5 : 0;
    if (lstat(path, &s) != 0) return what == 2 ? (errno == ENOENT ? 0 : 5) : 0;
    switch (what) {
        case 0: return s.st_ino;
        case 1: return (word)s.st_dev;
        case 2: return S_ISREG(s.st_mode) ? 1 : S_ISDIR(s.st_mode) ? 2 : S_ISLNK(s.st_mode) ? 3 : 4;
        case 3: return (word)s.st_birthtimespec.tv_sec;
        default: return (word)s.st_mtimespec.tv_sec;
    }
}
// The first eight bytes of a file's extra attribute; `size` is how long all of it is. 0 when it has none.
word bl_extra(const char *path, const char *name, word *size) {
    char all[4096];
    long n = path ? getxattr(path, name, all, sizeof all, 0, XATTR_NOFOLLOW) : -1;
    *size = n > 0 ? (word)n : 0;
    word v = 0;
    if (n >= 8) memcpy(&v, all, 8);
    // A property list's `true` is the byte 9 right after its eight byte heading, and a number 1 is 0x10 0x01.
    if (n >= 10 && memcmp(all, "bplist00", 8) == 0) return all[8] == 9 || (all[8] == 0x10 && all[9] == 1);
    return v;
}

struct name { struct name *next; char text[]; };
static word room_in(int dir, int depth, word started) {
    struct attrlist want = { ATTR_BIT_MAP_COUNT, 0, ATTR_CMN_RETURNED_ATTRS | ATTR_CMN_NAME | ATTR_CMN_ERROR | ATTR_CMN_OBJTYPE, 0, 0, ATTR_FILE_ALLOCSIZE, 0 };
    enum { ROOM = 65536 };
    char *all = malloc(ROOM);
    struct name *folders = 0;
    word total = 0, count = 0;
    int n;
    while (all && started == turn && (n = getattrlistbulk(dir, &want, all, ROOM, 0)) > 0) {
        char *entry = all;
        for (int i = 0; i < n; i++, entry += *(unsigned *)entry) {
            char *p = entry + 4;
            attribute_set_t has;
            memcpy(&has, p, sizeof has);
            p += sizeof has;
            if (has.commonattr & ATTR_CMN_ERROR) { p += 4; continue; }
            attrreference_t at;
            memcpy(&at, p, sizeof at);
            char *text = p + at.attr_dataoffset;
            p += sizeof at;
            fsobj_type_t type;
            memcpy(&type, p, sizeof type);
            p += sizeof type;
            if (type == VDIR) {
                struct name *f = malloc(sizeof *f + strlen(text) + 1);
                if (!f) continue;
                strcpy(f->text, text);
                f->next = folders;
                folders = f;
                count++;
            } else if (type != VLNK && (has.fileattr & ATTR_FILE_ALLOCSIZE)) {
                off_t size;
                memcpy(&size, p, sizeof size);
                total += (word)size;
            }
        }
    }
    free(all);
    if (!count) return total;
    struct name **list = malloc(count * sizeof *list);
    if (!list) return total;
    word k = 0;
    for (struct name *f = folders; f; f = f->next) list[k++] = f;
    __block word inside = 0;
    void (^one)(size_t) = ^(size_t i) {
        int fd = started == turn ? openat(dir, list[i]->text, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC) : -1;
        if (fd >= 0) {
            word r = room_in(fd, depth + 1, started);
            close(fd);
            __atomic_fetch_add(&inside, r, __ATOMIC_RELAXED);
        }
        free(list[i]);
    };
    if (depth < 3 && count > 1) dispatch_apply(count, DISPATCH_APPLY_AUTO, one); else for (word i = 0; i < count; i++) one(i);
    free(list);
    return total + inside;
}
// Room taken on disk by a file, or by everything in a folder. Links count for nothing.
word bl_room(const char *path) {
    if (!path) return 0;
    struct stat s;
    if (lstat(path, &s) != 0 || S_ISLNK(s.st_mode)) return 0;
    if (!S_ISDIR(s.st_mode)) return (word)s.st_blocks * 512;
    int fd = open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC);
    if (fd < 0) return 0;
    word r = room_in(fd, 0, turn);
    close(fd);
    return r;
}

// Shows a notification, asking for leave the first time. macOS wants blocks for both answers.
void *objc_getClass(const char *);
void bl_ask_notify(void *center) {
    ((void (*)(void *, void *, unsigned long, void *))objc_msgSend)(center, sel_registerName("requestAuthorizationWithOptions:completionHandler:"), 6, (void *)^(signed char yes, void *error) {});
}
void bl_notify(void *center, void *request) {
    ((void (*)(void *, void *, void *, void *))objc_msgSend)(center, sel_registerName("addNotificationRequest:withCompletionHandler:"), request, (void *)^(void *error) {});
}

// Programs an app carries: extensions, services and login items. Takes and returns paths, one per line, app by app. Big
// apps hold most of the folders, so the work is shared out by folder and not by app.
#include <pthread.h>
struct bag { pthread_mutex_t lock; char *out; size_t used, room; int left; };
static void put(struct bag *b, const char *path, size_t n) {
    pthread_mutex_lock(&b->lock);
    if (b->left > 0 && b->used + n + 2 > b->room) {
        char *more = realloc(b->out, (b->room + n) * 2 + 2);
        if (more) { b->out = more; b->room = (b->room + n) * 2 + 2; }
    }
    if (b->left > 0 && b->used + n + 2 <= b->room) {
        memcpy(b->out + b->used, path, n);
        b->out[b->used + n] = '\n';
        b->used += n + 1;
        b->out[b->used] = 0;
        b->left--;
    }
    pthread_mutex_unlock(&b->lock);
}
// Takes over `path`.
static void inside(char *path, int depth, struct bag *b, dispatch_group_t all, dispatch_queue_t on) {
    int fd = b->left > 0 ? open(path, O_RDONLY | O_DIRECTORY | O_NOFOLLOW | O_CLOEXEC) : -1;
    DIR *d = fd >= 0 ? fdopendir(fd) : 0;
    if (!d && fd >= 0) close(fd);
    size_t a = strlen(path);
    for (struct dirent *e; d && (e = readdir(d));) {
        if (e->d_type != DT_DIR || e->d_name[0] == '.') continue;
        const char *dot = strrchr(e->d_name, '.');
        // Translations and the headers apps are built from hold no programs of this app's.
        if (dot && (!strcmp(dot, ".lproj") || !strcmp(dot, ".sdk"))) continue;
        size_t n = a + 1 + strlen(e->d_name);
        char *next = malloc(n + 1);
        if (!next) break;
        memcpy(next, path, a);
        next[a] = '/';
        strcpy(next + a + 1, e->d_name);
        if (dot && (!strcasecmp(dot, ".appex") || !strcasecmp(dot, ".xpc") || (!strcasecmp(dot, ".app") && strstr(next, "/Contents/Library/LoginItems/")))) put(b, next, n);
        if (depth >= 24) free(next); else if (depth < 6) dispatch_group_async(all, on, ^{ inside(next, depth + 1, b, all, on); }); else inside(next, depth + 1, b, all, on);
    }
    if (d) closedir(d);
    free(path);
}
char *bl_inside(const char *apps) {
    size_t count = 0, k = 0, size = 1;
    for (const char *p = apps; p && *p; p++) if (*p == '\n') count++;
    char *list = strdup(apps ? apps : "");
    struct bag *bags = calloc(count + 1, sizeof *bags);
    dispatch_group_t all = dispatch_group_create();
    dispatch_queue_t on = dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0);
    for (char *save = 0, *p = list ? strtok_r(list, "\n", &save) : 0; p && bags && k <= count; p = strtok_r(0, "\n", &save)) {
        struct bag *b = &bags[k++];
        pthread_mutex_init(&b->lock, 0);
        b->left = 256;
        char *path = strdup(p);
        if (path) dispatch_group_async(all, on, ^{ inside(path, 0, b, all, on); });
    }
    dispatch_group_wait(all, DISPATCH_TIME_FOREVER);
    dispatch_release(all);
    for (size_t i = 0; i < k; i++) size += bags[i].used;
    char *out = calloc(size, 1), *at = out;
    for (size_t i = 0; i < k; i++) {
        if (at && bags[i].out) at = stpcpy(at, bags[i].out);
        free(bags[i].out);
        pthread_mutex_destroy(&bags[i].lock);
    }
    free(bags);
    free(list);
    return out;
}
// This account's own folder for caches (1) or for short lived files (0).
const char *bl_own(word caches) {
    static char at[2][1024];
    word k = caches != 0;
    if (!at[k][0]) confstr(caches ? _CS_DARWIN_USER_CACHE_DIR : _CS_DARWIN_USER_TEMP_DIR, at[k], sizeof at[k]);
    return at[k];
}
// Whether no part of this path is a link.
word bl_straight(const char *path) {
    char at[2048];
    struct stat s;
    size_t n = path ? strlen(path) : 0;
    if (!n || n >= sizeof at || path[0] != '/' || strstr(path, "/../")) return 0;
    memcpy(at, path, n + 1);
    for (size_t i = 1; i <= n; i++) if (path[i] == '/' || path[i] == 0) {
        at[i] = 0;
        if (lstat(at, &s) != 0 || S_ISLNK(s.st_mode)) return 0;
        at[i] = path[i];
    }
    return 1;
}

// An Accessibility element by its number in its app, which also finds windows in Spaces that aren't on show.
void *CFDataCreate(void *, const unsigned char *, long);
void CFRelease(const void *);
void *bl_element(void *(*make)(void *), int pid, word id) {
    unsigned char t[20] = {0};
    for (int i = 0; i < 4; i++) t[i] = pid >> 8 * i, t[8 + i] = 0x636f636f >> 8 * i;
    for (int i = 0; i < 8; i++) t[12 + i] = id >> 8 * i;
    void *data = CFDataCreate(0, t, sizeof t), *out = make(data);
    CFRelease(data);
    return out;
}
// Whether a window is in the stack of windows: 1, 0, or -1 when that can't be told.
int bl_ordered(int (*f)(int, unsigned, unsigned char *), int wire, unsigned window) {
    unsigned char yes = 0;
    return f(wire, window, &yes) == 0 ? yes != 0 : -1;
}

// Puts one window of an app in front of all others. The press that follows lands far outside it and only gives it the
// keyboard; programs run by Wine take that for a real one, so they go without.
int GetProcessForPID(int pid, void *psn);
int bl_front(int (*set)(void *, unsigned, unsigned), int (*post)(void *, void *), int pid, unsigned window) {
    unsigned psn[2] = {0, 0};
    if (GetProcessForPID(pid, psn) != 0 || set(psn, window, 0x200) != 0) return 0;
    if (!post) return 1;
    unsigned char record[0x100] = {0};
    double *at = (double *)(record + 0x20);
    record[4] = 0xf8;
    record[8] = 1;
    record[0x3a] = 0x10;
    at[0] = at[1] = 300000;
    *(unsigned *)(record + 0x3c) = window;
    return post(psn, record) == 0;
}

// A picture of one window, whether or not it is on show. The caller owns it.
long CFArrayGetCount(const void *);
const void *CFArrayGetValueAtIndex(const void *, long);
const void *CFRetain(const void *);
unsigned long CFGetTypeID(const void *);
unsigned long CGImageGetTypeID(void);
void *bl_shot(void *(*take)(unsigned, unsigned *, unsigned, unsigned), unsigned wire, unsigned window) {
    void *all = take(wire, &window, 1, 1 << 8 | 1 << 11);
    if (!all) return 0;
    const void *one = CFArrayGetCount(all) > 0 ? CFArrayGetValueAtIndex(all, 0) : 0;
    if (one && CFGetTypeID(one) != CGImageGetTypeID()) one = 0;
    if (one) CFRetain(one);
    CFRelease(all);
    return (void *)one;
}
void *CGBitmapContextGetData(void *);
// How solid a pixel of a drawing is, from 0 to 1.
double bl_solid(void *canvas, int row_bytes, int x, int y) { unsigned char *d = CGBitmapContextGetData(canvas); return d ? d[y * row_bytes + x * 4 + 3] / 255.0 : 1; }

// Notices from the window server, for one kind of event and for certain windows.
int bl_notice(int (*f)(unsigned, void *, unsigned, void *), unsigned wire, void *tell, unsigned event, void *to) { return f(wire, tell, event, to); }
int bl_hear_of(int (*f)(unsigned, const unsigned *, int), unsigned wire, const unsigned *list, int n) { return f(wire, list, n); }
unsigned bl_word(const unsigned char *data, unsigned long at) { return data ? data[at] | data[at + 1] << 8 | data[at + 2] << 16 | (unsigned)data[at + 3] << 24 : 0; }

// A view that takes every click inside it, whatever is drawn there.
static void *takes_all(void *self, void *cmd, double x, double y) { return self; }
void *bl_takes_all_address(void) { return (void *)takes_all; }

// The recorder trial can ask for this process's windows only.
void *bl_content_block(void *target, void *method) {
    return _Block_copy((const void *)^(void *content, void *error) { bl_forward(target, method, content); });
}

// Keep the store alive through the permission callback, then let the app check the current status.
void *bl_calendar_answer(void *target, void *store) {
    ((void *(*)(void *,void *))objc_msgSend)(store,sel_registerName("retain"));
    return _Block_copy((const void *)^(signed char granted, void *error) {
        bl_forward(target,sel_registerName("agendaAccess:"),store);
        ((void (*)(void *,void *))objc_msgSend)(store,sel_registerName("release"));
    });
}
