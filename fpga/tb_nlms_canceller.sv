`timescale 1ns/1ps

module tb_nlms_canceller;
  localparam TAPS     = 4;
  localparam TAP_BITS = 2;
  localparam MU_SHIFT = 0;

  logic               clk = 0, rst = 1;
  logic               in_valid = 0;
  logic signed [15:0] voice_in = 0;
  logic signed [15:0] noise_in = 0;
  logic               out_valid;
  logic signed [15:0] clean_out;

  always #5 clk = ~clk;

  nlms_canceller #(
    .TAPS(TAPS), .TAP_BITS(TAP_BITS), .MU_SHIFT(MU_SHIFT)
  ) dut (.*);

  int errors = 0;
  int abs_err_early = 0, abs_err_late = 0;
  logic signed [15:0] x_d1 = 0, x_d2 = 0;
  logic [15:0] lfsr = 16'hACE1;

 initial begin
    // Record only top-level testbench and DUT signals (prevents 100 MB VCD overflow)
    $dumpfile("dump.vcd");
    $dumpvars(1, tb_nlms_canceller, dut);
    repeat (5) @(posedge clk);
    rst <= 0;
    repeat (5) @(posedge clk);

    // Feed 1500 white-noise samples where primary mic picks up 0.5*noise[n-1] + 0.25*noise[n-2]
    for (int n = 0; n < 1500; n++) begin
      logic signed [15:0] noise_cur, echo_sig;
      lfsr      = {lfsr[14:0], lfsr[15] ^ lfsr[13] ^ lfsr[12] ^ lfsr[10]};
      noise_cur = $signed({lfsr[15], lfsr[15:1]}); // White noise in [-16384, +16383]
      echo_sig  = (x_d1 >>> 1) + (x_d2 >>> 2);

      @(posedge clk);
      in_valid <= 1'b1;
      noise_in <= noise_cur;
      voice_in <= echo_sig; // Pure noise leak (0 desired speech)

      @(posedge clk);
      in_valid <= 1'b0;

      // Wait for NLMS pipeline to finish
      @(posedge out_valid);
      if (n >= 5 && n < 25)      abs_err_early += (clean_out < 0) ? -clean_out : clean_out;
      if (n >= 1475 && n < 1495) abs_err_late  += (clean_out < 0) ? -clean_out : clean_out;

      x_d2 = x_d1;
      x_d1 = noise_cur;
    end

    // Expect >66% reduction in residual noise (reaching leaky-NLMS steady-state floor)
    if (abs_err_late >= (abs_err_early / 3)) begin
      $error("FAIL: NLMS did not converge (early err sum=%0d, late err sum=%0d)",
             abs_err_early, abs_err_late);
      errors++;
    end

    if (errors == 0) $display("PASS: tb_nlms_canceller (err reduced %0d -> %0d)", abs_err_early, abs_err_late);
    else             $fatal(1, "FAIL: tb_nlms_canceller with %0d errors", errors);
    $finish;
  end
endmodule