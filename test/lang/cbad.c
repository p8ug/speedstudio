/* make test-lang-c64: a C program with an error in line 6 */
#include <stdio.h>

int main(void)
{
    printf("%d\n", nosuch);
    return 0;
}
