`timescale 1ns/1ps

module tb_uart_pitch_reporter;
  localparam LOGN     = 10;
  localparam UART_DIV = 8;

  logic            clk = 0, rst = 1;
  logic            send = 0;
  logic            sound = 0;
  logic [LOGN-1:0] bin = 0;
  logic [16:0]     mag = 0;
  logic [15:0]     freq_hz = 0;
  logic            uart_txd;

  always #5 clk = ~clk;

  uart_pitch_reporter #(.LOGN(LOGN), .UART_DIV(UART_DIV)) dut (.*);

  int errors = 0;
  logic [7:0] rx_bytes [0:7];

  task automatic capture_frame();
    for (int idx = 0; idx < 8; idx++) begin
      // Wait for start bit falling edge
      @(negedge uart_txd);
      repeat (UART_DIV / 2) @(posedge clk);
      if (uart_txd !== 1'b0) begin
        $error("FAIL: Bad start bit on byte %0d", idx);
        errors++;
      end
      for (int b = 0; b < 8; b++) begin
        repeat (UART_DIV) @(posedge clk);
        rx_bytes[idx][b] = uart_txd;
      end
      repeat (UART_DIV) @(posedge clk); // Stop bit
      if (uart_txd !== 1'b1) begin
        $error("FAIL: Bad stop bit on byte %0d", idx);
        errors++;
      end
    end
  endtask

  initial begin
    repeat (3) @(posedge clk);
    rst <= 0;
    repeat (3) @(posedge clk);

    // sound = 1, bin = 0x004D (77), mag = 0x1_0123 (saturates to 0xFFFF), freq = 0x01B8 (440)
    @(posedge clk);
    sound   <= 1'b1;
    bin     <= 10'd77;
    mag     <= 17'h1_0123;
    freq_hz <= 16'd440;
    send    <= 1'b1;
    @(posedge clk);
    send    <= 1'b0;

    capture_frame();

    if (rx_bytes[0] !== 8'hA5 ||
        {rx_bytes[1], rx_bytes[2]} !== 16'd77 ||
        {rx_bytes[3], rx_bytes[4]} !== 16'hFFFF ||
        {rx_bytes[5], rx_bytes[6]} !== 16'd440 ||
        rx_bytes[7] !== 8'h5A) begin
      $error("FAIL Case 1: Packet mismatch: %h %h %h %h %h %h %h %h",
             rx_bytes[0], rx_bytes[1], rx_bytes[2], rx_bytes[3],
             rx_bytes[4], rx_bytes[5], rx_bytes[6], rx_bytes[7]);
      errors++;
    end

    // sound = 0 -> bin and freq must be zeroed in packet
    repeat (10) @(posedge clk);
    @(posedge clk);
    sound   <= 1'b0;
    bin     <= 10'd77;
    mag     <= 17'd30;
    freq_hz <= 16'd440;
    send    <= 1'b1;
    @(posedge clk);
    send    <= 1'b0;

    capture_frame();

    if (rx_bytes[0] !== 8'hA5 ||
        {rx_bytes[1], rx_bytes[2]} !== 16'd0 ||
        {rx_bytes[3], rx_bytes[4]} !== 16'd30 ||
        {rx_bytes[5], rx_bytes[6]} !== 16'd0 ||
        rx_bytes[7] !== 8'h5A) begin
      $error("FAIL Case 2: Muted packet mismatch");
      errors++;
    end

    if (errors == 0) $display("PASS: tb_uart_pitch_reporter");
    else             $fatal(1, "FAIL: tb_uart_pitch_reporter with %0d errors", errors);
    $finish;
  end
endmodule
