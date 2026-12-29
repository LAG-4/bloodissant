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

// For macOS calls that insist on being given a block to run afterwards.
void *bl_no_block(void) { return (void *)^{}; }
