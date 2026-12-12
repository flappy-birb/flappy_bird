`timescale 1ns/1ps

// Behavioral model for Lattice iCE40 UltraPlus HSOSC primitive
module HSOSC #(
  parameter CLKHF_DIV = 2'b00
) (
  input  logic CLKHFPU,
  input  logic CLKHFEN,
  output logic CLKHF = 1'b0
);
  // 12 MHz period = 83.333 ns (half-period = 41.667 ns)
  always #41.667 begin
    if (CLKHFPU && CLKHFEN) CLKHF = ~CLKHF;
    else                    CLKHF = 1'b0;
  end
endmodule

module tb_top;
  logic       i2s_sd = 0;
  logic       mode_sw = 1'b1;
  logic [2:0] tone_sel = 3'd2; // Bin ~44 (~1001 Hz at DECIM_LOG=1)
  logic       i2s_sck;
  logic       i2s_ws;
  logic       uart_tx;
  logic       sound;
  logic       clk;

  top dut (.*);

  // Override USE_SPRAM=0 for behavioral sim and DECIM_LOG=1 for 4x faster frame rate
  defparam dut.core.USE_SPRAM = 0;
  defparam dut.core.DECIM_LOG = 1;

  int errors = 0;
  logic [7:0] rx_bytes [0:7];
  localparam int UART_DIV = 104;

  // Capture the first 8-byte UART telemetry packet transmitted by top
  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(1, tb_top, dut);

    // Wait until internal reset finishes (~256 clocks) and sound asserts
    @(posedge sound);

    for (int idx = 0; idx < 8; idx++) begin
      @(negedge uart_tx);
      repeat (UART_DIV / 2) @(posedge clk);
      if (uart_tx !== 1'b0) begin
        $error("FAIL: Bad start bit on byte %0d", idx);
        errors++;
      end
      for (int b = 0; b < 8; b++) begin
        repeat (UART_DIV) @(posedge clk);
        rx_bytes[idx][b] = uart_tx;
      end
      repeat (UART_DIV) @(posedge clk);
      if (uart_tx !== 1'b1) begin
        $error("FAIL: Bad stop bit on byte %0d", idx);
        errors++;
      end
    end

    if (rx_bytes[0] !== 8'hA5 || rx_bytes[7] !== 8'h5A) begin
      $error("FAIL: Invalid UART framing headers: start=0x%h end=0x%h", rx_bytes[0], rx_bytes[7]);
      errors++;
    end

    if ({rx_bytes[5], rx_bytes[6]} < 16'd970 || {rx_bytes[5], rx_bytes[6]} > 16'd1030) begin
      $error("FAIL: Expected UART reported frequency ~1001 Hz, got %0d Hz",
             {rx_bytes[5], rx_bytes[6]});
      errors++;
    end

    if (errors == 0) $display("PASS: tb_top (UART packet: %h | bin=%0d mag=%0d freq=%0d Hz | %h)",
                              rx_bytes[0],
                              {rx_bytes[1], rx_bytes[2]},
                              {rx_bytes[3], rx_bytes[4]},
                              {rx_bytes[5], rx_bytes[6]},
                              rx_bytes[7]);
    else             $fatal(1, "FAIL: tb_top with %0d errors", errors);
    $finish;
  end
endmodule