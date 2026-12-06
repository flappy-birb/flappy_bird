`timescale 1ns/1ps
module uart_tx #(parameter DIV = 104) (   // 12 MHz / 104 = ~115200 baud
  input  logic       clk,
  input  logic [7:0] data,
  input  logic       start,
  output logic       busy = 1'b0,
  output logic       tx   = 1'b1
);
  logic [9:0] sh   = 10'h3FF;
  logic [6:0] cnt  = 0;
  logic [3:0] bits = 0;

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
