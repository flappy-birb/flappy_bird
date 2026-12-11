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

volatile int pitchHz = 0;
volatile uint8_t packet[PACKET_LENGTH];
volatile int byteCount = 0;
volatile int pitchHistory[PITCH_HISTORY];
volatile int historyIndex = 0;

static int pitchToHeight(int hz) {
  if (hz < PITCH_MIN_HZ) hz = PITCH_MIN_HZ;
  if (hz > PITCH_MAX_HZ) hz = PITCH_MAX_HZ;
  return HEIGHT_LOW - (hz - PITCH_MIN_HZ) * (HEIGHT_LOW - HEIGHT_HIGH)
                      / (PITCH_MAX_HZ - PITCH_MIN_HZ);
}

static int pitchMode(void) {
  int mode = pitchHistory[0];
  int modeCount = 0;
  for (int i = 0; i < PITCH_HISTORY; i++) {
    int count = 0;
    for (int j = 0; j < PITCH_HISTORY; j++) {
      if (pitchHistory[j] == pitchHistory[i]) count++;
    }
    if (count > modeCount) {
      mode = pitchHistory[i];
      modeCount = count;
    }
  }
  return mode;
}

static int pitchMedian(void) {
  int sorted[PITCH_HISTORY];
  memcpy(sorted, pitchHistory, sizeof(sorted));
  for (int i = 0; i < PITCH_HISTORY - 1; i++) {
    for (int j = 0; j < PITCH_HISTORY - i - 1; j++) {
      if (sorted[j] > sorted[j + 1]) {
        int temp = sorted[j];
        sorted[j] = sorted[j + 1];
        sorted[j + 1] = temp;
      }
    }
  }
  return sorted[PITCH_HISTORY / 2];
}

static int birdHitsPipe(int birdH, int pipeH, int pipePos) {
  if (pipePos > BIRD_COL_R || pipePos + PIPE_W - 1 < BIRD_COL_L) return 0;
  return (birdH - BIRD_UP   <= pipeH - PIPE_GAP - 1) ||   // top pipe
         (birdH + BIRD_DOWN >= pipeH + PIPE_GAP + 1);     // bottom pipe
}

static int birdHitsGround(int birdH) {
  return birdH + BIRD_DOWN >= GROUND_ROW;
}

static int birdPassedPipe(int pipePos) {
  return pipePos + PIPE_W - 1 < BIRD_COL_L;
}

static void spawnPipe(PipePool * pipes) {
  for (int i = 0; i < MAX_PIPES; i++) {
    if (!pipes->active[i]) {
      pipes->active[i] = 1;
      pipes->pos[i]    = 320;
      pipes->height[i] = 68 + (rand() % 91);
      pipes->scored[i] = 0;
      writePipe(pipes->height[i], pipes->pos[i]);
      return;
    }
  }
}

int main(void) {
  configureFlash();
  configureClock();

  gpioEnable(GPIO_PORT_A);
  gpioEnable(GPIO_PORT_B);
  gpioEnable(GPIO_PORT_C);

  RCC->APB2ENR |= (RCC_APB2ENR_TIM15EN);
  initTIM(TIM15);

  USART_TypeDef * USART = initUSART(USART1_ID, 115200);

  // USART interrupt when a new byte is received
  USART->CR1 |= USART_CR1_RXNEIE;
  __enable_irq();
  __NVIC_EnableIRQ(USART1_IRQn);

  RCC->APB2ENR |= (RCC_APB2ENR_SPI1EN);
  initSPI(0b101, 0, 0);
  initST7789(TIM15);
  writeGround();

  int oldHeight  = 100;
  int newHeight  = 100;
  int score      = 0;
  int gameOver   = 0;
  int spawnTimer = 0;

  PipePool pipes = {0};

  // first pipe
  pipes.active[0] = 1;
  pipes.pos[0]    = 320;
  pipes.height[0] = 80;
  pipes.scored[0] = 0;

  writeFlappyBird(newHeight);
  writePipe(pipes.height[0], pipes.pos[0]);
  updateScore(score);

  while (1) {
    delay_millis(TIM15, FRAME_MS);
    if (gameOver) {
      continue;
    }

    // if silence, bird stays at same height
    int currentPitchHz = pitchHz;
    if (currentPitchHz != 0) newHeight = pitchToHeight(currentPitchHz);

    int digits = (score < 10) ? 1 : (score < 100) ? 2 : 3;
    if (newHeight != oldHeight) updateFrame(oldHeight, newHeight);
    for (int i = 0; i < MAX_PIPES; i++) {
      if (pipes.active[i]) {
        updatePipe(pipes.height[i], pipes.pos[i], digits);
      }
    }

    // ground and pipe collision
    int hit = birdHitsGround(newHeight);
    for (int i = 0; i < MAX_PIPES; i++) {
      if (pipes.active[i] && birdHitsPipe(newHeight, pipes.height[i], pipes.pos[i])) {
        hit = 1;
      }
    }
    if (hit) {
      gameOver = 1;
      continue;
    }

    // increment score once when a pipe is fully behind the bird
    int oldScore = score;
    for (int i = 0; i < MAX_PIPES; i++) {
      if (pipes.active[i] && !pipes.scored[i] && birdPassedPipe(pipes.pos[i])) {
        pipes.scored[i] = 1;
        score++;
      }
    }
    if (score != oldScore) updateScore(score);

    oldHeight = newHeight;

    // free a pipe when it's off the edge of the screen
    for (int i = 0; i < MAX_PIPES; i++) {
      if (!pipes.active[i]) {
        continue;
      }
      pipes.pos[i]--;
      if (pipes.pos[i] < -26) {
        pipes.active[i] = 0;
      }
    }

    // create a new pipe
    if (++spawnTimer >= PIPE_SPACING) {
      spawnTimer = 0;
      spawnPipe(&pipes);
    }
  }
}

void USART1_IRQHandler(void) {
  if (USART1->ISR & USART_ISR_ORE) {
    USART1->ICR |= USART_ICR_ORECF;
  }

  if (USART1->ISR & USART_ISR_RXNE) {
    uint8_t byte = USART1->RDR;

    // wait for the header, then collect the rest of the packet
    if (byteCount == 0 && byte != PACKET_HEADER) return;
    packet[byteCount++] = byte;

    if (byteCount == PACKET_LENGTH) {
      if (packet[PACKET_LENGTH - 1] == PACKET_TRAILER) {
        pitchHistory[historyIndex] = (packet[FREQ_HIGH_BYTE] << 8) | packet[FREQ_LOW_BYTE];
        historyIndex = (historyIndex + 1) % PITCH_HISTORY;
        pitchHz = pitchMedian();
      }
      byteCount = 0;
    }
  }
}
