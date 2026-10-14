#include "fixture.h"

#include <xinput.h>

typedef struct {
    BOOL is_connected;
    WORD buttons;
} controller_slot;

static BOOL poll_slot(DWORD index, controller_slot *slot, int *controllers_seen) {
    XINPUT_STATE state;
    const DWORD result = XInputGetState(index, &state);
    if (result == ERROR_DEVICE_NOT_CONNECTED) {
        if (slot->is_connected) {
            fixture_report("FIXTURE controller %lu disconnected", index);
        }
        slot->is_connected = FALSE;
        return TRUE;
    }
    if (result != ERROR_SUCCESS) {
        return FALSE;
    }
    if (!slot->is_connected) {
        fixture_report("FIXTURE controller %lu connected", index);
        (*controllers_seen)++;
    }
    if (state.Gamepad.wButtons != slot->buttons && state.Gamepad.wButtons != 0) {
        fixture_report("FIXTURE controller %lu buttons 0x%04x", index, state.Gamepad.wButtons);
    }
    slot->is_connected = TRUE;
    slot->buttons = state.Gamepad.wButtons;
    return TRUE;
}

int main(void) {
    controller_slot slots[XUSER_MAX_COUNT] = {0};
    int controllers_seen = 0;
    if (!fixture_report("FIXTURE controller-input listening for 10 seconds; press buttons now")) {
        return FIXTURE_EXIT_OUTPUT_FAILED;
    }
    const ULONGLONG deadline = fixture_deadline();
    while (GetTickCount64() < deadline) {
        for (DWORD index = 0; index < XUSER_MAX_COUNT; index++) {
            if (!poll_slot(index, &slots[index], &controllers_seen)) {
                return FIXTURE_EXIT_CONTROLLER_FAILED;
            }
        }
        Sleep(16);
    }
    return fixture_report("FIXTURE controller-input OK, controllers seen: %d", controllers_seen)
               ? FIXTURE_EXIT_OK
               : FIXTURE_EXIT_OUTPUT_FAILED;
}
