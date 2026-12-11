# Voice-Controlled Flappy Bird

## Project Overview

Voice-Controlled Flappy Bird is an FPGA- and MCU-based implementation of the classic Flappy Bird game. The system processes microphone input to detect voice commands, which are used to control gameplay.

## Repository Structure

| Directory | Description |
|---|---|
| `fpga/` | Verilog and supporting code for FPGA audio processing, frequency detection, and UART communication. |
| `mcu/` | Main MCU firmware for receiving FPGA data and controlling gameplay. |
| `flappy bird/` | Separate MCU testing code used to receive and display frequency values transmitted by the FPGA over UART. |

## System Overview

1. Microphones capture audio input.
2. The FPGA processes the audio and detects voice commands.
3. Frequency information is transmitted to the MCU over UART.
4. The MCU interprets the received data and controls Flappy Bird gameplay.

