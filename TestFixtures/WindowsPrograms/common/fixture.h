#ifndef FIXTURE_H
#define FIXTURE_H

#include <windows.h>

#define FIXTURE_RUN_MILLISECONDS 10000

enum fixture_exit_code {
    FIXTURE_EXIT_OK = 0,
    FIXTURE_EXIT_OUTPUT_FAILED = 10,
    FIXTURE_EXIT_WINDOW_FAILED = 11,
    FIXTURE_EXIT_NOT_PAINTED = 12,
    FIXTURE_EXIT_DEVICE_FAILED = 13,
    FIXTURE_EXIT_SHADER_FAILED = 14,
    FIXTURE_EXIT_RESOURCE_FAILED = 15,
    FIXTURE_EXIT_PRESENT_FAILED = 16,
    FIXTURE_EXIT_INSTALL_FAILED = 17,
    FIXTURE_EXIT_NO_AUDIO_DEVICE = 18,
    FIXTURE_EXIT_AUDIO_FAILED = 19,
    FIXTURE_EXIT_CONTROLLER_FAILED = 20,
    FIXTURE_EXIT_FULLSCREEN_FAILED = 21,
    FIXTURE_EXIT_WINDOWED_FAILED = 22,
    FIXTURE_EXIT_DISPLAY_MODES_FAILED = 23,
    FIXTURE_EXIT_WINDOW_STATE_FAILED = 24,
    FIXTURE_EXIT_VULKAN_FAILED = 25,
    FIXTURE_EXIT_VIDEO_FAILED = 26,
};

HWND fixture_create_window(HINSTANCE instance, const char *title,
                           WNDPROC procedure, int client_width,
                           int client_height);

LRESULT CALLBACK fixture_window_procedure(HWND window, UINT message,
                                          WPARAM wparam, LPARAM lparam);

ULONGLONG fixture_deadline(void);

BOOL fixture_keep_running(ULONGLONG deadline);

BOOL fixture_report(const char *format, ...);

#endif
