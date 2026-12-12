`timescale 1ns/1ps

module tb_fft_complex_ram;
  localparam LOGN      = 10;
  localparam USE_SPRAM = 0;
  localparam DEPTH     = 2 * (1 << LOGN);

  logic               clk = 0;
  logic               we = 0;
  logic [LOGN:0]      raddr = 0;
  logic [LOGN:0]      waddr = 0;
  logic signed [15:0] wre = 0;
  logic signed [15:0] wim = 0;
  logic signed [15:0] rre;
  logic signed [15:0] rim;

  always #5 clk = ~clk;

  fft_complex_ram #(.LOGN(LOGN), .USE_SPRAM(USE_SPRAM)) dut (.*);

  int errors = 0;

  initial begin
    // Write test patterns across both voice (0..1023) and noise (1024..2047) banks
    for (int addr = 0; addr < DEPTH; addr += 17) begin
      @(posedge clk);
      we    <= 1'b1;
      waddr <= addr[LOGN:0];
      wre   <= signed'(16'h1000 + addr[15:0]);
      wim   <= signed'(16'h9000 - addr[15:0]);
    end

    @(posedge clk);
    we <= 1'b0;

    // Verify synchronous readback
    for (int addr = 0; addr < DEPTH; addr += 17) begin
      raddr <= addr[LOGN:0];
      @(posedge clk); #1;
      if (rre !== signed'(16'h1000 + addr[15:0]) ||
          rim !== signed'(16'h9000 - addr[15:0])) begin
        $error("FAIL at addr %0d: expected (%h, %h), got (%h, %h)",
               addr, 16'h1000 + addr[15:0], 16'h9000 - addr[15:0], rre, rim);
        errors++;
      end
    end

    if (errors == 0) $display("PASS: tb_fft_complex_ram");
    else             $fatal(1, "FAIL: tb_fft_complex_ram with %0d errors", errors);
    $finish;
  end
endmodule
