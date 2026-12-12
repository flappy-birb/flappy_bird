`timescale 1ns/1ps

module tb_pitch_core;
  localparam LOGN     = 10;
  localparam UART_DIV = 16;

  logic            clk = 0, rst = 1;
  logic            mode_sw = 0;
  logic [2:0]      tone_sel = 3'd0;
  logic            i2s_sck;
  logic            i2s_ws;
  logic            i2s_sd = 0;
  logic            uart_txd;
  logic            valid_o;
  logic [LOGN-1:0] bin_o;
  logic [16:0]     mag_o;
  logic [15:0]     freq_o;
  logic            sound_o;
  logic            settling_o;

  always #5 clk = ~clk;

  
  pitch_core #(
    .LOGN(LOGN),
    .USE_SPRAM(0),
    .DECIM_LOG(1),
    .UART_DIV(UART_DIV)
  ) dut (.*);

  int errors = 0;

  // With DECIM_LOG = 1: FS_HZ = 23437 Hz
  // tone_sel = 4 -> step = 4 * 1400 = 5600 -> freq = (5600 / 65536) * 23437 = 2002.6 Hz
  // Expected FFT Bin = round(2002.6 / (23437 / 1024)) = 87 or 88
  // Expected reported freq_o = (bin_o * 23437) >> 10 = ~1991 to 2014 Hz
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(1, tb_pitch_core, dut);

    repeat (5) @(posedge clk);
    rst <= 0;

    // Select internal tone generator mode (mode_sw = 1), tone_sel = 4
    mode_sw  <= 1'b1;
    tone_sel <= 3'd4;

    // Wait for 2 frames (Frame 0 clears settling_o; Frame 1 outputs valid_o)
    @(posedge valid_o);
    #20;

    if (sound_o !== 1'b1) begin
      $error("FAIL: Expected sound_o=1 for tone_sel=4, got 0");
      errors++;
    end

    if (bin_o < 10'd86 || bin_o > 10'd89) begin
      $error("FAIL: Expected bin_o around 87-88, got %0d", bin_o);
      errors++;
    end

    if (freq_o < 16'd1970 || freq_o > 16'd2040) begin
      $error("FAIL: Expected freq_o around 2002 Hz, got %0d Hz", freq_o);
      errors++;
    end

    if (errors == 0) $display("PASS: tb_pitch_core (bin=%0d, mag=%0d, freq=%0d Hz)",
                              bin_o, mag_o, freq_o);
    else             $fatal(1, "FAIL: tb_pitch_core with %0d errors", errors);
    $finish;
  end
endmodule