`timescale 1ns/1ps

// FPGA top-level module: generates the 12 MHz internal clock and power-on reset,
// and connects external I2S mics, mode/tone switches, and UART/LED outputs to pitch_core.
module top(
  input  logic       i2s_sd,        // Shared I2S DOUT from Voice Mic (SEL=GND) & Noise Mic (SEL=3V3)
  input  logic       mode_sw,       // NEW: 0 = I2S audio, 1 = tone_sel generator
  input  logic [2:0] tone_sel,      // NEW: 3-bit tone selector switches
  output logic       i2s_sck,       // Shared I2S BCLK
  output logic       i2s_ws,        // Shared I2S LRCL
  output logic       uart_tx,
  output logic       sound,         // High when denoised voice peak exceeds SOUND_THRESH
  output logic       clk
);
  localparam LOGN           = 10;
  localparam USE_SPRAM      = 1;
  localparam NLMS_TAPS      = 32;
  localparam NLMS_MU_SHIFT  = 5;
  localparam NOISE_ALPHA_Q8 = 320; // 1.25x spectral over-subtraction
  localparam NOISE_BETA_Q8  = 32;  // 0.125x musical-noise floor

  HSOSC #(
    .CLKHF_DIV(2'b10) // 12 MHz
  ) hf_osc (
    .CLKHFPU(1'b1),
    .CLKHFEN(1'b1),
    .CLKHF(clk)
  );

  logic [7:0] rst_cnt = 0;
  wire rst = ~&rst_cnt;
  always_ff @(posedge clk)
    if (rst)
      rst_cnt <= rst_cnt + 1'b1;

  logic            valid;
  logic [LOGN-1:0] bin;
  logic [16:0]     mag;
  logic [15:0]     freq;
  logic            settling;

  // Main pitch-detection and noise-cancellation pipeline
  pitch_core #(
    .LOGN(LOGN),
    .USE_SPRAM(USE_SPRAM),
    .NLMS_TAPS(NLMS_TAPS),
    .NLMS_MU_SHIFT(NLMS_MU_SHIFT),
    .NOISE_ALPHA_Q8(NOISE_ALPHA_Q8),
    .NOISE_BETA_Q8(NOISE_BETA_Q8)
  ) core (
    .clk(clk), .rst(rst),
    .mode_sw(mode_sw), .tone_sel(tone_sel),
    .i2s_sck(i2s_sck), .i2s_ws(i2s_ws), .i2s_sd(i2s_sd),
    .uart_txd(uart_tx),
    .valid_o(valid), .bin_o(bin), .mag_o(mag),
    .freq_o(freq), .sound_o(sound), .settling_o(settling)
  );
endmodule
