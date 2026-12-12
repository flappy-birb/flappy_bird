`timescale 1ns/1ps

module tb_fft_rom_bank;
  localparam LOGN    = 10;
  localparam TW_LOGN = 12;
  localparam N       = 1 << LOGN;
  localparam QV      = N / 4;

  logic               clk = 0;
  logic [LOGN-1:0]    hann_addr;
  logic [15:0]        hann_q;
  logic [LOGN-2:0]    ti;
  logic               sel_sin;
  logic signed [15:0] tw_cos;
  logic signed [15:0] tw_sin;

  always #5 clk = ~clk;

  fft_rom_bank #(.LOGN(LOGN), .TW_LOGN(TW_LOGN)) dut (.*);

  int errors = 0;

  initial begin
    // Verify Hann ROM symmetry: hann[0] == 0, hann[N/2] == 16'hffff, hann[k] == hann[N-k]
    @(posedge clk);
    hann_addr = 10'd0;
    @(posedge clk); #1;
    if (hann_q !== 16'h0000) begin
      $error("FAIL: hann[0] expected 0000, got %h", hann_q);
      errors++;
    end

    hann_addr = 10'd512;
    @(posedge clk); #1;
    if (hann_q !== 16'hffff) begin
      $error("FAIL: hann[512] expected ffff, got %h", hann_q);
      errors++;
    end

    // Check symmetry across several points
    for (int k = 1; k < 512; k += 37) begin
      logic [15:0] val_lo, val_hi;
      hann_addr = k[9:0];
      @(posedge clk); #1;
      val_lo = hann_q;

      hann_addr = 10'd1024 - k[9:0];
      @(posedge clk); #1;
      val_hi = hann_q;

      if (val_lo !== val_hi) begin
        $error("FAIL: Hann symmetry mismatch at k=%0d (%h vs %h)", k, val_lo, val_hi);
        errors++;
      end
    end

    // Verify Quarter-Wave Twiddle Mirroring & Sign Inversion
    // Test ti = 0 (cos = +1, sin = 0) and ti = QV (cos = 0, sin = -1)
    ti = 9'd0; sel_sin = 1'b0;
    @(posedge clk); #1;
    if (tw_cos <= 0) begin
      $error("FAIL: tw_cos at ti=0 should be positive, got %0d", tw_cos);
      errors++;
    end

    ti = 9'd256; sel_sin = 1'b1; // QV = 256
    @(posedge clk); #1;
    if (tw_sin >= 0) begin
      $error("FAIL: tw_sin at ti=QV should be negative, got %0d", tw_sin);
      errors++;
    end

    // Test quadrant mirroring: cos(QV + d) == -cos(QV - d)
    for (int d = 1; d < 256; d += 25) begin
      logic signed [15:0] c_lo, c_hi;
      ti = QV - d[8:0]; sel_sin = 1'b0;
      @(posedge clk); #1;
      c_lo = tw_cos;

      ti = QV + d[8:0]; sel_sin = 1'b0;
      @(posedge clk); #1;
      c_hi = tw_cos;

      if (c_hi !== -c_lo) begin
        $error("FAIL: Twiddle cos mirror mismatch at d=%0d (%0d vs %0d)", d, c_lo, c_hi);
        errors++;
      end
    end

    if (errors == 0) $display("PASS: tb_fft_rom_bank");
    else             $fatal(1, "FAIL: tb_fft_rom_bank with %0d errors", errors);
    $finish;
  end
endmodule
