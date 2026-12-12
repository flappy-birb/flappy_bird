`timescale 1ns/1ps

module tb_nlms_ram_bank;
  localparam TAPS     = 32;
  localparam TAP_BITS = 5;

  logic                clk = 0;
  logic                x_we = 0, w_we = 0;
  logic [TAP_BITS-1:0] x_addr = 0, w_addr = 0;
  logic [15:0]         x_wdata = 0, w_wdata = 0;
  logic signed [15:0]  xk, wk;

  always #5 clk = ~clk;

  nlms_ram_bank #(.TAPS(TAPS), .TAP_BITS(TAP_BITS)) dut (.*);

  int errors = 0;

  initial begin
    // Write unique patterns to all 32 entries
    for (int i = 0; i < TAPS; i++) begin
      @(posedge clk);
      x_we    <= 1'b1;
      x_addr  <= i[TAP_BITS-1:0];
      x_wdata <= 16'h1000 + i[15:0];

      w_we    <= 1'b1;
      w_addr  <= i[TAP_BITS-1:0];
      w_wdata <= 16'h8000 + (i[15:0] << 2);
    end

    @(posedge clk);
    x_we <= 1'b0;
    w_we <= 1'b0;

    // Read back and verify 1-cycle read latency
    for (int i = 0; i < TAPS; i++) begin
      x_addr <= i[TAP_BITS-1:0];
      w_addr <= i[TAP_BITS-1:0];
      @(posedge clk); #1;
      if (xk !== signed'(16'h1000 + i[15:0])) begin
        $error("FAIL: x_ram[%0d] expected %h, got %h", i, 16'h1000 + i[15:0], xk);
        errors++;
      end
      if (wk !== signed'(16'h8000 + (i[15:0] << 2))) begin
        $error("FAIL: w_ram[%0d] expected %h, got %h", i, 16'h8000 + (i[15:0] << 2), wk);
        errors++;
      end
    end

    if (errors == 0) $display("PASS: tb_nlms_ram_bank");
    else             $fatal(1, "FAIL: tb_nlms_ram_bank with %0d errors", errors);
    $finish;
  end
endmodule
