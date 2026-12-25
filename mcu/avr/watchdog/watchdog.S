#include <avr/io.h>

.equ F_CLK, 8000000 ; 16 MHz crystal / 2

/* Register Allocation (derived from avr-gcc):
       r0 - Temporary (caller-saved)
       r1 - Zero (constant)
   r2:r5  - SPI ISR
   r6:r17 - Callee-saved
  r18:r19 - SPI ISR
  r20:r25 - Caller-saved
  r26:r27 - X pointer
  r28:r29 - Y pointer (callee saved)
  r30:r31 - Z pointer
 */

.section .persistent_sram, "aw", @nobits

.equ PERSISTENT_SRAM_MAGIC, 0xA2C7

/* Integrity checks for the persistent_sram region */
persistent_sram_magic_u16:
    .skip 2

/* Counts the number of resets since the last POR reset */
reset_counter_u8:
    .skip 1

/* One's complement of reset_counter_u8 */
reset_counter_complement_u8:
    .skip 1


.section .bss

/* Number of times Timer0 has wrapped (uint32_t) */
timer0_wrap_count_u32:
    .skip 4

/* Number of times the SPI IRQ handler has run (uint8_t) */
num_spi_irqs_u8:
    .skip 1
num_spi_irqs_u8_prev:
    .skip 1

/* Most recent bytes received via SPI */
spi_rx_buffer:
    .skip 8


.section .rodata, "a", @progbits

/* Boot messages */
boot_string_P:
    .asciz "BOOT "
reset_cause_string_P:
    .asciz " PEBW"


.section .vectors, "ax", @progbits

.global _vectors
_vectors:
    rjmp    _init         /* Reset */
    rjmp    spi_handler   /* INT0  */
    rjmp    trap_handler  /* INT1  */
    rjmp    trap_handler  /* TIM1_CAPT  */
    rjmp    trap_handler  /* TIM1_COMPA */
    rjmp    trap_handler  /* TIM1_OVF  */
    rjmp    trap_handler  /* TIM0_OVF */
    rjmp    trap_handler  /* USART0_RXC  */
    rjmp    trap_handler  /* USART0_DRE */
    rjmp    trap_handler  /* USART0_TXC  */
    rjmp    trap_handler  /* ANA_COMP  */
    rjmp    trap_handler  /* PCINT0  */
    rjmp    trap_handler  /* TIMER1_COMPB */
    rjmp    trap_handler  /* TIMER0_COMPA  */
    rjmp    trap_handler  /* TIMER0_COMPB */
    rjmp    trap_handler  /* USI_START  */
    rjmp    trap_handler  /* USI_OVERFLOW */
    rjmp    trap_handler  /* EE_READY  */
    rjmp    trap_handler  /* WDT_OVERFLOW  */
    rjmp    trap_handler  /* PCINT1  */
    rjmp    trap_handler  /* PCINT2  */


.section .text

trap_handler:
    rjmp    trap_handler


.global _init
_init:
    /* System clock divider = 2 */
    ldi     r24, _BV(CLKPCE)
    ldi     r25, _BV(CLKPS0)
    out     _SFR_IO_ADDR(CLKPR), r24
    out     _SFR_IO_ADDR(CLKPR), r25

    /* Stack and zero register init */
    ldi     r25, lo8(StackPointerInitial)
    out     _SFR_IO_ADDR(AVR_STACK_POINTER_LO_ADDR), r25
    clr     r1

    /* Zero .bss region */
    ldi     XL, lo8(BssStart)
    clr     XH
_zero_bss_loop:
    cpi     XL, lo8(BssEnd)
    brsh    _zero_bss_done
    st      X+, r1
    rjmp    _zero_bss_loop
_zero_bss_done:
    rjmp    main


