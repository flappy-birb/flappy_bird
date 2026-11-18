// ST7789.h
// Huanhuan Huang
// huahuang@hmc.edu
// 11/14/2026
// Header for ST7789 display functions

// ST7789.h
// Header for ST7789 display functions

#ifndef ST7789_H
#define ST7789_H

#include <stdint.h>
#include "STM32L432KC.h"

#define SLPOUT 0x11
#define DISPOFF 0x28
#define DISPON 0x29
#define COLMOD 0x3A
#define MADCTL 0x36
#define CASET 0x2A
#define RASET 0x2B
#define RAMWR 0x2C
///////////////////////////////////////////////////////////////////////////////
// Function prototypes
///////////////////////////////////////////////////////////////////////////////

void initST7789(TIM_TypeDef * TIMx);
void writePixelBlock(int Xs, int Xe, int Ys, int Ye, int color);
void writeFlappyBird(int height);
void writePipe(int height, int pos);
void writeGround();
void updateFrame(int oldHeight, int newHeight);
void updateScore(int score);
void getPixelDigit(char digit, int center, int top);

#endif