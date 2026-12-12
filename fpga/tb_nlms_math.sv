`timescale 1ns/1ps

module tb_nlms_math;
  localparam MU_SHIFT = 5;

  logic                clk = 0;
  logic                mul_sel_upd = 0;
  logic signed [15:0]  xk = 0, wk = 0, step_err = 0, d_hold = 0, err_q = 0;
  logic signed [39:0]  acc = 0;
  logic [31:0]         pwr_acc = 0;
  logic signed [31:0]  prod;
  logic [15:0]         abs_xk;
  logic signed [15:0]  err_sat, next_step_err, w_sat;

  always #5 clk = ~clk;

  nlms_math #(.MU_SHIFT(MU_SHIFT)) dut (.*);

  int errors = 0;

  initial begin
    // Test multiplier selection & abs_xk
    mul_sel_upd = 0;
    wk = 16'sd1000;
    xk = -16'sd250;
    @(posedge clk); #1;
    if (prod !== -32'sd250000) begin
      $error("FAIL: FIR prod expected -250000, got %0d", prod);
      errors++;
    end
    if (abs_xk !== 16'd250) begin
      $error("FAIL: abs_xk expected 250, got %0d", abs_xk);
      errors++;
    end

    // Test weight update & positive saturation
    mul_sel_upd = 1;
    wk       = 16'sd32700;
    step_err = 16'sd16384; // 0.5 in Q15
    xk       = 16'sd16384; // 0.5 in Q15 -> prod >>> 15 = 8192
    @(posedge clk); #1;
    if (w_sat !== 16'sd32767) begin
      $error("FAIL: w_sat positive saturation expected 32767, got %0d", w_sat);
      errors++;
    end

    // Test error calculation & negative saturation
    d_hold = -16'sd30000;
    acc    = 40'sd10000 <<< 15; // y_est = 10000 -> err_full = -40000 -> sat to -32768
    #1;
    if (err_sat !== -16'sd32768) begin
      $error("FAIL: err_sat negative saturation expected -32768, got %0d", err_sat);
      errors++;
    end

    // Test normalization shift priority encoder
    err_q   = 16'sd16384;
    pwr_acc = 32'h0010_0000;
    #1;
    if (next_step_err !== 16'sd0) begin
      $error("FAIL: next_step_err expected 0 for shift 16, got %0d", next_step_err);
      errors++;
    end

    pwr_acc = 32'd512;
    #1;
    if (next_step_err !== 16'sd128) begin
      $error("FAIL: next_step_err expected 128, got %0d", next_step_err);
      errors++;
    end

    if (errors == 0) $display("PASS: tb_nlms_math");
    else             $fatal(1, "FAIL: tb_nlms_math with %0d errors", errors);
    $finish;
  end
endmodule
