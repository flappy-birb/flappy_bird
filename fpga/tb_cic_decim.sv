`timescale 1ns/1ps

module tb_cic_decim;
  localparam IN_W  = 24;
  localparam R_LOG = 3; // Decimation R = 8

  logic                   clk = 0, rst = 1;
  logic                   in_valid = 0;
  logic signed [IN_W-1:0] din = 0;
  logic                   out_valid;
  logic signed [IN_W-1:0] dout;

  always #5 clk = ~clk;

  cic_decim #(.IN_W(IN_W), .R_LOG(R_LOG)) dut (.*);

  int errors = 0;
  logic signed [IN_W-1:0] last_dout = 0;

  initial begin
    repeat (3) @(posedge clk);
    rst <= 0;
    repeat (3) @(posedge clk);

    // Feed constant DC value of 1000 for 40 samples (5 decimated outputs)
    // 3-stage CIC DC gain is R^3 = 8^3 = 512, shifted right by 3*R_LOG=9
    for (int i = 0; i < 40; i++) begin
      @(posedge clk);
      in_valid <= 1'b1;
      din      <= 24'sd1000;
      @(posedge clk);
      in_valid <= 1'b0;
      repeat (2) @(posedge clk);
    end

    if (last_dout !== 24'sd1000) begin
      $error("FAIL: CIC DC step response expected 1000, got %0d", last_dout);
      errors++;
    end

    if (errors == 0) $display("PASS: tb_cic_decim");
    else             $fatal(1, "FAIL: tb_cic_decim with %0d errors", errors);
    $finish;
  end

  always @(posedge clk) begin
    if (out_valid) last_dout <= dout;
  end
endmodule
