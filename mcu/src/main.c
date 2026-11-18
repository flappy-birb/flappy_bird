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

int main(void) {
  configureFlash();
  configureClock();

  gpioEnable(GPIO_PORT_A);
  gpioEnable(GPIO_PORT_B);
  gpioEnable(GPIO_PORT_C);
  
  RCC->APB2ENR |= (RCC_APB2ENR_TIM15EN);
  initTIM(TIM15);
  
  USART_TypeDef * USART = initUSART(USART1_ID, 125000);

  RCC->APB2ENR |= (RCC_APB2ENR_SPI1EN);
  initSPI(0b101, 0, 0);
  initST7789(TIM15);
  writeGround();
  writeFlappyBird(100);
  int oldHeight = 100;
  int newHeight = 150;
  int score = 0;
  int pipePos = 320;
  int pipeHeight = 80;
  writePipe(pipeHeight, pipePos);

  while(1) {
    // Main loop
    delay_millis(TIM15, 500);
    updateFrame(oldHeight, newHeight);
    updateScore(score);
    updatePipe(pipeHeight, pipePos);
    int temp = oldHeight;
    oldHeight = newHeight;
    newHeight = temp; 
    score++;
    pipePos--;
    if(pipePos < -25) {
      pipePos = 320;
      pipeHeight = 38 + (rand() % 161);
    }
  }
}
