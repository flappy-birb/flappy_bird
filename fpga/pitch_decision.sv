`timescale 1ns/1ps
// Converts the spectral peak bin into frequency (Hz), checks against the sound threshold,
// drops the first post-reset frame while filters settle, and triggers UART reporting.
module pitch_decision #(
  parameter LOGN         = 10,
  parameter FS_HZ        = 5859,
  parameter SOUND_THRESH = 48
) (
  input  logic            clk, rst,
  input  logic            sub_done,
  input  logic [LOGN-1:0] pk_bin,
  input  logic [16:0]     pk_mag,
  output logic            valid_o,
  output logic [LOGN-1:0] bin_o,
  output logic [16:0]     mag_o,
  output logic [15:0]     freq_o,
  output logic            sound_o,
  output logic            settling_o,
  output logic            rep_send,
  output logic            rep_sound,
  output logic [15:0]     rep_freq_hz
);
  // Detect voice activity and convert FFT bin to Hz: f = bin * (Fs / N)
  wire        sound  = (pk_mag >= SOUND_THRESH);
  wire [31:0] pk32   = pk_bin;
  wire [31:0] f_full = (pk32 * FS_HZ) >> LOGN;
  wire [15:0] f_hz   = f_full[15:0];

  logic dirty    = 1'b1;
  logic send_rep = 1'b0;

  assign settling_o  = dirty;
  assign rep_send    = send_rep;
  assign rep_sound   = sound;
  assign rep_freq_hz = f_hz;

  always_ff @(posedge clk) begin
    valid_o  <= 1'b0;
    send_rep <= 1'b0;
    if (rst) begin
      dirty   <= 1'b1;
      sound_o <= 1'b0;
      freq_o  <= 16'd0;
    end else if (sub_done) begin
      dirty <= 1'b0;
      if (!dirty) begin
        valid_o  <= 1'b1;
        bin_o    <= pk_bin;
        mag_o    <= pk_mag;
        sound_o  <= sound;
        freq_o   <= sound ? f_hz : 16'd0;
        send_rep <= 1'b1;
      end
    end
  end
endmodule
