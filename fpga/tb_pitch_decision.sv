`timescale 1ns/1ps

module tb_pitch_decision;
  localparam LOGN         = 10;
  localparam FS_HZ        = 5859;
  localparam SOUND_THRESH = 48;

  logic            clk = 0, rst = 1;
  logic            sub_done = 0;
  logic [LOGN-1:0] pk_bin = 0;
  logic [16:0]     pk_mag = 0;
  logic            valid_o;
  logic [LOGN-1:0] bin_o;
  logic [16:0]     mag_o;
  logic [15:0]     freq_o;
  logic            sound_o;
  logic            settling_o;
  logic            rep_send;
  logic            rep_sound;
  logic [15:0]     rep_freq_hz;

  always #5 clk = ~clk;

  pitch_decision #(
    .LOGN(LOGN), .FS_HZ(FS_HZ), .SOUND_THRESH(SOUND_THRESH)
  ) dut (.*);

  int errors = 0;

  initial begin
    repeat (3) @(posedge clk);
    rst <= 0;
    @(posedge clk); #1;

    // After reset, settling_o must be high
    if (settling_o !== 1'b1) begin
      $error("FAIL: Expected settling_o=1 after reset");
      errors++;
    end

    // First sub_done clears dirty flag without asserting valid_o
    pk_bin   <= 10'd77;
    pk_mag   <= 17'd200;
    sub_done <= 1'b1;
    @(posedge clk);
    sub_done <= 1'b0;
    #1;
    if (valid_o !== 1'b0 || settling_o !== 1'b0) begin
      $error("FAIL: First frame should clear settling_o without valid_o");
      errors++;
    end

    // Second sub_done above threshold asserts valid_o, sound_o, and computes freq
    // Expected freq = (77 * 5859) >> 10 = 451143 >> 10 = 440 Hz
    pk_bin   <= 10'd77;
    pk_mag   <= 17'd200;
    sub_done <= 1'b1;
    @(posedge clk);
    sub_done <= 1'b0;
    #1;
    if (valid_o !== 1'b1 || sound_o !== 1'b1 || freq_o !== 16'd440 || bin_o !== 10'd77) begin
      $error("FAIL: Above-threshold check failed (valid=%b sound=%b freq=%0d)", valid_o, sound_o, freq_o);
      errors++;
    end

    // Frame below SOUND_THRESH sets sound_o = 0 and freq_o = 0
    pk_bin   <= 10'd77;
    pk_mag   <= 17'd47;
    sub_done <= 1'b1;
    @(posedge clk);
    sub_done <= 1'b0;
    #1;
    if (valid_o !== 1'b1 || sound_o !== 1'b0 || freq_o !== 16'd0) begin
      $error("FAIL: Below-threshold check failed (valid=%b sound=%b freq=%0d)", valid_o, sound_o, freq_o);
      errors++;
    end

    if (errors == 0) $display("PASS: tb_pitch_decision");
    else             $fatal(1, "FAIL: tb_pitch_decision with %0d errors", errors);
    $finish;
  end
endmodule
