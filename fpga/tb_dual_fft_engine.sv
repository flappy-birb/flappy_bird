`timescale 1ns/1ps

module tb_dual_fft_engine;
  localparam LOGN      = 10;
  localparam N         = 1 << LOGN;
  localparam USE_SPRAM = 0;
  localparam TW_LOGN   = 12;
  localparam MIN_BIN   = 12;
  localparam MAX_BIN   = 175;

  logic               clk = 0, rst = 1;
  logic               pair_valid = 0;
  logic signed [15:0] voice_sample = 0;
  logic signed [15:0] noise_sample = 0;
  logic               bin_valid;
  logic [LOGN-1:0]    bin_idx;
  logic [16:0]        voice_mag;
  logic [16:0]        noise_mag;
  logic               frame_done;

  always #5 clk = ~clk;

  dual_fft_engine #(
    .LOGN(LOGN), .USE_SPRAM(USE_SPRAM), .TW_LOGN(TW_LOGN),
    .MIN_BIN(MIN_BIN), .MAX_BIN(MAX_BIN)
  ) dut (.*);

  int errors = 0;
  logic [LOGN-1:0] v_peak_bin = 0, n_peak_bin = 0;
  logic [16:0]     v_peak_mag = 0, n_peak_mag = 0;

  // Monitor output bins and track spectral peaks
  always @(posedge clk) begin
    if (bin_valid) begin
      if (voice_mag > v_peak_mag) begin
        v_peak_mag <= voice_mag;
        v_peak_bin <= bin_idx;
      end
      if (noise_mag > n_peak_mag) begin
        n_peak_mag <= noise_mag;
        n_peak_bin <= bin_idx;
      end
    end
  end

  initial begin
    repeat (5) @(posedge clk);
    rst <= 0;
    repeat (5) @(posedge clk);

    // Feed 1024 samples:
    // Voice channel = pure tone at exact Bin 50 amplitude 16000
    // Noise channel = pure tone at exact Bin 120 amplitude 12000
    for (int n = 0; n < N; n++) begin
      real angle_v, angle_n;
      angle_v = 2.0 * 3.141592653589793 * 50.0 * n / N;
      angle_n = 2.0 * 3.141592653589793 * 120.0 * n / N;

      @(posedge clk);
      pair_valid   <= 1'b1;
      voice_sample <= 16'($rtoi(16000.0 * $cos(angle_v)));
      noise_sample <= 16'($rtoi(12000.0 * $cos(angle_n)));
      @(posedge clk);
      pair_valid   <= 1'b0;
      repeat (5) @(posedge clk);
    end

    // Wait for FFT computation and bin readout to complete
    @(posedge frame_done);
    #20;

    if (v_peak_bin !== 10'd50 || v_peak_mag < 17'd100) begin
      $error("FAIL: Voice FFT peak expected bin 50, got bin=%0d (mag=%0d)", v_peak_bin, v_peak_mag);
      errors++;
    end

    if (n_peak_bin !== 10'd120 || n_peak_mag < 17'd100) begin
      $error("FAIL: Noise FFT peak expected bin 120, got bin=%0d (mag=%0d)", n_peak_bin, n_peak_mag);
      errors++;
    end

    if (errors == 0) $display("PASS: tb_dual_fft_engine (voice_bin=%0d mag=%0d, noise_bin=%0d mag=%0d)",
                              v_peak_bin, v_peak_mag, n_peak_bin, n_peak_mag);
    else             $fatal(1, "FAIL: tb_dual_fft_engine with %0d errors", errors);
    $finish;
  end
endmodule
