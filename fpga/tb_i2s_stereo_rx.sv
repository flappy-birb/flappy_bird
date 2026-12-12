`timescale 1ns/1ps

module tb_i2s_stereo_rx;
  logic               clk = 0;
  logic               sck;
  logic               ws;
  logic               sd = 0;
  logic signed [23:0] voice_sample;
  logic               voice_valid;
  logic signed [23:0] noise_sample;
  logic               noise_valid;

  always #41.667 clk = ~clk; // ~12 MHz

  i2s_stereo_rx dut (.*);

  int errors  = 0;
  int v_count = 0;
  int n_count = 0;

  localparam signed [23:0] EXP_VOICE = 24'shA5_5A3C;
  localparam signed [23:0] EXP_NOISE = 24'sh3C_C3F1;

  // Drive a 32-bit I2S slot aligned to the WS edge that starts the slot
  task automatic send_i2s_slot(input logic [23:0] data);
     sd <= 1'b0;
     for (int i = 23; i >= 0; i--) begin
      @(negedge sck);
      sd <= data[i];
    end
    for (int i = 0; i < 7; i++) begin
      @(negedge sck);
      sd <= 1'b0;
    end
  endtask

  initial begin
    send_i2s_slot(EXP_VOICE);
    @(posedge ws);
    send_i2s_slot(EXP_NOISE);

    @(negedge ws);
    send_i2s_slot(24'sh12_3456);
    @(posedge ws);
    send_i2s_slot(24'sh65_4321);

    #500;
    if (v_count < 2 || n_count < 2) begin
      $error("FAIL: Expected at least 2 voice and noise samples (got v=%0d, n=%0d)", v_count, n_count);
      errors++;
    end
    if (errors == 0) $display("PASS: tb_i2s_stereo_rx");
    else             $fatal(1, "FAIL: tb_i2s_stereo_rx with %0d errors", errors);
    $finish;
  end

  // Scoreboard monitors
  always @(posedge clk) begin
    if (voice_valid) begin
      v_count++;
      if (v_count == 1 && voice_sample !== EXP_VOICE) begin
        $error("FAIL: Voice sample 1 expected %h, got %h", EXP_VOICE, voice_sample);
        errors++;
      end
      if (v_count == 2 && voice_sample !== 24'sh12_3456) begin
        $error("FAIL: Voice sample 2 expected 123456, got %h", voice_sample);
        errors++;
      end
    end
    if (noise_valid) begin
      n_count++;
      if (n_count == 1 && noise_sample !== EXP_NOISE) begin
        $error("FAIL: Noise sample 1 expected %h, got %h", EXP_NOISE, noise_sample);
        errors++;
      end
      if (n_count == 2 && noise_sample !== 24'sh65_4321) begin
        $error("FAIL: Noise sample 2 expected 654321, got %h", noise_sample);
        errors++;
      end
    end
  end
endmodule