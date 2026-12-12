`timescale 1ns/1ps
// Synchronous EBR lookup tables for Hann window coefficients and quarter-wave FFT twiddle factors.
// Exploits quadrant symmetry over [0, pi] to reconstruct cos(theta) and -sin(theta) from a single
// [0, pi/2] cosine table, saving block RAM.
module fft_rom_bank #(
  parameter LOGN    = 10,
  parameter TW_LOGN = 12
) (
  input  logic               clk,
  input  logic [LOGN-1:0]    hann_addr,
  output logic [15:0]        hann_q,
  input  logic [LOGN-2:0]    ti,        // Twiddle index in [0, N/2 - 1] corresponding to angle 2*pi*ti/N
  input  logic               sel_sin,   // 0 = read cosine term, 1 = read sine term on next cycle
  output logic signed [15:0] tw_cos,
  output logic signed [15:0] tw_sin
);
  localparam N = 1 << LOGN;
  localparam [LOGN-2:0] QV = N / 4;

  // Quarter-wave Twiddle ROM
  logic [15:0] tw_rom [0:(1<<TW_LOGN)/4];
  initial $readmemh("twiddle.hex", tw_rom);

  // Fold second quadrant (pi/2 < theta < pi) back into [0, pi/2] using trigonometric identities
  wire            tw_hi    = ti > QV;
  wire [LOGN-2:0] cos_addr = tw_hi ? (~ti + 1'b1) : ti;
  wire [LOGN-2:0] sin_addr = tw_hi ? (ti - QV)    : (QV - ti);
  wire [LOGN-2:0] tw_addr  = sel_sin ? sin_addr : cos_addr;

  logic signed [15:0] tw_q;
  wire [TW_LOGN-2:0]  tw_ra = (TW_LOGN-1)'(tw_addr) << (TW_LOGN - LOGN);
  always_ff @(posedge clk) tw_q <= tw_rom[tw_ra];

  assign tw_cos = tw_hi ? -tw_q : tw_q;
  assign tw_sin = -tw_q;

  // Hann Window ROM
  logic [15:0] hann_rom [0:N-1];
  initial $readmemh("hann.hex", hann_rom);
  always_ff @(posedge clk) hann_q <= hann_rom[hann_addr];
endmodule
