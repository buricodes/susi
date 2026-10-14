#include "fixture.h"

enum { settle_milliseconds = 2000 };

static void settle(void) {
    const ULONGLONG deadline = GetTickCount64() + settle_milliseconds;
    while (fixture_keep_running(deadline)) {
        Sleep(15);
    }
}

static BOOL rectangles_match(RECT first, RECT second) {
    return first.left == second.left && first.top == second.top && first.right == second.right &&
           first.bottom == second.bottom;
}

static BOOL place(HWND window, LONG_PTR style, RECT frame) {
    SetWindowLongPtrA(window, GWL_STYLE, style | WS_VISIBLE);
    if (!SetWindowPos(window, HWND_TOP, frame.left, frame.top, frame.right - frame.left, frame.bottom - frame.top,
                      SWP_FRAMECHANGED | SWP_SHOWWINDOW)) {
        return FALSE;
    }
    settle();
    RECT actual;
    return GetWindowRect(window, &actual) && rectangles_match(actual, frame);
}

static BOOL display_modes_work(void) {
    DEVMODEA mode = {0};
    mode.dmSize = sizeof mode;
    DWORD count = 0;
    while (EnumDisplaySettingsA(NULL, count, &mode)) {
        count++;
    }
    DEVMODEA current = {0};
    current.dmSize = sizeof current;
    return count > 0 && EnumDisplaySettingsA(NULL, ENUM_CURRENT_SETTINGS, &current) &&
           ChangeDisplaySettingsExA(NULL, &current, NULL, CDS_TEST, NULL) == DISP_CHANGE_SUCCESSFUL &&
           fixture_report("FIXTURE window-modes display modes: %lu, current %lux%lu", count,
                          current.dmPelsWidth, current.dmPelsHeight);
}

static BOOL minimise_and_restore(HWND window) {
    ShowWindow(window, SW_MINIMIZE);
    settle();
    const BOOL was_minimised = IsIconic(window);
    ShowWindow(window, SW_RESTORE);
    settle();
    return was_minimised && !IsIconic(window);
}

int main(void) {
    HWND window = fixture_create_window(GetModuleHandleA(NULL), "window-modes", fixture_window_procedure, 640, 360);
    if (window == NULL) {
        return FIXTURE_EXIT_WINDOW_FAILED;
    }
    settle();
    RECT windowed;
    MONITORINFO monitor = {0};
    monitor.cbSize = sizeof monitor;
    if (!GetWindowRect(window, &windowed) ||
        !GetMonitorInfoA(MonitorFromWindow(window, MONITOR_DEFAULTTONEAREST), &monitor)) {
        return FIXTURE_EXIT_WINDOW_FAILED;
    }
    if (!place(window, WS_POPUP, monitor.rcMonitor)) {
        return FIXTURE_EXIT_FULLSCREEN_FAILED;
    }
    if (!place(window, WS_OVERLAPPEDWINDOW, windowed)) {
        return FIXTURE_EXIT_WINDOWED_FAILED;
    }
    if (!minimise_and_restore(window)) {
        return FIXTURE_EXIT_WINDOW_STATE_FAILED;
    }
    if (!display_modes_work()) {
        return FIXTURE_EXIT_DISPLAY_MODES_FAILED;
    }
    return fixture_report("FIXTURE window-modes OK") ? FIXTURE_EXIT_OK : FIXTURE_EXIT_OUTPUT_FAILED;
}
