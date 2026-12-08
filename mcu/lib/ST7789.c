// ST7789.c
// Huanhuan Huang
// huahuang@hmc.edu
// 11/14/2026
// Implementation for ST7789 display functions
#include <stdint.h>
#include <stdio.h>
#include "ST7789.h"
#include "STM32L432KC_SPI.h"
#include "STM32L432KC_GPIO.h"
#include "main.h"

void initST7789(TIM_TypeDef * TIMx){
    digitalWrite(BL_PIN, PIO_HIGH); // set backlight on
    digitalWrite(CS_PIN, PIO_HIGH);
    digitalWrite(RST_PIN, PIO_LOW); // set reset pin to low
    delay_millis(TIMx, 10); // wait for 10 milliseconds
    digitalWrite(RST_PIN, PIO_HIGH); // set reset pin to high
    delay_millis(TIMx, 120); // wait for 120 milliseconds

    digitalWrite(CS_PIN, PIO_LOW);
    digitalWrite(DC_PIN, PIO_LOW); // set to command mode
    spiSend(DISPOFF); // turn off display
    spiSend(SLPOUT);
    delay_millis(TIMx, 120); // wait for 10 milliseconds after sleep out
    spiSend(COLMOD);
    digitalWrite(DC_PIN, PIO_HIGH); // set to data mode
    spiSend(0x55); // set color mode to 16-bit (RGB565)
    digitalWrite(DC_PIN, PIO_LOW); // set to command mode
    spiSend(MADCTL);
    digitalWrite(DC_PIN, PIO_HIGH); // set to data mode
    spiSend(0x40); // set memory access control
    digitalWrite(DC_PIN, PIO_LOW); // set to command mode
    spiSend(DISPON); // turn on display
    digitalWrite(DC_PIN, PIO_HIGH); // set to data mode
    delay_millis(TIMx, 10); // wait for 10 milliseconds
    digitalWrite(CS_PIN, PIO_HIGH);
    writePixelBlock(0, 239, 0, 319, 0); // clear the entire display with black
}

void writePixelBlock(int Xs, int Xe, int Ys, int Ye, int color){
    // chip select
    digitalWrite(CS_PIN, PIO_LOW);
    digitalWrite(DC_PIN, PIO_LOW); // set to command mode
    spiSend(CASET);
    digitalWrite(DC_PIN, PIO_HIGH); // set to data mode
    spiSend((Xs>>8)&0xFF);
    spiSend(Xs&0xFF);
    spiSend((Xe>>8)&0xFF);
    spiSend(Xe&0xFF);
    digitalWrite(DC_PIN, PIO_LOW); // set to command mode
    spiSend(RASET);
    digitalWrite(DC_PIN, PIO_HIGH); // set to data mode
    spiSend((Ys>>8)&0xFF);
    spiSend(Ys&0xFF);
    spiSend((Ye>>8)&0xFF);
    spiSend(Ye&0xFF);
    digitalWrite(DC_PIN, PIO_LOW); // set to command mode
    spiSend(RAMWR); // start writing memory
    digitalWrite(DC_PIN, PIO_HIGH); // set to data mode
    for(int i = 0; i < (Xe-Xs+1)*(Ye-Ys+1); i++){
        spiSend((color>>8)&0xFF);
        spiSend(color&0xFF);
    }
    // disable chip select
    digitalWrite(CS_PIN, PIO_HIGH);
}