.global main
main:
    /* Timer0: 8 kHz system clock (8 MHz / 1024); no IRQs.
       The system clock counts the number of overflows (polling TOV0),
       so each increment of the system clock is ~32.7 milliseconds. */
    ldi     r16, _BV(CS02) | _BV(CS00)
    out     _SFR_IO_ADDR(TCCR0B), r16

    /* UART: 250k (from 8 MHz clock), 8n1, polling */
    sbi     _SFR_IO_ADDR(UBRRL), 0
    ldi     r16, _BV(RXEN) | _BV(TXEN)
    out     _SFR_IO_ADDR(UCSRB), r16
    ldi     r16, _BV(UCSZ1) | _BV(UCSZ0)
    out     _SFR_IO_ADDR(UCSRC), r16

    /* Read the reset cause and clear the flags */
    in      r6, _SFR_IO_ADDR(MCUSR)
    out     _SFR_IO_ADDR(MCUSR), r1

    /* Enable Watchdog timer (~32K cycles ~= 0.25 sec) */
    ldi     r16, _BV(WDP2) | _BV(WDE)
    out     _SFR_IO_ADDR(WDTCR), r16

    /* Debug: print persistent_sram region contents
    ldi     XL, lo8(persistent_sram_magic_u16)
    clr     r16
    ldi     r17, 4
_dump_p_sram_loop:
    ld      r24, X+
    rcall   uart_put_hex_u8_blocking
    ldi     r24, ' '
    rcall   uart_putchar_blocking
    inc     r16
    cpse    r16, r17
    rjmp    _dump_p_sram_loop

    ldi     r24, '\t'
    rcall   uart_putchar_blocking
     */

    ldi     YL, lo8(reset_counter_u8)

    /* Validate persistent SRAM magic */
    ldi     XL, lo8(persistent_sram_magic_u16)
    ld      r7, X+
    ld      r8, X
    ldi     r16, lo8(PERSISTENT_SRAM_MAGIC)
    ldi     r17, hi8(PERSISTENT_SRAM_MAGIC)
    cp      r7, r16
    brne    _invalid_magic
    cp      r8, r17
    brne    _invalid_magic

    /* Load reset_count and validate its complement */
    ld      r7, Y+
    ld      r8, Y
    eor     r8, r7
    ldi     r20, 1
    add     r8, r20
    brcc    _invalid_magic

    inc     r7
    rjmp    _skip_invalid_magic

_invalid_magic:
    ldi     XL, lo8(persistent_sram_magic_u16)
    st      X+, r16
    st      X, r17
    clr     r7

_skip_invalid_magic:
    ldi     YL, lo8(reset_counter_u8)
    st      Y+, r7
    com     r7
    st      Y, r7

    /* PB2 = LED */
    sbi     _SFR_IO_ADDR(DDRB), DDB2
    sbi     _SFR_IO_ADDR(PORTB), PORTB2

    /* PB6 = SPI MISO */
    sbi     _SFR_IO_ADDR(DDRB), DDB6

    /* Enable SPI slave, using falling-edge INT0 as chip select */
    ldi     r16, _BV(USIWM0) | _BV(USICS1)
    out     _SFR_IO_ADDR(USICR), r16
    ldi     r16, _BV(ISC01)
    out     _SFR_IO_ADDR(MCUCR), r16
    ldi     r16, _BV(INT0)
    out     _SFR_IO_ADDR(GIMSK), r16

    /* Print boot message: "BOOT %x %c%c%c%c", reset_count, reset_cause & (1 << x) for x in [0,3] */
    ldi     ZL, lo8(boot_string_P)
    ldi     ZH, hi8(boot_string_P)
_boot_str_loop:
    lpm     r24, Z+
    cp      r24, r1
    breq    _boot_str_done
    rcall   uart_putchar_blocking
    rjmp    _boot_str_loop
_boot_str_done:

    com     r7
    mov     r24, r7
    rcall   uart_put_hex_u8_blocking

    lsl     r6
    ldi     r16, 1
    ldi     ZL, lo8(reset_cause_string_P)
    ldi     ZH, hi8(reset_cause_string_P)
_rc_str_loop:
    lpm     r24, Z+
    cp      r24, r1
    breq    _rc_str_done
    mov     r0, r16
    lsl     r16
    and     r0, r6
    brne    _skip_rc_char_clear
_rc_char_clear:
    ldi     r24, ' '
_skip_rc_char_clear:
    rcall   uart_putchar_blocking
    rjmp    _rc_str_loop

_rc_str_done:
    ldi     r24, '\n'
    rcall   uart_putchar_blocking

    /* Enable interrupts */
    sei

