`timescale 1ns/1ps
// Complex sample buffer storing 2*N 16-bit (Re, Im) bins for both FFT channels
module fft_complex_ram #(
  parameter LOGN      = 10,
  parameter USE_SPRAM = 1
) (
  input  logic               clk,
  input  logic               we,
  input  logic [LOGN:0]      raddr,
  input  logic [LOGN:0]      waddr,
  input  logic signed [15:0] wre,
  input  logic signed [15:0] wim,
  output logic signed [15:0] rre,
  output logic signed [15:0] rim
);
  localparam N = 1 << LOGN;

  logic [15:0] rre_u, rim_u;
  assign rre = rre_u;
  assign rim = rim_u;

  generate if (USE_SPRAM) begin : g_spram
    // Mux read/write addresses onto the single-port iCE40 SPRAM primitives (POWEROFF is active-low)
    wire [13:0] sp_addr = 14'(we ? waddr : raddr);
    SB_SPRAM256KA ram_re (
      .ADDRESS(sp_addr), .DATAIN(wre), .MASKWREN(4'b1111), .WREN(we),
      .CHIPSELECT(1'b1), .CLOCK(clk), .STANDBY(1'b0), .SLEEP(1'b0), .POWEROFF(1'b1),
      .DATAOUT(rre_u)
    );
    SB_SPRAM256KA ram_im (
      .ADDRESS(sp_addr), .DATAIN(wim), .MASKWREN(4'b1111), .WREN(we),
      .CHIPSELECT(1'b1), .CLOCK(clk), .STANDBY(1'b0), .SLEEP(1'b0), .POWEROFF(1'b1),
      .DATAOUT(rim_u)
    );
  end else begin : g_ebr
    logic [15:0] mem_re [0:(2*N)-1], mem_im [0:(2*N)-1];
    always_ff @(posedge clk) begin
      if (we) begin
        mem_re[waddr] <= wre;
        mem_im[waddr] <= wim;
      end
      rre_u <= mem_re[raddr];
      rim_u <= mem_im[raddr];
    end
  end endgenerate
endmodule