void writeFlappyBird(int height){
    // Implementation for writing the flappy bird sprite at the given height
    writePixelBlock(height-4, height+1, 94, 95, 0xFFFF);
    writePixelBlock(height+2, height+3, 96, 97, 0xFFFF);
    writePixelBlock(height-6, height-5, 96, 103, 0xFFFF);
    writePixelBlock(height+4, height+5, 98, 103, 0xFFFF);
    writePixelBlock(height+6, height+7, 98, 99, 0xFFFF);
    writePixelBlock(height-8, height-7, 100, 101, 0xFFFF);
    writePixelBlock(height+8, height+9, 100, 103, 0xFFFF);
    writePixelBlock(height-10, height-9, 102, 105, 0xFFFF);
    writePixelBlock(height-4, height -3, 104, 105, 0xFFFF);
    writePixelBlock(height+2, height+3, 104, 105, 0xFFFF);
    writePixelBlock(height+10, height+11, 104, 113, 0xFFFF);
    writePixelBlock(height-12, height-11, 106, 117, 0xFFFF);
    writePixelBlock(height-2, height+1, 106, 107, 0xFFFF);
    writePixelBlock(height-8, height-3, 110, 111, 0xFFFF);
    writePixelBlock(height+4, height+5, 110, 111, 0xFFFF);
    writePixelBlock(height-10, height-9, 112, 113, 0xFFFF);
    writePixelBlock(height-2, height-1, 112, 113, 0xFFFF);
    writePixelBlock(height+2, height+3, 112, 113, 0xFFFF);
    writePixelBlock(height+6, height+7, 112, 113, 0xFFFF);
    writePixelBlock(height, height+1, 114, 125, 0xFFFF);
    writePixelBlock(height+4, height+5, 114, 125, 0xFFFF);
    writePixelBlock(height+8, height+9, 114, 125, 0xFFFF);
    writePixelBlock(height-10, height-9, 118, 119, 0xFFFF);
    writePixelBlock(height-6, height-3, 118, 119, 0xFFFF);
    writePixelBlock(height-8, height-7, 120, 121, 0xFFFF);
    writePixelBlock(height-6, height-1, 122, 123, 0xFFFF);
    writePixelBlock(height+6, height+7, 124, 125, 0xFFFF);
    writePixelBlock(height+2, height+3, 126, 127, 0xFFFF);

    writePixelBlock(height+4, height+5, 112, 113, ~(0xFA49));
    writePixelBlock(height+2, height+3, 114, 125, ~(0xFA49));
    writePixelBlock(height+6, height+7, 114, 123, ~(0xFA49));

    writePixelBlock(height+6, height+7, 100, 111, ~(0xFE89));
    writePixelBlock(height+4, height+5, 104, 109, ~(0xFE89));
    writePixelBlock(height+8, height+9, 104, 113, ~(0xFE89));

    writePixelBlock(height-8, height-7, 106, 109, ~(0xFF11));
    writePixelBlock(height-6, height-5, 104, 109, ~(0xFF11));
    writePixelBlock(height-4, height-3, 106, 109, ~(0xFF11));
    writePixelBlock(height-2, height-1, 108, 111, ~(0xFF11));
    writePixelBlock(height, height+1, 96, 97, ~(0xFF11));
    writePixelBlock(height, height+1, 104, 105, ~(0xFF11));
    writePixelBlock(height, height+1, 108, 113, ~(0xFF11));
    writePixelBlock(height+2, height+3, 98, 103, ~(0xFF11));
    writePixelBlock(height+2, height+3, 106, 111, ~(0xFF11));

    writePixelBlock(height-10, height-9, 106, 111, ~(0xFF99));
    writePixelBlock(height-8, height-7, 102, 105, ~(0xFF99));
    writePixelBlock(height-4, height-3, 96, 103, ~(0xFF99));
    writePixelBlock(height-2, height-1, 96, 105, ~(0xFF99));
    writePixelBlock(height, height+1, 98, 103, ~(0xFF99));

    writePixelBlock(height-6, height-3, 112, 113, ~(0xF7BE));

    writePixelBlock(height-10, height-1, 114, 117, 0);
    writePixelBlock(height-8, height-7, 112, 113, 0);
    writePixelBlock(height-8, height-7, 118, 119, 0);
    writePixelBlock(height-2, height-1, 118, 119, 0);
    writePixelBlock(height-6, height-1, 120, 121, 0);
}

void writeGround(){
    writePixelBlock(206, 239, 0, 319, ~(0xF64E));
    writePixelBlock(205, 205, 0, 319, 0xFFFF);
    writePixelBlock(199, 199, 0, 319, 0xFFFF);
    for (int i = 0; i<20; i++){
        writePixelBlock(200, 204, i*16, i*16, 0xFFFF);
        writePixelBlock(200,200,i*16+1, (i+1)*16-1, ~(0xE7B6));
        writePixelBlock(201, 204, i*16+1, i*16+6, ~(0x9EC4));
        writePixelBlock(201, 204, i*16+7, i*16+15, ~(0x1640));
    }
}

