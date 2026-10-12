#include <stdio.h>
#include <string.h>

#include "fixture.h"

static const char install_folder[] = "C:\\Program Files\\Fixture Game";
static const char installed_program[] = "C:\\Program Files\\Fixture Game\\fixture-game.exe";
static const char bundled_program[] = "console-hello.exe";

static int bundled_program_path(char *path, DWORD size) {
    DWORD length = GetModuleFileNameA(NULL, path, size);
    if (length == 0 || length >= size) {
        return 0;
    }
    char *separator = strrchr(path, '\\');
    if (separator == NULL || (size_t)(separator - path) + sizeof bundled_program >= size) {
        return 0;
    }
    memcpy(separator + 1, bundled_program, sizeof bundled_program);
    return 1;
}

int main(void) {
    char source[MAX_PATH];
    if (!bundled_program_path(source, sizeof source)) {
        return FIXTURE_EXIT_INSTALL_FAILED;
    }
    if (!CreateDirectoryA(install_folder, NULL) && GetLastError() != ERROR_ALREADY_EXISTS) {
        return FIXTURE_EXIT_INSTALL_FAILED;
    }
    if (!CopyFileA(source, installed_program, FALSE)) {
        return FIXTURE_EXIT_INSTALL_FAILED;
    }
    if (puts("FIXTURE installer OK") == EOF || fflush(stdout) != 0) {
        return FIXTURE_EXIT_OUTPUT_FAILED;
    }
    return FIXTURE_EXIT_OK;
}
