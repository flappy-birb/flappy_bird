`timescale 1ns/1ps
// Formats and transmits the 8-byte big-endian UART telemetry frame:
//   [0xA5, bin[15:8], bin[7:0], mag[15:8], mag[7:0], freq[15:8], freq[7:0], 0x5A]
module uart_pitch_reporter #(
  parameter LOGN     = 10,
  parameter UART_DIV = 104
) (
  input  logic            clk, rst,
  input  logic            send,
  input  logic            sound,
  input  logic [LOGN-1:0] bin,
  input  logic [16:0]     mag,
  input  logic [15:0]     freq_hz,
  output logic            uart_txd
);
  wire [15:0] mag16 = mag[16] ? 16'hFFFF : mag[15:0];
  wire [15:0] bin16 = {{(16-LOGN){1'b0}}, bin};

  logic [63:0] rep   = 0;
  logic [3:0]  rep_i = 8;
  logic [7:0]  tx_data;
  logic        tx_start = 0;
  logic        tx_busy;

  uart_tx #(.DIV(UART_DIV)) u_tx (
    .clk, .data(tx_data), .start(tx_start), .busy(tx_busy), .tx(uart_txd)
  );

  always_ff @(posedge clk) begin
    tx_start <= 1'b0;
    if (rst) begin
      rep_i <= 8;
    end else if (send && rep_i == 8) begin
      rep   <= {8'hA5, sound ? bin16 : 16'd0, mag16, sound ? freq_hz : 16'd0, 8'h5A};
      rep_i <= 0;
    end else if (rep_i < 8 && !tx_busy && !tx_start) begin
      tx_data  <= rep[63 - 8*rep_i -: 8];
      tx_start <= 1'b1;
      rep_i    <= rep_i + 1'b1;
    end
  end
endmodule