void writePipe(int height, int pos){
    // Implementation for writing the pipe sprite at the given height and position
    // top pipe
    writePixelBlock(0, height-37, pos+1, pos+1, 0xFFFF);
    writePixelBlock(0, height-37, pos+2, pos+2, ~(0x9EC4));
    writePixelBlock(0, height-37, pos+3, pos+3, ~(0xE7B6));
    writePixelBlock(0, height-37, pos+4, pos+6, ~(0x9EC4));
    writePixelBlock(0, height-37, pos+7, pos+7, ~(0x1640));
    writePixelBlock(0, height-37, pos+8, pos+8, ~(0x9EC4));
    writePixelBlock(0, height-37, pos+9, pos+19, ~(0x1640));
    writePixelBlock(0, height-37, pos+20, pos+20, ~(0x0C00));
    writePixelBlock(0, height-37, pos+21, pos+21, ~(0x1640));
    writePixelBlock(0, height-37, pos+22, pos+23, ~(0x0C00));
    writePixelBlock(0, height-37, pos+24, pos+24, 0xFFFF);

    writePixelBlock(height-36, height-36, pos+1, pos+24, 0xFFFF);
    writePixelBlock(height-25, height-25, pos+1, pos+24, 0xFFFF);
    writePixelBlock(height-35, height-26, pos, pos, 0xFFFF);
    writePixelBlock(height-35, height-26, pos+25, pos+25, 0xFFFF);
    writePixelBlock(height-35, height-35, pos+1, pos+24, ~(0x0C00));
    writePixelBlock(height-34, height-27, pos+1, pos+1, ~(0x9EC4));
    writePixelBlock(height-34, height-27, pos+2, pos+2, ~(0xE7B6));
    writePixelBlock(height-34, height-27, pos+3, pos+4, ~(0x9EC4));
    writePixelBlock(height-34, height-27, pos+5, pos+5, ~(0x1640));
    writePixelBlock(height-34, height-27, pos+6, pos+6, ~(0x9EC4));
    writePixelBlock(height-34, height-27, pos+7, pos+20, ~(0x1640));
    writePixelBlock(height-34, height-27, pos+21, pos+21, ~(0x0C00));
    writePixelBlock(height-34, height-27, pos+22, pos+22, ~(0x1640));
    writePixelBlock(height-34, height-27, pos+23, pos+24, ~(0x0C00));
    writePixelBlock(height-26, height-26, pos+1, pos+1, ~(0x1640));
    writePixelBlock(height-26, height-26, pos+2, pos+2, ~(0x9EC4));
    writePixelBlock(height-26, height-26, pos+3, pos+14, ~(0xE7B6));
    writePixelBlock(height-26, height-26, pos+15, pos+15, ~(0x9EC4));
    writePixelBlock(height-26, height-26, pos+16, pos+16, ~(0xE7B6));
    writePixelBlock(height-26, height-26, pos+17, pos+22, ~(0x9EC4));
    writePixelBlock(height-26, height-26, pos+23, pos+23, ~(0x1640));
    writePixelBlock(height-26, height-26, pos+24, pos+24, ~(0x0C00));

    // bottom pipe
    writePixelBlock(height+37, 198, pos+1, pos+1, 0xFFFF);
    writePixelBlock(height+37, 198, pos+2, pos+2, ~(0x9EC4));
    writePixelBlock(height+37, 198, pos+3, pos+3, ~(0xE7B6));
    writePixelBlock(height+37, 198, pos+4, pos+6, ~(0x9EC4));
    writePixelBlock(height+37, 198, pos+7, pos+7, ~(0x1640));
    writePixelBlock(height+37, 198, pos+8, pos+8, ~(0x9EC4));
    writePixelBlock(height+37, 198, pos+9, pos+19, ~(0x1640));
    writePixelBlock(height+37, 198, pos+20, pos+20, ~(0x0C00));
    writePixelBlock(height+37, 198, pos+21, pos+21, ~(0x1640));
    writePixelBlock(height+37, 198, pos+22, pos+23, ~(0x0C00));
    writePixelBlock(height+37, 198, pos+24, pos+24, 0xFFFF);

    writePixelBlock(height+36, height+36, pos+1, pos+24, 0xFFFF);
    writePixelBlock(height+25, height+25, pos+1, pos+24, 0xFFFF);
    writePixelBlock(height+26, height+35, pos, pos, 0xFFFF);
    writePixelBlock(height+26, height+35, pos+25, pos+25, 0xFFFF);
    writePixelBlock(height+35, height+35, pos+1, pos+24, ~(0x0C00));
    writePixelBlock(height+27, height+34, pos+1, pos+1, ~(0x9EC4));
    writePixelBlock(height+27, height+34, pos+2, pos+2, ~(0xE7B6));
    writePixelBlock(height+27, height+34, pos+3, pos+4, ~(0x9EC4));
    writePixelBlock(height+27, height+34, pos+5, pos+5, ~(0x1640));
    writePixelBlock(height+27, height+34, pos+6, pos+6, ~(0x9EC4));
    writePixelBlock(height+27, height+34, pos+7, pos+20, ~(0x1640));
    writePixelBlock(height+27, height+34, pos+21, pos+21, ~(0x0C00));
    writePixelBlock(height+27, height+34, pos+22, pos+22, ~(0x1640));
    writePixelBlock(height+27, height+34, pos+23, pos+24, ~(0x0C00));
    writePixelBlock(height+26, height+26, pos+1, pos+1, ~(0x1640));
    writePixelBlock(height+26, height+26, pos+2, pos+2, ~(0x9EC4));
    writePixelBlock(height+26, height+26, pos+3, pos+14, ~(0xE7B6));
    writePixelBlock(height+26, height+26, pos+15, pos+15, ~(0x9EC4));
    writePixelBlock(height+26, height+26, pos+16, pos+16, ~(0xE7B6));
    writePixelBlock(height+26, height+26, pos+17, pos+22, ~(0x9EC4));
    writePixelBlock(height+26, height+26, pos+23, pos+23, ~(0x1640));
    writePixelBlock(height+26, height+26, pos+24, pos+24, ~(0x0C00));
}

