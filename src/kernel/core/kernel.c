__attribute__((noreturn))
void kpanic(void) {
    while (1) {
        __asm__ __volatile__ (
            "cli\n"
            "hlt\n"
        );
    }
}

__attribute__((noreturn))
void kmain(void) {
    while (1) {

    }

    kpanic();
}
