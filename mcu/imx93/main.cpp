#include <atomic>
#include <array>
#include <cstdint>
#include <cstddef>

#include "MIMX9352_ca55.h"

void putc(char c) {
    LPUART_Type* console = (LPUART_Type*)LPUART2_BASE;

    while (!(console->STAT & LPUART_STAT_TDRE_MASK)) {
        __asm__("nop");
    }

    console->DATA = c;
}

void puts(const char* str) {
    while (*str) {
        putc(*str++);
    }
}

void puthex(uint32_t x) {
    const char table[] = {'0', '1', '2', '3', '4', '5', '6', '7',
                          '8', '9', 'A', 'B', 'C', 'D', 'E', 'F'};

    puts("0x");
    for (int i = 7; i >= 0; i--) {
        uint32_t nibble = (x & (0xF0 << (i * 4))) >> (i * 4);
        putc(table[nibble]);
    }
}

void dummy(volatile int* x) {
    *x = *x + 1;
}

void delay(uint32_t ms) {
    volatile int x = 0;
    for (uint32_t i = 0; i < ms; i++) {
        for (uint32_t j = 0; j < 1000; j++) {
            dummy(&x);
        }
    }
}

int main() {
    puts("Hello, World!");

    for (uint32_t i = 0; true; i++) {
        delay(1000);
        puts("Loop iteration: ");
        puthex(i);
        putc('\n');
    }
}
