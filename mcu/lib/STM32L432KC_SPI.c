// STM32L432KC_SPI.c
// Huanhuan Huang
// huahuang@hmc.edu
// 10/13/2026
// SPI implementation
#include "stm32l432xx.h"
#include "STM32L432KC_GPIO.h"
#include "STM32L432KC_SPI.h"
#include "main.h"

void initSPI(int br, int cpol, int cpha){
    
    // write GPIO
    pinMode(MOSI_PIN, GPIO_ALT);
    pinMode(SCK_PIN, GPIO_ALT);
    pinMode(CS_PIN, GPIO_OUTPUT);
    pinMode(DC_PIN, GPIO_OUTPUT);
    pinMode(BL_PIN, GPIO_OUTPUT);
    pinMode(RST_PIN, GPIO_OUTPUT);

    GPIOB->AFR[0] |= _VAL2FLD(GPIO_AFRL_AFSEL3, 0b101); // configure PB3 to SCK
    GPIOB->AFR[0] |= _VAL2FLD(GPIO_AFRL_AFSEL5, 0b101); // configure PB5 to MOSI
    
    SPI1->CR1 = 0; // clear all bits
    // CR1
    SPI1->CR1 |= _VAL2FLD(SPI_CR1_BR, br); // set baud rate

    SPI1->CR1 |= _VAL2FLD(SPI_CR1_CPOL, cpol); // set CPOL
    SPI1->CR1 |= _VAL2FLD(SPI_CR1_CPHA, cpha); // set CPHA

    SPI1->CR1 |= _VAL2FLD(SPI_CR1_MSTR, 1); // set as master

    // CR2
    SPI1->CR2 |= _VAL2FLD(SPI_CR2_DS, 0b0111); // set data size to 8 bits
    SPI1->CR2 |= _VAL2FLD(SPI_CR2_SSOE, 1); // set SSOE to 1
    SPI1->CR2 |= _VAL2FLD(SPI_CR2_FRXTH, 1); // frxth

    SPI1->CR1 |= _VAL2FLD(SPI_CR1_SPE, 1); // SPI enable
}

void spiSend(char send){
    while(!(SPI1->SR & SPI_SR_TXE)); // wait until txe is empty
    *((volatile char *) (&SPI1->DR)) = send; 
    while(SPI1->SR & SPI_SR_FTLVL);
    while(SPI1->SR & SPI_SR_BSY);
}