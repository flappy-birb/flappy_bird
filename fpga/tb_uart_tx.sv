`timescale 1ns/1ps

module tb_uart_tx;
  localparam DIV = 8; // Fast baud divisor for simulation

  logic       clk = 0;
  logic [7:0] data = 8'd0;
  logic       start = 0;
  logic       busy;
  logic       tx;

  always #5 clk = ~clk;

  uart_tx #(.DIV(DIV)) dut (.*);

  int errors = 0;

  task automatic test_byte(input logic [7:0] tx_byte);
    logic [9:0] rx_frame;
    @(posedge clk);
    data  <= tx_byte;
    start <= 1'b1;
    @(posedge clk);
    start <= 1'b0;

    // Sample in the middle of each of the 10 bit periods (1 start + 8 data + 1 stop)
    for (int b = 0; b < 10; b++) begin
      repeat (DIV / 2) @(posedge clk);
      rx_frame[b] = tx;
      repeat (DIV - (DIV / 2)) @(posedge clk);
    end

    if (rx_frame[0] !== 1'b0 || rx_frame[9] !== 1'b1 || rx_frame[8:1] !== tx_byte) begin
      $error("FAIL: Sent 0x%h, captured UART frame %b (data=0x%h)", tx_byte, rx_frame, rx_frame[8:1]);
      errors++;
    end
  endtask

  initial begin
    repeat (5) @(posedge clk);
    test_byte(8'hA5);
    test_byte(8'h5A);
    test_byte(8'h00);
    test_byte(8'hFF);

    if (errors == 0) $display("PASS: tb_uart_tx");
    else             $fatal(1, "FAIL: tb_uart_tx with %0d errors", errors);
    $finish;
  end
endmodule
