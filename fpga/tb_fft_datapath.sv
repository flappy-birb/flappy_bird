`timescale 1ns/1ps

module tb_fft_datapath;
  logic               clk = 0;
  logic [2:0]         mul_mode = 0;
  logic               acc_r_ld = 0, acc_r_sub = 0;
  logic               acc_i_ld = 0, acc_i_add = 0;
  logic signed [15:0] v_hold = 0, n_hold = 0;
  logic [15:0]        hann_q = 0;
  logic signed [15:0] ar = 0, ai = 0, br = 0, bi = 0, wr = 0, wi = 0;
  logic signed [15:0] rre = 0, rim = 0;
  logic signed [15:0] win_sample;
  logic signed [15:0] sa_r, sa_i, sb_r, sb_i;
  logic [16:0]        mag;

  always #5 clk = ~clk;

  fft_datapath dut (.*);

  int errors = 0;

  initial begin
    // Test Windowing (mul_mode = 0 for voice, 1 for noise)
    mul_mode <= 3'd0;
    v_hold   <= 16'sd16000;
    hann_q   <= 16'h8000;
    @(posedge clk); #1;
    if (win_sample !== 16'sd8000) begin
      $error("FAIL: Windowing voice expected 8000, got %0d", win_sample);
      errors++;
    end

    // 2. Test Butterfly Complex Multiply & Radix-2 Butterfly
    // Let A = 1000 + j*2000, B = 2000 + j*1000, W = 0.5 - j*0.5 (16384, -16384)
    // T = B * W = (2000*0.5 - 1000*(-0.5)) + j*(2000*(-0.5) + 1000*0.5) = 1500 - j*500
    // SA = (A + T) >>> 1 = (2500 >>> 1) + j*(1500 >>> 1) = 1250 + j*750
    // SB = (A - T) >>> 1 = (-500 >>> 1) + j*(2500 >>> 1) = -250 + j*1250
    ar <= 16'sd1000;  ai <= 16'sd2000;
    br <= 16'sd2000;  bi <= 16'sd1000;
    wr <= 16'sd16384; wi <= -16'sd16384;

    // Cycle 1: B3 -> mul_mode = 2 (br * wr)
    mul_mode <= 3'd2;
    @(posedge clk);

    // Cycle 2: B4 -> acc_r_ld = 1 (loads br*wr), mul_mode = 3 (bi * wi)
    mul_mode <= 3'd3;
    acc_r_ld <= 1'b1;
    @(posedge clk);
    acc_r_ld <= 1'b0;

    // Cycle 3: B5 -> acc_r_sub = 1 (subtracts bi*wi), mul_mode = 4 (br * wi)
    mul_mode  <= 3'd4;
    acc_r_sub <= 1'b1;
    @(posedge clk);
    acc_r_sub <= 1'b0;

    // Cycle 4: B6 -> acc_i_ld = 1 (loads br*wi), mul_mode = 5 (bi * wr)
    mul_mode <= 3'd5;
    acc_i_ld <= 1'b1;
    @(posedge clk);
    acc_i_ld <= 1'b0;

    // Cycle 5: B7 -> acc_i_add = 1 (adds bi*wr)
    acc_i_add <= 1'b1;
    @(posedge clk);
    acc_i_add <= 1'b0;
    #1;

    if (sa_r !== 16'sd1250 || sa_i !== 16'sd750 ||
        sb_r !== -16'sd250 || sb_i !== 16'sd1250) begin
      $error("FAIL: Butterfly expected SA=(1250, 750), SB=(-250, 1250), got SA=(%0d, %0d), SB=(%0d, %0d)",
             sa_r, sa_i, sb_r, sb_i);
      errors++;
    end

    // Test Alpha-Max-Plus-Beta-Min Magnitude Approximation: max + 0.5*min
    // rre = -300, rim = 400 -> max = 400, min = 300 -> mag = 400 + 150 = 550
    rre <= -16'sd300;
    rim <= 16'sd400;
    #5;
    if (mag !== 17'd550) begin
      $error("FAIL: Magnitude expected 550, got %0d", mag);
      errors++;
    end

    if (errors == 0) $display("PASS: tb_fft_datapath");
    else             $fatal(1, "FAIL: tb_fft_datapath with %0d errors", errors);
    $finish;
  end
endmodule