void updatePipe(int height, int pos, int digits) {
    // The score owns rows 0..31, so pipe columns under the score digits start
    // at row 32 instead of 0. Score digits are 22 px wide, centered on column 160.
    int scoreLeft  = 160 - 11*digits - pos;      // first score column, relative to the pipe
    int scoreRight = 160 + 11*digits - 1 - pos;  // last score column, relative to the pipe
    int startRow[26];
    for (int k = 0; k < 26; k++) {
        startRow[k] = (k >= scoreLeft && k <= scoreRight) ? 32 : 0;
    }

    // Implementation for updating the pipe display
    // top pipe
    writePixelBlock(height-25, height-25, pos+1, pos+1, 0xFFFF);
    writePixelBlock(height-25, height-25, pos+25, pos+25, 0);
    writePixelBlock(height-35, height-26, pos, pos, 0xFFFF);
    writePixelBlock(startRow[1], height-36, pos+1, pos+1, 0xFFFF);
    writePixelBlock(height-26, height-26, pos+1, pos+1, ~(0x1640));
    writePixelBlock(height-26, height-26, pos+2, pos+2, ~(0x9EC4));
    writePixelBlock(height-26, height-26, pos+3, pos+3, ~(0xE7B6));
    writePixelBlock(height-26, height-26, pos+15, pos+15, ~(0x9EC4));
    writePixelBlock(height-26, height-26, pos+16, pos+16, ~(0xE7B6));
    writePixelBlock(height-26, height-26, pos+17, pos+17, ~(0x9EC4));
    writePixelBlock(height-26, height-26, pos+23, pos+23, ~(0x1640));
    writePixelBlock(height-26, height-26, pos+24, pos+24, ~(0x0C00));

    writePixelBlock(height-34, height-27, pos+1, pos+1, ~(0x9EC4));
    writePixelBlock(height-34, height-27, pos+2, pos+2, ~(0xE7B6));
    writePixelBlock(height-34, height-27, pos+3, pos+3, ~(0x9EC4));
    writePixelBlock(height-34, height-27, pos+5, pos+5, ~(0x1640));
    writePixelBlock(height-34, height-27, pos+6, pos+6, ~(0x9EC4));
    writePixelBlock(height-34, height-27, pos+7, pos+7, ~(0x1640));
    writePixelBlock(height-34, height-27, pos+21, pos+21, ~(0x0C00));
    writePixelBlock(height-34, height-27, pos+22, pos+22, ~(0x1640));
    writePixelBlock(height-34, height-27, pos+23, pos+23, ~(0x0C00));
    writePixelBlock(height-34, height-27, pos+25, pos+25, 0xFFFF);

    writePixelBlock(startRow[2], height-37, pos+2, pos+2, ~(0x9EC4));
    writePixelBlock(startRow[3], height-37, pos+3, pos+3, ~(0xE7B6));
    writePixelBlock(startRow[4], height-37, pos+4, pos+4, ~(0x9EC4));
    writePixelBlock(startRow[7], height-37, pos+7, pos+7, ~(0x1640));
    writePixelBlock(startRow[8], height-37, pos+8, pos+8, ~(0x9EC4));
    writePixelBlock(startRow[9], height-37, pos+9, pos+9, ~(0x1640));
    writePixelBlock(startRow[20], height-37, pos+20, pos+20, ~(0x0C00));
    writePixelBlock(startRow[21], height-37, pos+21, pos+21, ~(0x1640));
    writePixelBlock(startRow[22], height-37, pos+22, pos+22, ~(0x0C00));

    writePixelBlock(height-35, height-26, pos+25, pos+25, 0xFFFF);
    writePixelBlock(height-35, height-26, pos+26, pos+26, 0);
    writePixelBlock(startRow[1], height-36, pos+1, pos+1, 0xFFFF);
    writePixelBlock(startRow[24], height-37, pos+24, pos+24, 0xFFFF);
    writePixelBlock(startRow[25], height-36, pos+25, pos+25, 0);

    // bottom pipe
    writePixelBlock(height+25, height+25, pos+1, pos+1, 0xFFFF);
    writePixelBlock(height+25, height+25, pos+25, pos+25, 0);
    writePixelBlock(height+26, height+35, pos, pos, 0xFFFF);
    writePixelBlock(height+36, 198, pos+1, pos+1, 0xFFFF);
    writePixelBlock(height+26, height+26, pos+1, pos+1, ~(0x1640));
    writePixelBlock(height+26, height+26, pos+2, pos+2, ~(0x9EC4));
    writePixelBlock(height+26, height+26, pos+3, pos+3, ~(0xE7B6));
    writePixelBlock(height+26, height+26, pos+15, pos+15, ~(0x9EC4));
    writePixelBlock(height+26, height+26, pos+16, pos+16, ~(0xE7B6));
    writePixelBlock(height+26, height+26, pos+17, pos+17, ~(0x9EC4));
    writePixelBlock(height+26, height+26, pos+23, pos+23, ~(0x1640));
    writePixelBlock(height+26, height+26, pos+24, pos+24, ~(0x0C00));

    writePixelBlock(height+27, height+34, pos+1, pos+1, ~(0x9EC4));
    writePixelBlock(height+27, height+34, pos+2, pos+2, ~(0xE7B6));
    writePixelBlock(height+27, height+34, pos+3, pos+3, ~(0x9EC4));
    writePixelBlock(height+27, height+34, pos+5, pos+5, ~(0x1640));
    writePixelBlock(height+27, height+34, pos+6, pos+6, ~(0x9EC4));
    writePixelBlock(height+27, height+34, pos+7, pos+7, ~(0x1640));
    writePixelBlock(height+27, height+34, pos+21, pos+21, ~(0x0C00));
    writePixelBlock(height+27, height+34, pos+22, pos+22, ~(0x1640));
    writePixelBlock(height+27, height+34, pos+23, pos+23, ~(0x0C00));
    writePixelBlock(height+27, height+34, pos+25, pos+25, 0xFFFF);

    writePixelBlock(height+37, 198, pos+2, pos+2, ~(0x9EC4));
    writePixelBlock(height+37, 198, pos+3, pos+3, ~(0xE7B6));
    writePixelBlock(height+37, 198, pos+4, pos+4, ~(0x9EC4));
    writePixelBlock(height+37, 198, pos+7, pos+7, ~(0x1640));
    writePixelBlock(height+37, 198, pos+8, pos+8, ~(0x9EC4));
    writePixelBlock(height+37, 198, pos+9, pos+9, ~(0x1640));
    writePixelBlock(height+37, 198, pos+20, pos+20, ~(0x0C00));
    writePixelBlock(height+37, 198, pos+21, pos+21, ~(0x1640));
    writePixelBlock(height+37, 198, pos+22, pos+22, ~(0x0C00));

    writePixelBlock(height+26, height+35, pos+25, pos+25, 0xFFFF);
    writePixelBlock(height+26, height+35, pos+26, pos+26, 0);
    writePixelBlock(height+36, 198, pos+1, pos+1, 0xFFFF);
    writePixelBlock(height+37, 198, pos+24, pos+24, 0xFFFF);
    writePixelBlock(height+36, 198, pos+25, pos+25, 0);
}

