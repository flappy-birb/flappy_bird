`timescale 1ns/1ps
// Arithmetic datapath for the NLMS filter: shares one DSP multiplier across FIR filtering
// and weight updates, and computes leaky weight updates, error saturation, and step scaling.
module nlms_math #(
  parameter MU_SHIFT = 5
) (
  input  logic                clk,
  input  logic                mul_sel_upd,
  input  logic signed [15:0]  xk,
  input  logic signed [15:0]  wk,
  input  logic signed [15:0]  step_err,
  input  logic signed [15:0]  d_hold,
  input  logic signed [39:0]  acc,
  input  logic [31:0]         pwr_acc,
  input  logic signed [15:0]  err_q,
  output logic signed [31:0]  prod,
  output logic [15:0]         abs_xk,
  output logic signed [15:0]  err_sat,
  output logic signed [15:0]  next_step_err,
  output logic signed [15:0]  w_sat
);
  // Select operands: FIR tap product (wk * xk) or weight update step (step_err * xk)
  logic signed [15:0] mul_a, mul_b;
  always_comb begin
    if (!mul_sel_upd) begin
      mul_a = wk;
      mul_b = xk;
    end else begin
      mul_a = step_err;
      mul_b = xk;
    end
  end

  (* mul2dsp *)
  always_ff @(posedge clk) prod <= mul_a * mul_b;

  wire signed [16:0] w_leak = {{1{wk[15]}}, wk} - ({{11{wk[15]}}, wk[15:10]});
  wire signed [16:0] w_next = w_leak + (prod >>> 15);
  assign w_sat = (w_next >  17'sd32767) ? 16'sd32767 :
                 (w_next < -17'sd32768) ? -17'sd32768 : w_next[15:0];

  assign abs_xk = xk[15] ? (~xk + 1'b1) : xk;

  // Subtract estimated noise (y_est) from voice sample and clamp to 16 bits
  wire signed [24:0] y_est    = acc >>> 15;
  wire signed [24:0] err_full = {{9{d_hold[15]}}, d_hold} - y_est;
  assign err_sat = (err_full >  25'sd32767) ? 16'sd32767 :
                   (err_full < -25'sd32768) ? -16'sd32768 : err_full[15:0];

  // Approximate power normalization (1 / ||x||_1) using priority-encoded bit shifts
  logic [3:0] norm_sh;
  always_comb begin
    if      (pwr_acc[20]) norm_sh = 4'd11;
    else if (pwr_acc[19]) norm_sh = 4'd10;
    else if (pwr_acc[18]) norm_sh = 4'd9;
    else if (pwr_acc[17]) norm_sh = 4'd8;
    else if (pwr_acc[16]) norm_sh = 4'd7;
    else if (pwr_acc[15]) norm_sh = 4'd6;
    else if (pwr_acc[14]) norm_sh = 4'd5;
    else if (pwr_acc[13]) norm_sh = 4'd4;
    else if (pwr_acc[12]) norm_sh = 4'd3;
    else                  norm_sh = 4'd2;
  end

  assign next_step_err = err_q >>> (MU_SHIFT + norm_sh);
endmodule
