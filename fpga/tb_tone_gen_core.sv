`timescale 1ns/1ps

module tb_tone_gen_core;
  localparam SINE_BITS = 10;
  localparam [15:0] STEP_INC = 16'd1400;

  logic               clk = 0, rst = 1;
  logic               sample_tick = 0;
  logic [2:0]         tone_sel = 3'd0;
  logic               gen_valid;
  logic signed [15:0] gen_voice_pcm;
  logic signed [15:0] gen_noise_pcm;

  always #5 clk = ~clk;

  tone_gen_core #(.SINE_BITS(SINE_BITS), .STEP_INC(STEP_INC)) dut (.*);

  int errors = 0;
  int non_zero_samples = 0;

  initial begin
    repeat (3) @(posedge clk);
    rst <= 0;
    repeat (3) @(posedge clk);

    // tone_sel == 0 should mute output (0)
    tone_sel <= 3'd0;
    repeat (4) @(posedge clk);
    for (int i = 0; i < 10; i++) begin
      @(posedge clk); sample_tick <= 1'b1;
      @(posedge clk); sample_tick <= 1'b0;
      @(posedge gen_valid); #1;
      if (gen_voice_pcm !== 16'sd0 || gen_noise_pcm !== 16'sd0) begin
        $error("FAIL: tone_sel=0 should output 0, got voice=%0d noise=%0d", gen_voice_pcm, gen_noise_pcm);
        errors++;
      end
    end

    // tone_sel == 3 should produce active sine wave samples and 0 noise
    tone_sel <= 3'd3;
    repeat (4) @(posedge clk); // Let 2-FF synchronizer settle
    for (int i = 0; i < 30; i++) begin
      @(posedge clk); sample_tick <= 1'b1;
      @(posedge clk); sample_tick <= 1'b0;
      @(posedge gen_valid); #1;
      if (gen_voice_pcm !== 16'sd0) non_zero_samples++;
      if (gen_noise_pcm !== 16'sd0) begin
        $error("FAIL: gen_noise_pcm must always be 0");
        errors++;
      end
    end

    if (non_zero_samples < 20) begin
      $error("FAIL: Expected active sine waveform for tone_sel=3, got too few non-zero samples (%0d)", non_zero_samples);
      errors++;
    end

    if (errors == 0) $display("PASS: tb_tone_gen_core");
    else             $fatal(1, "FAIL: tb_tone_gen_core with %0d errors", errors);
    $finish;
  end
endmodule
