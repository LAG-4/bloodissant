// CoreAudio owns the callback thread. No runtime, locks, allocation or logging here.
#include <CoreAudio/CoreAudio.h>
#include <math.h>
#include <stdatomic.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    AudioDeviceIOProcID io;
    AudioObjectID device;
    _Atomic float gain;
    atomic_uint callbacks;
    atomic_bool invalid;
    float envelope, release;
    unsigned inputs, channels;
} Mix;

static OSStatus render(AudioObjectID device, const AudioTimeStamp *now,
                       const AudioBufferList *in, const AudioTimeStamp *timeIn,
                       AudioBufferList *out, const AudioTimeStamp *timeOut, void *context) {
    Mix *m = context;
    unsigned channels = 0;
    for (unsigned b = 0; b < out->mNumberBuffers; ++b) {
        AudioBuffer *dest = &out->mBuffers[b];
        if (dest->mData) memset(dest->mData, 0, dest->mDataByteSize);
        channels += dest->mNumberChannels;
    }
    // A duplex device may put microphone input before the tap. Never use it as a fallback.
    if (!in || !in->mNumberBuffers || in->mNumberBuffers != m->inputs ||
        !channels || channels != m->channels) goto invalid;
    const AudioBuffer *source = &in->mBuffers[in->mNumberBuffers - 1];
    if (source->mNumberChannels != 2 || source->mDataByteSize % 8) goto invalid;
    const float *samples = source->mData;
    unsigned frames = source->mDataByteSize / 8;
    if (!samples || !frames) return noErr;
    for (unsigned b = 0; b < out->mNumberBuffers; ++b) {
        AudioBuffer *dest = &out->mBuffers[b];
        if (!dest->mData || dest->mDataByteSize != (size_t)frames * dest->mNumberChannels * 4) goto invalid;
    }
    float gain = atomic_load_explicit(&m->gain, memory_order_relaxed);
    for (unsigned i = 0; i < frames; ++i) {
        float l = samples[2*i] * gain, r = samples[2*i+1] * gain;
        if (!isfinite(l)) l = 0;
        if (!isfinite(r)) r = 0;
        if (gain > 1) {
            float peak = fmaxf(fabsf(l), fabsf(r));
            m->envelope = peak > m->envelope ? peak : peak + (m->envelope - peak) * m->release;
            if (m->envelope > 0.944f) {
                float scale = 0.944f / m->envelope;
                if (scale * m->envelope > 0.944f) scale = nextafterf(scale, 0);
                l *= scale; r *= scale;
            }
        } else m->envelope = 0;
        unsigned channel = 0;
        for (unsigned b = 0; b < out->mNumberBuffers && channel < 2; ++b) {
            AudioBuffer *dest = &out->mBuffers[b];
            float *p = (float *)dest->mData + i * dest->mNumberChannels;
            for (unsigned j = 0; j < dest->mNumberChannels && channel < 2; ++j, ++channel)
                p[j] = channels == 1 ? (l+r)*0.5f : channel ? r : l;
        }
    }
    atomic_fetch_add_explicit(&m->callbacks, 1, memory_order_relaxed);
    return noErr;
invalid:
    atomic_store(&m->invalid, true);
    return noErr;
}

static bool pcm(AudioStreamBasicDescription f) {
    unsigned flags = kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked | kAudioFormatFlagIsBigEndian;
    unsigned width = f.mFormatFlags & kAudioFormatFlagIsNonInterleaved ? 1 : f.mChannelsPerFrame;
    return f.mFormatID == kAudioFormatLinearPCM && f.mBitsPerChannel == 32 &&
           (f.mFormatFlags & flags) == (kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked) &&
           f.mChannelsPerFrame && f.mBytesPerFrame == width * 4 && f.mFramesPerPacket == 1 &&
           f.mBytesPerPacket == f.mBytesPerFrame && isfinite(f.mSampleRate) && f.mSampleRate > 0;
}

static bool shape(Mix *m, AudioObjectPropertyScope scope) {
    AudioObjectPropertyAddress a = {kAudioDevicePropertyStreams, scope, 0};
    AudioStreamID ids[64];
    UInt32 size = sizeof ids;
    if (AudioObjectGetPropertyData(m->device, &a, 0, NULL, &size, ids) || !size) return false;
    a = (AudioObjectPropertyAddress){kAudioStreamPropertyVirtualFormat, kAudioObjectPropertyScopeGlobal, 0};
    for (unsigned n = 0; n < size / sizeof *ids; ++n) {
        AudioStreamBasicDescription f;
        UInt32 bytes = sizeof f;
        if (AudioObjectGetPropertyData(ids[n], &a, 0, NULL, &bytes, &f) || !pcm(f)) return false;
        if (scope == kAudioObjectPropertyScopeInput) {
            m->inputs += f.mFormatFlags & kAudioFormatFlagIsNonInterleaved ? f.mChannelsPerFrame : 1;
            if (n+1 == size / sizeof *ids && (f.mChannelsPerFrame != 2 || (f.mFormatFlags & kAudioFormatFlagIsNonInterleaved))) return false;
        } else {
            m->channels += f.mChannelsPerFrame;
            m->release = exp(-1.0 / (0.16 * f.mSampleRate));
        }
    }
    return true;
}

void bl_mix_stop(Mix *m) {
    if (m->io) {
        AudioDeviceStop(m->device, m->io);
        if (AudioDeviceDestroyIOProcID(m->device, m->io)) return; // context may still be in use
    }
    free(m);
}

Mix *bl_mix_start(AudioObjectID device, float gain) {
    Mix *m = calloc(1, sizeof *m);
    if (!m) return NULL;
    m->device = device;
    m->gain = gain;
    if (!shape(m, kAudioObjectPropertyScopeInput) || !shape(m, kAudioObjectPropertyScopeOutput) ||
        AudioDeviceCreateIOProcID(device, render, m, &m->io) || AudioDeviceStart(device, m->io)) {
        bl_mix_stop(m);
        return NULL;
    }
    return m;
}

void bl_mix_gain(Mix *m, float gain) { atomic_store(&m->gain, gain); }
int bl_mix_state(Mix *m) { return atomic_load(&m->invalid) ? -1 : atomic_load(&m->callbacks) & 0x7fffffff; }