void updateFrame(int oldHeight, int newHeight){
    // Implementation for updating the display frame
    writePixelBlock(oldHeight-12, oldHeight+11, 94, 127, 0);
    writeFlappyBird(newHeight);
}

void updateScore(int score){
    // Implementation for updating the score display
    int top = 0;
    char scoreStr[12];
    snprintf(scoreStr, sizeof(scoreStr), "%d", score);
    if (score < 10) {
        // one digit score
        getPixelDigit(scoreStr[0], 160, top);
    } else if (score < 100) {
        // two digit score
        getPixelDigit(scoreStr[0], 149, top);
        getPixelDigit(scoreStr[1], 171, top);
    } else {
        // three digit score
        getPixelDigit(scoreStr[0], 138, top);
        getPixelDigit(scoreStr[1], 160, top);
        getPixelDigit(scoreStr[2], 182, top);
    }
}

void getPixelDigit(char digit, int center, int top) {
    // Implementation for getting pixel representation of a digit
    if (digit == '0'){
        writePixelBlock(top, top+1, center-11, center+7, 0xFFFF);
        writePixelBlock(top+2, top+29, center-11, center-10, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+28, top+31, center-9, center+6, 0xFFFF);
        writePixelBlock(top+2, top+27, center-9, center+6, 0);
        writePixelBlock(top+8, top+21, center-3, center-2, 0xFFFF);
    } else if (digit == '1'){
        writePixelBlock(top, top+1, center-5, center+7, 0xFFFF);
        writePixelBlock(top+2, top+9, center-5, center-4, 0xFFFF);
        writePixelBlock(top+8, top+9, center-5, center, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+10, top+29, center-1, center, 0xFFFF);
        writePixelBlock(top+28, top+31, center+1, center+6, 0xFFFF);
        writePixelBlock(top+2, top+7, center-3, center, 0);
        writePixelBlock(top+2, top+27, center+1, center+6, 0);
        writePixelBlock(top, top+31, center-11, center-6, 0);
        writePixelBlock(top+10, top+31, center-5, center-2, 0);
        writePixelBlock(top+30, top+31, center-1, center, 0);
    } else if (digit == '2') {
        writePixelBlock(top, top+1, center-11, center+7, 0xFFFF);
        writePixelBlock(top+2, top+29, center-11, center-10, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+28, top+31, center-9, center+6, 0xFFFF);
        writePixelBlock(top+2, top+27, center-9, center+6, 0);
        writePixelBlock(top+8, top+9, center-9, center-2, 0xFFFF);
        writePixelBlock(top+18, top+19, center-1, center+6, 0xFFFF);
    } else if (digit == '3') {
        writePixelBlock(top, top+1, center-11, center+7, 0xFFFF);
        writePixelBlock(top+2, top+29, center-11, center-10, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+28, top+31, center-9, center+6, 0xFFFF);
        writePixelBlock(top+2, top+27, center-9, center+6, 0);
        writePixelBlock(top+10, top+11, center-9, center-2, 0xFFFF);
        writePixelBlock(top+18, top+19, center-9, center-2, 0xFFFF);
    } else if (digit == '4') {
        writePixelBlock(top, top+1, center-11, center+7, 0xFFFF);
        writePixelBlock(top+2, top+19, center-11, center-10, 0xFFFF);
        writePixelBlock(top+18, top+21, center-9, center-2, 0xFFFF);
        writePixelBlock(top+22, top+29, center-5, center-2, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+28, top+31, center-1, center+8, 0xFFFF);
        writePixelBlock(top+2, top+17, center-9, center-2, 0);
        writePixelBlock(top+2, top+27, center-1, center+6, 0);
        writePixelBlock(top+2, top+9, center-3, center-2, 0xFFFF);
        writePixelBlock(top+20, top+31, center-11, center-10, 0);
        writePixelBlock(top+22, top+31, center-9, center-6, 0);
        writePixelBlock(top+30, top+31, center-5, center-2, 0);
    } else if (digit == '5') {
        writePixelBlock(top, top+1, center-11, center+7, 0xFFFF);
        writePixelBlock(top+2, top+29, center-11, center-10, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+28, top+31, center-9, center+6, 0xFFFF);
        writePixelBlock(top+2, top+27, center-9, center+6, 0);
        writePixelBlock(top+8, top+9, center-1, center+6, 0xFFFF);
        writePixelBlock(top+18, top+19, center-9, center-2, 0xFFFF);
    } else if (digit == '6'){
        writePixelBlock(top, top+1, center-11, center+7, 0xFFFF);
        writePixelBlock(top+2, top+29, center-11, center-10, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+28, top+31, center-9, center+6, 0xFFFF);
        writePixelBlock(top+2, top+27, center-9, center+6, 0);
        writePixelBlock(top+8, top+9, center-1, center+6, 0xFFFF);
        writePixelBlock(top+18, top+19, center-1, center, 0xFFFF);
    } else if (digit == '7') {
        writePixelBlock(top, top+1, center-11, center+7, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+2, top+9, center-11, center-10, 0xFFFF);
        writePixelBlock(top+10, top+13, center-9, center-4, 0xFFFF);
        writePixelBlock(top+28, top+31, center-1, center+6, 0xFFFF);
        writePixelBlock(top+2, top+9, center-9, center+6, 0);
        writePixelBlock(top+10, top+27, center-1, center+6, 0);
        writePixelBlock(top+6, top+29, center-3, center-2, 0xFFFF);
        writePixelBlock(top+12, top+31, center-11, center-10, 0);
        writePixelBlock(top+14, top+31, center-9, center-4, 0);
        writePixelBlock(top+30, top+31, center-3, center-2, 0);
    } else if (digit == '8') {
        writePixelBlock(top, top+1, center-11, center+7, 0xFFFF);
        writePixelBlock(top+2, top+29, center-11, center-10, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+28, top+31, center-9, center+6, 0xFFFF);
        writePixelBlock(top+2, top+27, center-9, center+6, 0);
        writePixelBlock(top+10, top+11, center-3, center-2, 0xFFFF);
        writePixelBlock(top+18, top+19, center-3, center-2, 0xFFFF);
    } else if (digit == '9') {
        writePixelBlock(top, top+1, center-11, center+7, 0xFFFF);
        writePixelBlock(top+2, top+29, center-11, center-10, 0xFFFF);
        writePixelBlock(top+2, top+31, center+7, center+10, 0xFFFF);
        writePixelBlock(top+28, top+31, center-9, center+6, 0xFFFF);
        writePixelBlock(top+2, top+27, center-9, center+6, 0);
        writePixelBlock(top+8, top+9, center-3, center-2, 0xFFFF);
        writePixelBlock(top+18, top+19, center-9, center-2, 0xFFFF);
    }
}