#ifndef FIXTURE_H
#define FIXTURE_H

#include <windows.h>

#define FIXTURE_RUN_MILLISECONDS 10000

enum fixture_exit_code {
    FIXTURE_EXIT_OK = 0,
    FIXTURE_EXIT_OUTPUT_FAILED = 2,
    FIXTURE_EXIT_WINDOW_FAILED = 3,
    FIXTURE_EXIT_NOT_PAINTED = 4,
    FIXTURE_EXIT_DEVICE_FAILED = 5,
    FIXTURE_EXIT_SHADER_FAILED = 6,
    FIXTURE_EXIT_RESOURCE_FAILED = 7,
    FIXTURE_EXIT_PRESENT_FAILED = 8,
};

HWND fixture_create_window(HINSTANCE instance, const char *title,
                           WNDPROC procedure, int client_width,
                           int client_height);

LRESULT CALLBACK fixture_window_procedure(HWND window, UINT message,
                                          WPARAM wparam, LPARAM lparam);

ULONGLONG fixture_deadline(void);

BOOL fixture_keep_running(ULONGLONG deadline);

#endif
