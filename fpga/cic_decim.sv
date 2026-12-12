`timescale 1ns/1ps

// 3-stage Cascaded Integrator-Comb (CIC) decimator.
// Downsamples input stream by R = 2^R_LOG with zero multipliers and normalizes DC gain.
module cic_decim #(
  parameter IN_W  = 24,
  parameter R_LOG = 3
) (
  input  logic                    clk, rst,
  input  logic                    in_valid,
  input  logic signed [IN_W-1:0]  din,
  output logic                    out_valid,
  output logic signed [IN_W-1:0]  dout
);
  // Bit growth for 3-stage CIC: IN_W + 3*log2(R) prevents two's-complement wrap-around
  localparam W = IN_W + 3*R_LOG;

  logic signed [W-1:0] i1 = 0, i2 = 0, i3 = 0;
  logic signed [W-1:0] z1 = 0, z2 = 0, z3 = 0;
  logic [R_LOG-1:0]    cnt = 0;

  wire signed [W-1:0] xin = {{(W-IN_W){din[IN_W-1]}}, din};
  wire signed [W-1:0] d1  = i3 - z1;
  wire signed [W-1:0] d2  = d1 - z2;
  wire signed [W-1:0] d3  = d2 - z3;
  // Scale down by R^3 = 2^(3*R_LOG) to restore unity DC gain
  wire signed [W-1:0] d3s = d3 >>> (3*R_LOG);

  always_ff @(posedge clk) begin
    out_valid <= 1'b0;
    if (rst) begin
      i1 <= 0; i2 <= 0; i3 <= 0; z1 <= 0; z2 <= 0; z3 <= 0; cnt <= 0;
    end else if (in_valid) begin
      // Update cascaded integrators on every incoming sample
      i1  <= i1 + xin;
      i2  <= i2 + i1;
      i3  <= i3 + i2;
      cnt <= cnt + 1'b1;

      // Every R-th sample, evaluate the 3 comb differentiators and emit decimated output
      if (cnt == {R_LOG{1'b1}}) begin
        z1 <= i3; z2 <= d1; z3 <= d2;
        dout      <= d3s[IN_W-1:0];
        out_valid <= 1'b1;
      end
    end
  end
endmodule
