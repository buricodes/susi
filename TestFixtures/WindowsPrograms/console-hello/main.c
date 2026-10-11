#include <stdio.h>

#include "fixture.h"

int main(void) {
    if (puts("FIXTURE console-hello OK") == EOF || fflush(stdout) != 0) {
        return FIXTURE_EXIT_OUTPUT_FAILED;
    }
    return FIXTURE_EXIT_OK;
}
