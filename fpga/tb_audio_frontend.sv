`timescale 1ns/1ps

module tb_audio_frontend;
  localparam DECIM_LOG  = 3; // R = 8
  localparam GAIN_SHIFT = 4; // Net shift = >>> 4

  logic               clk = 0, rst = 1;
  logic               i2s_sck;
  logic               i2s_ws;
  logic               i2s_sd = 0;
  logic               pair_valid;
  logic signed [15:0] voice_pcm;
  logic signed [15:0] noise_pcm;

  always #5 clk = ~clk;

  audio_frontend #(.DECIM_LOG(DECIM_LOG), .GAIN_SHIFT(GAIN_SHIFT)) dut (.*);

  int errors = 0;

  // Drive a 32-bit I2S slot aligned to the WS edge that starts the slot
  task automatic send_i2s_slot(input logic [23:0] data);   
    i2s_sd <= 1'b0;
    for (int i = 23; i >= 0; i--) begin
      @(negedge i2s_sck);
      i2s_sd <= data[i];
    end
    for (int i = 0; i < 7; i++) begin
      @(negedge i2s_sck);
      i2s_sd <= 1'b0;
    end
  endtask

  initial begin
    repeat (5) @(posedge clk);
    rst <= 0;

    // Feed 41 stereo frames so 5 full 8-sample decimation windows complete.
    //   Voice = +16000 -> (16000 * 492 / 512) >>> 4 = +960
    //   Noise = -32000 -> (-32000 * 492 / 512) >>> 4 = -1922
    for (int f = 0; f < 41; f++) begin
      @(negedge i2s_ws);
      send_i2s_slot(24'sd16000);
      @(posedge i2s_ws);
      send_i2s_slot(-24'sd32000);
      if (f == 39) begin
        @(posedge pair_valid);
        #20;
        if (voice_pcm !== 16'sd960 || noise_pcm !== -16'sd1922) begin
          $error("FAIL: Expected voice_pcm=960, noise_pcm=-1922, got voice=%0d, noise=%0d",
                 voice_pcm, noise_pcm);
          errors++;
        end
      end
    end

    if (errors == 0) $display("PASS: tb_audio_frontend (voice=%0d, noise=%0d)", voice_pcm, noise_pcm);
    else             $fatal(1, "FAIL: tb_audio_frontend with %0d errors", errors);
    $finish;
  end
endmodule