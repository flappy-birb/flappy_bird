`timescale 1ns/1ps
// Estimates a smoothed noise floor per FFT bin, subtracts scaled noise from
// the voice spectrum, and tracks the strongest spectral peak across each frame.
module spectral_subtractor #(
  parameter LOGN           = 10,
  parameter NOISE_ALPHA_Q8 = 320,   
  parameter NOISE_BETA_Q8  = 32     
) (
  input  logic            clk, rst,
  input  logic            bin_valid,
  input  logic [LOGN-1:0] bin_idx,
  input  logic [16:0]     voice_mag,
  input  logic [16:0]     noise_mag,
  input  logic            frame_done,
  output logic            done,
  output logic [LOGN-1:0] peak_bin,
  output logic [16:0]     peak_mag
);
  localparam N = 1 << LOGN;

  // Per-bin smoothed noise magnitude history
  logic [16:0] noise_avg_mem [0:N-1];
  logic        first_frame = 1'b1;

  integer i;
  initial begin
    for (i = 0; i < N; i = i + 1) noise_avg_mem[i] = 17'd0;
  end

  logic [LOGN-1:0] cur_peak_bin = 0;
  logic [16:0]     cur_peak_mag = 0;

  // Exponential moving average: new_avg = 0.75 * prev_avg + 0.25 * noise_mag
  wire [16:0] prev_avg = first_frame ? noise_mag : noise_avg_mem[bin_idx];
  wire [18:0] avg_sum  = {1'b0, prev_avg, 1'b0} + {2'b0, prev_avg} + {2'b0, noise_mag};
  wire [16:0] new_avg  = avg_sum[18:2];

  // Scale noise estimate by alpha (oversubtraction) and beta (residual floor)
  wire [26:0] alpha_noise_full = new_avg * NOISE_ALPHA_Q8;
  wire [18:0] alpha_noise      = alpha_noise_full[26:8];

  wire [26:0] beta_noise_full  = new_avg * NOISE_BETA_Q8;
  wire [18:0] beta_noise       = beta_noise_full[26:8];

  wire [16:0] raw_sub   = ({2'b0, voice_mag} > alpha_noise) ? (voice_mag - alpha_noise[16:0]) : 17'd0;
  wire [16:0] clean_mag = ({2'b0, raw_sub}   > beta_noise)  ? (raw_sub   - beta_noise[16:0])  : 17'd0;

  // Update noise history
  always_ff @(posedge clk) begin
    done <= 1'b0;
    if (rst) begin
      cur_peak_bin <= 0;
      cur_peak_mag <= 0;
      peak_bin     <= 0;
      peak_mag     <= 0;
      first_frame  <= 1'b1;
    end else begin
      if (bin_valid) begin
        noise_avg_mem[bin_idx] <= new_avg;
        if (clean_mag > cur_peak_mag) begin
          cur_peak_mag <= clean_mag;
          cur_peak_bin <= bin_idx;
        end
      end
      if (frame_done) begin
        peak_bin     <= cur_peak_bin;
        peak_mag     <= cur_peak_mag;
        done         <= 1'b1;
        cur_peak_bin <= 0;
        cur_peak_mag <= 0;
        first_frame  <= 1'b0;
      end
    end
  end
endmodule
