#include "fixture.h"

#include <stdarg.h>
#include <stdio.h>

HWND fixture_create_window(HINSTANCE instance, const char *title,
                           WNDPROC procedure, int client_width,
                           int client_height) {
    WNDCLASSA window_class = {0};
    window_class.lpfnWndProc = procedure;
    window_class.hInstance = instance;
    window_class.hCursor = LoadCursorA(NULL, IDC_ARROW);
    window_class.hbrBackground = (HBRUSH)(COLOR_WINDOW + 1);
    window_class.lpszClassName = title;
    if (RegisterClassA(&window_class) == 0) {
        return NULL;
    }

    const DWORD style = WS_OVERLAPPEDWINDOW;
    RECT frame = {0, 0, client_width, client_height};
    if (!AdjustWindowRect(&frame, style, FALSE)) {
        return NULL;
    }

    HWND window = CreateWindowExA(0, title, title, style, CW_USEDEFAULT,
                                  CW_USEDEFAULT, frame.right - frame.left,
                                  frame.bottom - frame.top, NULL, NULL,
                                  instance, NULL);
    if (window == NULL) {
        return NULL;
    }
    ShowWindow(window, SW_SHOW);
    UpdateWindow(window);
    return window;
}

LRESULT CALLBACK fixture_window_procedure(HWND window, UINT message,
                                          WPARAM wparam, LPARAM lparam) {
    if (message == WM_DESTROY) {
        PostQuitMessage(0);
        return 0;
    }
    return DefWindowProcA(window, message, wparam, lparam);
}

ULONGLONG fixture_deadline(void) {
    return GetTickCount64() + FIXTURE_RUN_MILLISECONDS;
}

BOOL fixture_keep_running(ULONGLONG deadline) {
    MSG message;
    while (PeekMessageA(&message, NULL, 0, 0, PM_REMOVE)) {
        if (message.message == WM_QUIT) {
            return FALSE;
        }
        TranslateMessage(&message);
        DispatchMessageA(&message);
    }
    return GetTickCount64() < deadline;
}

BOOL fixture_report(const char *format, ...) {
    va_list arguments;
    va_start(arguments, format);
    const int written = vprintf(format, arguments);
    va_end(arguments);
    return written >= 0 && putchar('\n') != EOF && fflush(stdout) == 0;
}

