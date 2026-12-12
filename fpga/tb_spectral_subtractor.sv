`timescale 1ns/1ps

module tb_spectral_subtractor;
  localparam LOGN           = 10;
  localparam NOISE_ALPHA_Q8 = 320; // 1.25x
  localparam NOISE_BETA_Q8  = 32;  // 0.125x

  logic            clk = 0, rst = 1;
  logic            bin_valid = 0;
  logic [LOGN-1:0] bin_idx = 0;
  logic [16:0]     voice_mag = 0;
  logic [16:0]     noise_mag = 0;
  logic            frame_done = 0;
  logic            done;
  logic [LOGN-1:0] peak_bin;
  logic [16:0]     peak_mag;

  always #5 clk = ~clk;

  spectral_subtractor #(
    .LOGN(LOGN), .NOISE_ALPHA_Q8(NOISE_ALPHA_Q8), .NOISE_BETA_Q8(NOISE_BETA_Q8)
  ) dut (.*);

  int errors = 0;

  initial begin
    repeat (3) @(posedge clk);
    rst <= 0;
    @(posedge clk);

    // Frame 0 (first_frame = 1): prev_avg == noise_mag -> new_avg == noise_mag
    // Total subtraction = (320 + 32)/256 = 1.375 * noise_mag
    // Bin 10: voice = 500, noise = 100 -> 500 - 125 - 12 = 363
    // Bin 42: voice = 1000, noise = 200 -> 1000 - 250 - 25 = 725 (Expected Peak)
    // Bin 99: voice = 200, noise = 300 -> clamps to 0
    @(posedge clk);
    bin_valid <= 1; bin_idx <= 10'd10; voice_mag <= 17'd500;  noise_mag <= 17'd100;
    @(posedge clk);
    bin_valid <= 1; bin_idx <= 10'd42; voice_mag <= 17'd1000; noise_mag <= 17'd200;
    @(posedge clk);
    bin_valid <= 1; bin_idx <= 10'd99; voice_mag <= 17'd200;  noise_mag <= 17'd300;
    @(posedge clk);
    bin_valid <= 0; frame_done <= 1;
    @(posedge clk);
    frame_done <= 0;
    #1;

    if (done !== 1'b1 || peak_bin !== 10'd42 || peak_mag !== 17'd725) begin
      $error("FAIL Frame 0: expected peak_bin=42, peak_mag=725, got bin=%0d mag=%0d", peak_bin, peak_mag);
      errors++;
    end


    // Bin 42: prev=200, noise=600 -> new_avg = (600 + 600)/4 = 300
    // voice = 1000 -> alpha = (300*320)>>8 = 375, beta = (300*32)>>8 = 37 -> clean = 1000 - 375 - 37 = 588
    @(posedge clk);
    bin_valid <= 1; bin_idx <= 10'd42; voice_mag <= 17'd1000; noise_mag <= 17'd600;
    @(posedge clk);
    bin_valid <= 0; frame_done <= 1;
    @(posedge clk);
    frame_done <= 0;
    #1;

    if (done !== 1'b1 || peak_bin !== 10'd42 || peak_mag !== 17'd588) begin
      $error("FAIL Frame 1: expected peak_bin=42, peak_mag=588, got bin=%0d mag=%0d", peak_bin, peak_mag);
      errors++;
    end

    if (errors == 0) $display("PASS: tb_spectral_subtractor");
    else             $fatal(1, "FAIL: tb_spectral_subtractor with %0d errors", errors);
    $finish;
  end
endmodule
