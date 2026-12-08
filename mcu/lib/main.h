/**
    Main Header: Contains general defines and selected portions of CMSIS files
    @file main.h
    @author Huanhuan Huang
    @version 1.0 11/14/2026
*/

#ifndef MAIN_H
#define MAIN_H

#include "STM32L432KC.h"

#define BUFF_LEN 32
#define RST_PIN  PB7
#define BL_PIN   PB4
#define MOSI_PIN PB5
#define SCK_PIN  PB3
#define CS_PIN   PB0
#define DC_PIN   PB1

// Game geometry
#define BIRD_COL_L   94
#define BIRD_COL_R   127
#define BIRD_UP      12
#define BIRD_DOWN    11
#define PIPE_W       26
#define PIPE_GAP     24
#define GROUND_ROW   199

// Pipes
#define PIPE_SPACING 160
#define MAX_PIPES    3

typedef struct {
  int active[MAX_PIPES];
  int pos[MAX_PIPES];
  int height[MAX_PIPES];
  int scored[MAX_PIPES];
} PipePool;

// Timing
#define FRAME_MS    20 

// Pitch packet from the FPGA
#define PACKET_LENGTH   8
#define PACKET_HEADER   0xA5
#define PACKET_TRAILER  0x5A
#define FREQ_HIGH_BYTE 5
#define FREQ_LOW_BYTE  6

// Number of recent packets the pitch mode is taken over
#define PITCH_HISTORY 10

// Pitch to bird height
#define PITCH_MIN_HZ 100
#define PITCH_MAX_HZ 500
#define HEIGHT_HIGH  40
#define HEIGHT_LOW   185

#endif // MAIN_H