`timescale 1ns/1ps

module pcm_gain_sat #(
  parameter GAIN_SHIFT = 4
) (
  input  logic signed [23:0] din,
  output logic signed [15:0] dout
);
  wire signed [31:0] ext = din;
  wire signed [31:0] amp = (ext <<< GAIN_SHIFT) >>> 8;

  assign dout = (amp >  32'sd32767) ? 16'sd32767 :
                (amp < -32'sd32768) ? -16'sd32768 : amp[15:0];
endmodule
