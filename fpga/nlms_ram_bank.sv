`timescale 1ns/1ps
// Synchronous single-port RAM bank for the NLMS filter: stores the TAPS-sample
// reference noise delay line (x_ram) and adaptive filter weights (w_ram).
module nlms_ram_bank #(
  parameter TAPS     = 32,
  parameter TAP_BITS = 5
) (
  input  logic                clk,
  input  logic                x_we,
  input  logic [TAP_BITS-1:0] x_addr,
  input  logic [15:0]         x_wdata,
  output logic signed [15:0]  xk,
  input  logic                w_we,
  input  logic [TAP_BITS-1:0] w_addr,
  input  logic [15:0]         w_wdata,
  output logic signed [15:0]  wk
);
  logic [15:0] x_ram [0:TAPS-1];
  logic [15:0] w_ram [0:TAPS-1];

  // Zero-initialize samples and weights at startup/simulation
  integer idx;
  initial begin
    for (idx = 0; idx < TAPS; idx = idx + 1) begin
      x_ram[idx] = 16'd0;
      w_ram[idx] = 16'd0;
    end
  end

  logic [15:0] x_rdata_u, w_rdata_u;

  // Synchronous read/write for noise history buffer (infers block RAM)
  always_ff @(posedge clk) begin
    if (x_we) x_ram[x_addr] <= x_wdata;
    x_rdata_u <= x_ram[x_addr];
  end

  // Synchronous read/write for adaptive filter weights
  always_ff @(posedge clk) begin
    if (w_we) w_ram[w_addr] <= w_wdata;
    w_rdata_u <= w_ram[w_addr];
  end

  assign xk = x_rdata_u;
  assign wk = w_rdata_u;
endmodule
