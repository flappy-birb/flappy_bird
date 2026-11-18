/*
Author: Huanhuan Huang
Email: huahuang@hmc.edu
Date: 11/14/2026
*/


#include <string.h>
#include <stdlib.h>
#include <stdio.h>
#include "main.h"
#include "ST7789.h"

/////////////////////////////////////////////////////////////////
// Provided Constants and Functions
/////////////////////////////////////////////////////////////////

/////////////////////////////////////////////////////////////////
// Solution Functions
/////////////////////////////////////////////////////////////////

int main(void) {
  configureFlash();
  configureClock();

  gpioEnable(GPIO_PORT_A);
  gpioEnable(GPIO_PORT_B);
  gpioEnable(GPIO_PORT_C);
  
  RCC->APB2ENR |= (RCC_APB2ENR_TIM15EN);
  initTIM(TIM15);
  
  //   USART_TypeDef * USART = initUSART(USART1_ID, 125000);

  RCC->APB2ENR |= (RCC_APB2ENR_SPI1EN);
  initSPI(0b101, 0, 0);
  initST7789(TIM15);
  writeGround();
  writeFlappyBird(100);
  writePipe(80, 170);
  int score = 245;
  updateScore(score);
}
