`timescale 1ns/1ps
// Time-multiplexed FFT arithmetic datapath sharing a single DSP multiplier
module fft_datapath (
  input  logic               clk,
  input  logic [2:0]         mul_mode,
  input  logic               acc_r_ld,
  input  logic               acc_r_sub,
  input  logic               acc_i_ld,
  input  logic               acc_i_add,
  input  logic signed [15:0] v_hold,
  input  logic signed [15:0] n_hold,
  input  logic [15:0]        hann_q,
  input  logic signed [15:0] ar, ai, br, bi, wr, wi,
  input  logic signed [15:0] rre, rim,
  output logic signed [15:0] win_sample,
  output logic signed [15:0] sa_r, sa_i, sb_r, sb_i,
  output logic [16:0]        mag
);
  logic signed [16:0] mul_a, mul_b;
  wire signed [16:0]  hann_s = {1'b0, hann_q};

  // Select multiplier operands across windowing (modes 0-1) and butterfly products (modes 2-5)
  always_comb begin
    case (mul_mode)
      3'd0:    begin mul_a = {v_hold[15], v_hold}; mul_b = hann_s; end
      3'd1:    begin mul_a = {n_hold[15], n_hold}; mul_b = hann_s; end
      3'd2:    begin mul_a = {br[15], br};         mul_b = {wr[15], wr}; end
      3'd3:    begin mul_a = {bi[15], bi};         mul_b = {wi[15], wi}; end
      3'd4:    begin mul_a = {br[15], br};         mul_b = {wi[15], wi}; end
      default: begin mul_a = {bi[15], bi};         mul_b = {wr[15], wr}; end
    endcase
  end

  (* mul2dsp *)
  logic signed [33:0] mul_p_full;
  always_ff @(posedge clk) mul_p_full <= mul_a * mul_b;
  wire signed [31:0] mul_p = mul_p_full[31:0];

  assign win_sample = mul_p_full[31:16];

  // Accumulate complex product: (br + j*bi)*(wr + j*wi) = (br*wr - bi*wi) + j*(br*wi + bi*wr)
  logic signed [31:0] acc_r, acc_i;
  always_ff @(posedge clk) begin
    if (acc_r_ld)       acc_r <= mul_p;
    else if (acc_r_sub) acc_r <= acc_r - mul_p;

    if (acc_i_ld)       acc_i <= mul_p;
    else if (acc_i_add) acc_i <= acc_i + mul_p;
  end
  // Scale Q1.15 twiddle product and divide butterfly outputs by 2 per stage to prevent overflow
  wire signed [17:0] tr        = acc_r >>> 15;
  wire signed [17:0] tim       = acc_i >>> 15;
  wire signed [17:0] sa_r_full = ({{2{ar[15]}}, ar} + tr)  >>> 1;
  wire signed [17:0] sa_i_full = ({{2{ai[15]}}, ai} + tim) >>> 1;
  wire signed [17:0] sb_r_full = ({{2{ar[15]}}, ar} - tr)  >>> 1;
  wire signed [17:0] sb_i_full = ({{2{ai[15]}}, ai} - tim) >>> 1;
  
  // Fast magnitude approximation: |Z| ≈ max(|Re|, |Im|) + 0.5 * min(|Re|, |Im|)
  assign sa_r = sa_r_full[15:0];
  assign sa_i = sa_i_full[15:0];
  assign sb_r = sb_r_full[15:0];
  assign sb_i = sb_i_full[15:0];

  wire [15:0] abr = rre[15] ? -rre : rre;
  wire [15:0] abi = rim[15] ? -rim : rim;
  wire [15:0] mx  = (abr > abi) ? abr : abi;
  wire [15:0] mn  = (abr > abi) ? abi : abr;
  assign mag      = {1'b0, mx} + {2'b0, mn[15:1]};
endmodule
