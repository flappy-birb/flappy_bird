`timescale 1ns/1ps
// Top-level DSP pipeline: captures stereo audio (or test tones), cancels noise via NLMS,
// runs dual-channel FFT + spectral subtraction, detects dominant pitch, and streams UART packets.
module pitch_core #(
  parameter LOGN           = 10,
  parameter USE_SPRAM      = 1,
  parameter DECIM_LOG      = 3,
  parameter GAIN_SHIFT     = 4,
  parameter NLMS_TAPS      = 32,
  parameter NLMS_MU_SHIFT  = 5,
  parameter NOISE_ALPHA_Q8 = 320,
  parameter NOISE_BETA_Q8  = 32,
  parameter MIN_BIN        = 12,
  parameter MAX_BIN        = 175,
  parameter SOUND_THRESH   = 48,
  parameter TW_LOGN        = 12,
  parameter UART_DIV       = 104
) (
  input  logic            clk, rst,
  input  logic            mode_sw,         // 0 = I2S mics, 1 = switch tone generator
  input  logic [2:0]      tone_sel,        // 3-bit tone selector
  output logic            i2s_sck,
  output logic            i2s_ws,
  input  logic            i2s_sd,
  output logic            uart_txd,
  output logic            valid_o,
  output logic [LOGN-1:0] bin_o,
  output logic [16:0]     mag_o,
  output logic [15:0]     freq_o,
  output logic            sound_o,
  output logic            settling_o
);
  // Effective sample rate after I2S (12 MHz / 256) and CIC decimation
  localparam FS_HZ = (12000000 / 256) >> DECIM_LOG;

  // Synchronize mode_sw
  logic mode_s1 = 1'b0, mode_s2 = 1'b0;
  always_ff @(posedge clk) begin
    mode_s1 <= mode_sw;
    mode_s2 <= mode_s1;
  end

  logic               i2s_pair_valid;
  logic signed [15:0] i2s_voice_pcm, i2s_noise_pcm;

  // Capture and decimate stereo I2S microphones
  audio_frontend #(
    .DECIM_LOG(DECIM_LOG), .GAIN_SHIFT(GAIN_SHIFT)
  ) u_frontend (
    .clk(clk), .rst(rst),
    .i2s_sck(i2s_sck), .i2s_ws(i2s_ws), .i2s_sd(i2s_sd),
    .pair_valid(i2s_pair_valid),
    .voice_pcm(i2s_voice_pcm),
    .noise_pcm(i2s_noise_pcm)
  );

  logic               gen_valid;
  logic signed [15:0] gen_voice_pcm, gen_noise_pcm;

  // Internal sine test-tone generator clocked at the decimated sample rate
  tone_gen_core #(.SINE_BITS(10)) u_tone_gen (
    .clk(clk),
    .rst(rst),
    .sample_tick(i2s_pair_valid),
    .tone_sel(tone_sel),
    .gen_valid(gen_valid),
    .gen_voice_pcm(gen_voice_pcm),
    .gen_noise_pcm(gen_noise_pcm)
  );

  // Source Mux: 0 = I2S live audio, 1 = Switch-selected sine generator
  wire               pair_valid = mode_s2 ? gen_valid     : i2s_pair_valid;
  wire signed [15:0] voice_pcm  = mode_s2 ? gen_voice_pcm : i2s_voice_pcm;
  wire signed [15:0] noise_pcm  = mode_s2 ? gen_noise_pcm : i2s_noise_pcm;

  logic               nlms_valid;
  logic signed [15:0] nlms_clean_voice;

  //Adaptive NLMS filter to suppress correlated background noise from voice
  nlms_canceller #(
    .TAPS(NLMS_TAPS), .TAP_BITS($clog2(NLMS_TAPS)), .MU_SHIFT(NLMS_MU_SHIFT)
  ) u_nlms (
    .clk(clk), .rst(rst),
    .in_valid(pair_valid),
    .voice_in(voice_pcm),
    .noise_in(noise_pcm),
    .out_valid(nlms_valid),
    .clean_out(nlms_clean_voice)
  );

  logic            bin_v;
  logic [LOGN-1:0] bin_idx;
  logic [16:0]     v_bin_mag, n_bin_mag;
  logic            fft_frame_done;

  // Compute N-point FFT magnitudes for cleaned voice and reference noise
  dual_fft_engine #(
    .LOGN(LOGN), .USE_SPRAM(USE_SPRAM), .TW_LOGN(TW_LOGN),
    .MIN_BIN(MIN_BIN), .MAX_BIN(MAX_BIN)
  ) u_fft (
    .clk(clk), .rst(rst),
    .pair_valid(nlms_valid),
    .voice_sample(nlms_clean_voice),
    .noise_sample(noise_pcm),
    .bin_valid(bin_v),
    .bin_idx(bin_idx),
    .voice_mag(v_bin_mag),
    .noise_mag(n_bin_mag),
    .frame_done(fft_frame_done)
  );

  logic            sub_done;
  logic [LOGN-1:0] pk_bin;
  logic [16:0]     pk_mag;

  // Subtract residual noise floor per bin and find the spectral peak
  spectral_subtractor #(
    .LOGN(LOGN), .NOISE_ALPHA_Q8(NOISE_ALPHA_Q8), .NOISE_BETA_Q8(NOISE_BETA_Q8)
  ) u_sub (
    .clk(clk), .rst(rst),
    .bin_valid(bin_v), .bin_idx(bin_idx),
    .voice_mag(v_bin_mag), .noise_mag(n_bin_mag),
    .frame_done(fft_frame_done),
    .done(sub_done), .peak_bin(pk_bin), .peak_mag(pk_mag)
  );

  logic        send_rep, rep_sound;
  logic [15:0] rep_freq_hz;

  // Convert peak bin to Hz and gate output against noise/settling thresholds
  pitch_decision #(
    .LOGN(LOGN), .FS_HZ(FS_HZ), .SOUND_THRESH(SOUND_THRESH)
  ) u_decision (
    .clk(clk), .rst(rst),
    .sub_done(sub_done), .pk_bin(pk_bin), .pk_mag(pk_mag),
    .valid_o(valid_o), .bin_o(bin_o), .mag_o(mag_o),
    .freq_o(freq_o), .sound_o(sound_o), .settling_o(settling_o),
    .rep_send(send_rep), .rep_sound(rep_sound), .rep_freq_hz(rep_freq_hz)
  );

  // Transmit framed 8-byte pitch telemetry packet to the MCU
  uart_pitch_reporter #(.LOGN(LOGN), .UART_DIV(UART_DIV)) u_reporter (
    .clk(clk), .rst(rst),
    .send(send_rep), .sound(rep_sound),
    .bin(pk_bin), .mag(pk_mag), .freq_hz(rep_freq_hz),
    .uart_txd(uart_txd)
  );
endmodule
