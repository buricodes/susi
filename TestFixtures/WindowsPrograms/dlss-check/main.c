#include <stdio.h>
#include <windows.h>

static const char *load_state(const char *library) {
    return LoadLibraryA(library) != NULL ? "loaded" : "missing";
}

int main(void) {
    printf("d3d12 %s\n", load_state("d3d12.dll"));
    printf("nvapi64 %s\n", load_state("nvapi64.dll"));
    printf("nvngx %s\n", load_state("nvngx.dll"));
    return 0;
}
