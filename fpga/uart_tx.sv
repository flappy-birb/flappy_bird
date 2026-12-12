`timescale 1ns/1ps
module uart_tx #(parameter DIV = 104) (   // 12 MHz / 104 = ~115200 baud
  input  logic       clk,
  input  logic [7:0] data,
  input  logic       start,
  output logic       busy = 1'b0,
  output logic       tx   = 1'b1
);
  logic [9:0] sh   = 10'h3FF; // 10-bit shift register: {stop(1), data[7:0], start(0)}
  logic [6:0] cnt  = 0;       // Baud clock divider counter
  logic [3:0] bits = 0;       // Transmitted bit counter (0..9)

  // Idle high until start pulse loads frame, then shift out 1 bit every DIV clock cycles
  always_ff @(posedge clk) begin
    if (!busy) begin
      tx <= 1'b1;
      if (start) begin sh <= {1'b1, data, 1'b0}; busy <= 1'b1; cnt <= 0; bits <= 0; end
    end else begin
      tx <= sh[0];
      if (cnt == DIV-1) begin
        cnt <= 0; sh <= {1'b1, sh[9:1]}; bits <= bits + 1'b1;
        if (bits == 4'd9) busy <= 1'b0;
      end else cnt <= cnt + 1'b1;
    end
  end
endmodule
