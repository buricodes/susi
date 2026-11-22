#define COBJMACROS
#include "fixture.h"

#include <mfapi.h>
#include <mferror.h>
#include <mfidl.h>
#include <mfreadwrite.h>

enum {
    required_frames = 10,
    maximum_reads = 200,
};

static IMFSourceReader *open_reader(const wchar_t *path) {
    IMFSourceReader *reader = NULL;
    if (FAILED(MFCreateSourceReaderFromURL(path, NULL, &reader))) {
        return NULL;
    }
    IMFMediaType *output = NULL;
    BOOL configured = SUCCEEDED(MFCreateMediaType(&output))
        && SUCCEEDED(IMFMediaType_SetGUID(output, &MF_MT_MAJOR_TYPE, &MFMediaType_Video))
        && SUCCEEDED(IMFMediaType_SetGUID(output, &MF_MT_SUBTYPE, &MFVideoFormat_NV12))
        && SUCCEEDED(IMFSourceReader_SetCurrentMediaType(
            reader, (DWORD)MF_SOURCE_READER_FIRST_VIDEO_STREAM, NULL, output));
    if (output != NULL) {
        IMFMediaType_Release(output);
    }
    if (!configured) {
        IMFSourceReader_Release(reader);
        return NULL;
    }
    return reader;
}

static int count_decoded_frames(IMFSourceReader *reader) {
    int frames = 0;
    for (int read = 0; read < maximum_reads && frames < required_frames; read++) {
        DWORD flags = 0;
        IMFSample *sample = NULL;
        if (FAILED(IMFSourceReader_ReadSample(reader, (DWORD)MF_SOURCE_READER_FIRST_VIDEO_STREAM, 0, NULL,
                                              &flags, NULL, &sample))) {
            break;
        }
        if (sample != NULL) {
            DWORD length = 0;
            if (SUCCEEDED(IMFSample_GetTotalLength(sample, &length)) && length > 0) {
                frames++;
            }
            IMFSample_Release(sample);
        }
        if (flags & MF_SOURCE_READERF_ENDOFSTREAM) {
            break;
        }
    }
    return frames;
}

int main(int argument_count, char **arguments) {
    wchar_t path[MAX_PATH];
    if (argument_count < 2 || MultiByteToWideChar(CP_UTF8, 0, arguments[1], -1, path, MAX_PATH) == 0) {
        return FIXTURE_EXIT_VIDEO_FAILED;
    }
    if (FAILED(CoInitializeEx(NULL, COINIT_MULTITHREADED)) || FAILED(MFStartup(MF_VERSION, MFSTARTUP_FULL))) {
        return FIXTURE_EXIT_VIDEO_FAILED;
    }
    IMFSourceReader *reader = open_reader(path);
    int frames = 0;
    if (reader != NULL) {
        frames = count_decoded_frames(reader);
        IMFSourceReader_Release(reader);
    }
    MFShutdown();
    CoUninitialize();
    if (frames < required_frames) {
        return FIXTURE_EXIT_VIDEO_FAILED;
    }
    return fixture_report("FIXTURE video-decode OK %d frames", frames) ? FIXTURE_EXIT_OK : FIXTURE_EXIT_OUTPUT_FAILED;
}
