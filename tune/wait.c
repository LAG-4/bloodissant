// All ones when nothing came in time.
// Asks a MediaRemote function for one value and waits for it. The answer comes in a block on another thread.
#include <dispatch/dispatch.h>
typedef unsigned long word;
void *objc_retain(void *);
word bl_ask(void (*f)(dispatch_queue_t, void (^)(word)), _Bool object, double seconds) {
    __block word got = 0;
    dispatch_semaphore_t done = dispatch_semaphore_create(0);
    f(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^(word v) {
        got = object ? (word)objc_retain((void *)v) : v;
        dispatch_semaphore_signal(done);
    });
    return dispatch_semaphore_wait(done, dispatch_time(DISPATCH_TIME_NOW, (long long)(seconds * 1e9))) ? ~0ul : got;
}