print_num_irqs:
    ldi     XL, lo8(num_spi_irqs_u8)
    ld      r24, X+
    ld      r25, X
    mov     r17, r24
    cp      r24, r25
    breq    _skip_print_num_irqs

    st      X, r24
    ldi     r24, '#'
    rcall   uart_putchar_blocking
    ldi     r24, ' '
    rcall   uart_putchar_blocking
    mov     r24, r17
    rcall   uart_put_hex_u8_blocking
    ldi     r24, '\n'
    rcall   uart_putchar_blocking
_skip_print_num_irqs:

/* Blink LED (PB2) at ~1 Hz (15 * 1/(8e6 / 1024))
    r6 = prev_timer_wrap_count
   r16 = loop counter */
led_outer_loop:
    sbi     _SFR_IO_ADDR(PINB), PINB2
    rcall   timer0_read_wrap_count_u32
    mov     r6, r22
    clr     r16

led_inner_loop:
    wdr
    rcall   timer0_read_wrap_count_u32
    cp      r6, r22
    breq    led_inner_loop

    mov     r6, r22
    inc     r16
    cpi     r16, 16
    brsh    print_num_irqs
    rjmp    led_inner_loop


/* Returns the number of times Timer0 has wrapped (as uint32_t) */
timer0_read_wrap_count_u32:
    ldi     XL, lo8(timer0_wrap_count_u32)
    ld      r22, X+
    ld      r23, X+
    ld      r24, X+
    ld      r25, X

    in      r0, _SFR_IO_ADDR(TIFR)
    sbrs    r0, TOV0
    rjmp    _no_overflow

_handle_overflow:
    ldi     r20, _BV(TOV0)
    out     _SFR_IO_ADDR(TIFR), r20
    ldi     r20, 1
    add     r22, r20
    adc     r23, r1
    adc     r24, r1
    adc     r25, r1
    ldi     XL, lo8(timer0_wrap_count_u32)
    st      X+, r22
    st      X+, r23
    st      X+, r24
    st      X+, r25

_no_overflow:
    ret


/* Transmit one character via UART, blocking until it is ready
   Inputs: r24 = char c                                        */
uart_putchar_blocking:
    sbis    _SFR_IO_ADDR(UCSRA), UDRE
    rjmp    uart_putchar_blocking
    out     _SFR_IO_ADDR(UDR), r24
    ret


/* Transmit a hex byte via UART, blocking (ex: B7)
   Inputs: r24 = uint8_t byte */
uart_put_hex_u8_blocking:
    mov     r25, r24
    andi    r25, 0xF         /* r25 = low nibble */
    swap    r24
    andi    r24, 0xF         /* r24 = high nibble */

    subi    r25, -'0'
    cpi     r25, ':'
    brlo    _skip_lo_adjust
    subi    r25, -7
_skip_lo_adjust:

    subi    r24, -'0'
    cpi     r24, ':'
    brlo    _skip_hi_adjust
    subi    r24, -7
_skip_hi_adjust:

    rcall   uart_putchar_blocking
    mov     r24, r25
    rcall   uart_putchar_blocking
    ret


/* Permanent register allocation: r2:r5, r18:r19
     r2 = saved SREG
     r3 = temporary
     r4 = TX byte
     r5 = RX byte
    r18 = loop counter */
/* TODO: allocation of Z register? */
/* TODO: add timeout based on Timer0 */
spi_handler:
    in      r2, _SFR_IO_ADDR(SREG)
    ldi     r18, 8
    ldi     ZL, lo8(spi_rx_buffer)

_spi_loop:
    ld      r4, Z
_spi_wait:
    sbic    _SFR_IO_ADDR(PIND), PIND2   /* break if nCS = 1 */
    rjmp    _spi_xfer_end
    sbis    _SFR_IO_ADDR(USISR), USIOIF
    rjmp    _spi_wait

    in      r5, _SFR_IO_ADDR(USIBR)
    out     _SFR_IO_ADDR(USIDR), r4
    st      Z+, r5
    dec     r18
    cpse    r18, r1
    rjmp    _spi_loop

_spi_xfer_end:
    sbis    _SFR_IO_ADDR(USISR), USIOIF
    rjmp    _spi_xfer_end
    out     _SFR_IO_ADDR(USIDR), r1
_spi_xfer_done:

    ldi     ZL, lo8(num_spi_irqs_u8)
    ld      r3, Z
    inc     r3
    st      Z, r3

    out     _SFR_IO_ADDR(SREG), r2
    reti
