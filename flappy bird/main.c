#include "STM32L432KC.h"
#include <stdio.h>
#include <stdint.h>

#define FRAME_HDR 0xA5u
#define FRAME_TRL 0x5Au
#define FRAME_LEN 8u

static int parse_frame_byte(uint8_t b, uint16_t *freq_hz) {
    static uint8_t buf[FRAME_LEN];
    static uint8_t n = 0;

    if (n == 0 && b != FRAME_HDR) return 0;

    buf[n++] = b;
    if (n < FRAME_LEN) return 0;

    if (buf[FRAME_LEN - 1] == FRAME_TRL) {
        *freq_hz = (uint16_t)((buf[5] << 8) | buf[6]);
        n = 0;
        return 1;
    }

    // Bad trailer: shift to next 0xA5 header in-place
    uint8_t start = 1;
    while (start < FRAME_LEN && buf[start] != FRAME_HDR) start++;
    n = FRAME_LEN - start;
    for (uint8_t i = 0; i < n; i++) buf[i] = buf[start + i];
    return 0;
}

int main(void) {
    USART_TypeDef *fpga_uart = initUSART(USART1_ID, 115200);
    setvbuf(stdout, NULL, _IONBF, 0);

    printf("Starting FFT Frequency Monitor...\r\n");

    uint16_t freq_hz;
    for (;;) {
        if (fpga_uart->ISR & (USART_ISR_ORE | USART_ISR_FE | USART_ISR_NE)) {
            fpga_uart->ICR = USART_ICR_ORECF | USART_ICR_FECF | USART_ICR_NCF;
        }

        if (fpga_uart->ISR & USART_ISR_RXNE) {
            uint8_t b = (uint8_t)readChar(fpga_uart);
            if (parse_frame_byte(b, &freq_hz)) {
                printf("Measured Frequency: %u Hz\r\n", freq_hz);
            }
        }
    }
}