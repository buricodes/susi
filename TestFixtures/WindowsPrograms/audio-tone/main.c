#include "fixture.h"

#include <math.h>
#include <mmsystem.h>

enum {
    sample_rate = 44100,
    tone_hertz = 440,
    tone_milliseconds = 1500,
    playback_grace_milliseconds = 3000,
    sample_count = sample_rate * tone_milliseconds / 1000,
};

static short samples[sample_count];

static void fill_tone(void) {
    const double amplitude = 0.2 * 32767.0;
    const double step = 2.0 * 3.14159265358979323846 * tone_hertz / sample_rate;
    for (int index = 0; index < sample_count; index++) {
        samples[index] = (short)(amplitude * sin(step * index));
    }
}

static BOOL play(HWAVEOUT device) {
    WAVEHDR header = {0};
    header.lpData = (LPSTR)samples;
    header.dwBufferLength = sizeof samples;
    if (waveOutPrepareHeader(device, &header, sizeof header) != MMSYSERR_NOERROR) {
        return FALSE;
    }
    BOOL finished = FALSE;
    if (waveOutWrite(device, &header, sizeof header) == MMSYSERR_NOERROR) {
        volatile DWORD *flags = &header.dwFlags;
        const ULONGLONG deadline = GetTickCount64() + tone_milliseconds + playback_grace_milliseconds;
        while (!(*flags & WHDR_DONE) && GetTickCount64() < deadline) {
            Sleep(10);
        }
        finished = (*flags & WHDR_DONE) != 0;
    }
    waveOutReset(device);
    waveOutUnprepareHeader(device, &header, sizeof header);
    return finished;
}

int main(void) {
    if (waveOutGetNumDevs() == 0) {
        return FIXTURE_EXIT_NO_AUDIO_DEVICE;
    }
    WAVEFORMATEX format = {0};
    format.wFormatTag = WAVE_FORMAT_PCM;
    format.nChannels = 1;
    format.nSamplesPerSec = sample_rate;
    format.wBitsPerSample = 16;
    format.nBlockAlign = format.nChannels * format.wBitsPerSample / 8;
    format.nAvgBytesPerSec = format.nSamplesPerSec * format.nBlockAlign;
    HWAVEOUT device;
    if (waveOutOpen(&device, WAVE_MAPPER, &format, 0, 0, CALLBACK_NULL) != MMSYSERR_NOERROR) {
        return FIXTURE_EXIT_AUDIO_FAILED;
    }
    fill_tone();
    const BOOL played = play(device);
    waveOutClose(device);
    if (!played) {
        return FIXTURE_EXIT_AUDIO_FAILED;
    }
    return fixture_report("FIXTURE audio-tone OK") ? FIXTURE_EXIT_OK : FIXTURE_EXIT_OUTPUT_FAILED;
}
