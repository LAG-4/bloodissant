// clang -O2 -framework CoreAudio parity/mixer/render.c -o build/render && build/render
#include "../../mac/mix.c"
#include <assert.h>
#include <stdio.h>
typedef struct { UInt32 count; AudioBuffer b[2]; } Pair;

int main(void) {
    float mic[] = {1,1,1,1}, data[] = {.25,-.5,.125,.0625}, dest[4], right[2];
    Pair in = {2, {{2,16,mic},{2,16,data}}}, out = {1, {{2,16,dest}}};
    Mix m = {.gain=.25f, .inputs=2, .channels=2, .release=.9999f};
#define RUN() render(0, NULL, (AudioBufferList *)&in, NULL, (AudioBufferList *)&out, NULL, &m)
    RUN();
    for (int i=0;i<4;i++) assert(dest[i] == data[i]*.25f);
    m.channels=1;
    out.b[0]=(AudioBuffer){1,8,dest};
    RUN();
    assert(dest[0]==-.03125f && dest[1]==.0234375f);
    out.count=2;
    out.b[1]=(AudioBuffer){1,8,right};
    m.channels=2;
    bl_mix_gain(&m,4);
    RUN();
    assert(fabsf(right[0])<=.944f && right[0]==-2*dest[0] && dest[0]>.47f);
    assert(dest[1]<.5f && dest[1]==2*right[1]);
    bl_mix_gain(&m,0);
    RUN();
    assert(!dest[0] && !right[0] && bl_mix_state(&m)==4);
    bl_mix_gain(&m,1);
    in.count=1;
    RUN();
    assert(!dest[0] && !right[0] && bl_mix_state(&m)==-1);
    puts("stereo, mono, split, limiter, mute, missing tap passed");
}
