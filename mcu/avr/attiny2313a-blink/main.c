#include <avr/io.h>
#include <avr/interrupt.h>
#include <util/delay.h>

#include <stdint.h>

#ifndef F_CPU
#error F_CPU not defined
#endif

#define SPI_NUM_DATA_BYTES ((uint8_t)2U)
#define SPI_MAX_TRANSFER_BYTES 4U

typedef struct {
    uint8_t cmd;
    uint8_t addr;
    uint8_t data[SPI_NUM_DATA_BYTES];
} spi_command_t;

volatile uint8_t gpio_irq_count;
volatile uint8_t spi_cmd_buffer[8U];

uint8_t spi_slave_transfer(uint8_t miso) {
    USIDR = miso;
    USISR = (1U << USIOIF);
    while ((USISR & (1U << USIOIF)) == 0U) {
    }
    return USIBR;
}

ISR(INT0_vect) {
    while (!(USISR & _BV(USIOIF))) {
    }

    spi_cmd_buffer[0] = USIBR;
    spi_cmd_buffer[1] = spi_slave_transfer(0);

    // if (spi_cmd_buffer[0] == 7) {
    //     spi_cmd_buffer[2] = 77;
    //     spi_cmd_buffer[3] = 99;
    // } else {
    //     spi_cmd_buffer[2] = 0x10;
    //     spi_cmd_buffer[3] = 0x12;
    // }

    spi_cmd_buffer[2] = spi_slave_transfer(spi_cmd_buffer[0]);
    spi_cmd_buffer[3] = spi_slave_transfer(spi_cmd_buffer[1]);

    USIDR = 0;
    USISR = _BV(USIOIF);

    gpio_irq_count++;
}

// Initialize the UART at 250 kbps from 8 MHz system clock
void uart_init(void) {
    UBRRH = 0U;
    UBRRL = 1U;
    UCSRA = 0U;
    UCSRB = _BV(RXEN) | _BV(TXEN);
    UCSRC = _BV(UCSZ1) | _BV(UCSZ0);
}

void uart_putchar(uint8_t byte) {
    while ((UCSRA & _BV(UDRE)) == 0U) {
    }
    UDR = byte;
}

int uart_getchar(void) {
    if ((UCSRA & _BV(RXC)) == 0U) {
        return -1;
    }
    return (int)UDR;
}

char to_hex_nibble(uint8_t nibble) {
    return (nibble > 9) ? (nibble - 10 + 'A') : (nibble + '0');
}

void print_hex(uint8_t number) {
    uart_putchar(to_hex_nibble(number >> 4U));
    uart_putchar(to_hex_nibble(number & 0x0FU));
}

int main(void) {
    uint8_t irq_count_prev = 0U;

    // 8 MHz system clock by dividing the 16 MHz crystal by 2
    CLKPR = (1U << CLKPCE);
    CLKPR = (1U << CLKPS0);

    // Enable Port B outputs: LED (PB2), SPI MISO (PB6)
    DDRB = (1U << 2) | (1U << 6);

    uart_init();

    // Enable the SPI slave
    USIDR = 0;
    USICR = (1U << USIWM0) | (1U << USICS1);
    USISR = _BV(USIOIF);

    // Enable falling edge INT0 interrupt
    MCUCR = (1U << ISC01);
    GIMSK = (1U << INT0);
    sei();

    while (1) {
        for (int i = 0; i < 100; i++) {
            PORTB |= (1U << 2U);
            _delay_ms(3);
            PORTB &= ~(1U << 2U);
            _delay_ms(2);
        }
        _delay_ms(500);

        if (irq_count_prev != gpio_irq_count) {
            irq_count_prev = gpio_irq_count;
            uart_putchar('#');
            print_hex(irq_count_prev);
            uart_putchar('\n');
        }
    }
    return 0;
}
