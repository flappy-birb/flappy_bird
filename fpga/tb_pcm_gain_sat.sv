`timescale 1ns/1ps

module tb_pcm_gain_sat;
  localparam GAIN_SHIFT = 4;

  logic signed [23:0] din;
  logic signed [15:0] dout;

  pcm_gain_sat #(.GAIN_SHIFT(GAIN_SHIFT)) dut (.*);

  int errors = 0;

  task automatic check_val(input logic signed [23:0] in_v, input logic signed [15:0] exp_v);
    din = in_v;
    #5;
    if (dout !== exp_v) begin
      $error("FAIL: din=%0d (0x%h) -> expected %0d, got %0d", in_v, in_v, exp_v, dout);
      errors++;
    end
  endtask

  initial begin
    // Net shift is (din <<< 4) >>> 8 == din >>> 4 (divide by 16)
    check_val(24'sd0,        16'sd0);
    check_val(24'sd1600,     16'sd100);
    check_val(-24'sd3200,   -16'sd200);
    // Max positive 24-bit: 8,388,607 >>> 4 = 524,287 -> saturates to 32767
    check_val(24'sd8388607,  16'sd32767);
    // Max negative 24-bit: -8,388,608 >>> 4 = -524,288 -> saturates to -32768
    check_val(-24'sd8388608,-16'sd32768);
    // Exact boundary: 32767 * 16 = 524,272
    check_val(24'sd524272,   16'sd32767);

    if (errors == 0) $display("PASS: tb_pcm_gain_sat");
    else             $fatal(1, "FAIL: tb_pcm_gain_sat with %0d errors", errors);
    $finish;
  end
endmodule
