/* make test-lang-c64: a C program through nkd (cl65) and back */
#include <stdio.h>

static const char *who[] = { "cc65", "speedstudio" };

int main(void)
{
    unsigned char i;

    for (i = 0; i < 2; ++i) {
        printf("hello from %s\n", who[i]);
    }
    return 0;
}
