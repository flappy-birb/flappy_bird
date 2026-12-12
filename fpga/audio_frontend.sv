`timescale 1ns/1ps
// Captures stereo I2S audio (voice + reference noise), decimates by 2^DECIM_LOG, applies digital gain, and outputs time-aligned 16-bit PCM pairs.
module audio_frontend #(
  parameter DECIM_LOG  = 3,
  parameter GAIN_SHIFT = 4
) (
  input  logic               clk, rst,
  output logic               i2s_sck,
  output logic               i2s_ws,
  input  logic               i2s_sd,
  output logic               pair_valid,
  output logic signed [15:0] voice_pcm,
  output logic signed [15:0] noise_pcm
);
  logic signed [23:0] voice_raw, noise_raw;
  logic               voice_raw_v, noise_raw_v;

  // Dual-mic I2S receiver (left = primary voice, right = ambient noise)
  i2s_stereo_rx u_i2s (
    .clk          (clk),
    .sck          (i2s_sck),
    .ws           (i2s_ws),
    .sd           (i2s_sd),
    .voice_sample (voice_raw),
    .voice_valid  (voice_raw_v),
    .noise_sample (noise_raw),
    .noise_valid  (noise_raw_v)
  );

  logic signed [23:0] voice_dec, noise_dec;
  logic               voice_dec_v, noise_dec_v;

  // CIC decimation filters for each channel
  cic_decim #(.IN_W(24), .R_LOG(DECIM_LOG)) u_cic_voice (
    .clk(clk), .rst(rst), .in_valid(voice_raw_v), .din(voice_raw),
    .out_valid(voice_dec_v), .dout(voice_dec)
  );

  cic_decim #(.IN_W(24), .R_LOG(DECIM_LOG)) u_cic_noise (
    .clk(clk), .rst(rst), .in_valid(noise_raw_v), .din(noise_raw),
    .out_valid(noise_dec_v), .dout(noise_dec)
  );

  logic signed [15:0] voice_sat;

  pcm_gain_sat #(.GAIN_SHIFT(GAIN_SHIFT)) u_gain_voice (.din(voice_dec), .dout(voice_sat));
  pcm_gain_sat #(.GAIN_SHIFT(GAIN_SHIFT)) u_gain_noise (.din(noise_dec), .dout(noise_pcm));
  
  // Hold left-channel voice sample until right-channel noise arrives so both align on pair_valid
  logic signed [15:0] voice_pcm_hold = 0;
  always_ff @(posedge clk) begin
    if (rst)              voice_pcm_hold <= 16'sd0;
    else if (voice_dec_v) voice_pcm_hold <= voice_sat;
  end

  assign voice_pcm  = voice_pcm_hold;
  assign pair_valid = noise_dec_v;
endmodule
