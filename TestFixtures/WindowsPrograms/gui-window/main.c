#include "fixture.h"

static const char greeting[] = "Hello from a Windows GUI program";
static BOOL has_drawn_greeting = FALSE;

static LRESULT CALLBACK window_procedure(HWND window, UINT message,
                                         WPARAM wparam, LPARAM lparam) {
    if (message != WM_PAINT) {
        return fixture_window_procedure(window, message, wparam, lparam);
    }

    PAINTSTRUCT paint;
    HDC device_context = BeginPaint(window, &paint);
    RECT client_area;
    if (device_context != NULL && GetClientRect(window, &client_area) &&
        DrawTextA(device_context, greeting, -1, &client_area,
                  DT_CENTER | DT_VCENTER | DT_SINGLELINE) != 0) {
        has_drawn_greeting = TRUE;
    }
    EndPaint(window, &paint);
    return 0;
}

int WINAPI WinMain(HINSTANCE instance, HINSTANCE previous_instance,
                   LPSTR command_line, int show_command) {
    (void)previous_instance;
    (void)command_line;
    (void)show_command;

    if (fixture_create_window(instance, "gui-window", window_procedure, 480,
                              240) == NULL) {
        return FIXTURE_EXIT_WINDOW_FAILED;
    }

    const ULONGLONG deadline = fixture_deadline();
    while (fixture_keep_running(deadline)) {
        Sleep(15);
    }
    return has_drawn_greeting ? FIXTURE_EXIT_OK : FIXTURE_EXIT_NOT_PAINTED;
}
