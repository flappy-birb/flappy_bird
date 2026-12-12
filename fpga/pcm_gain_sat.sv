`timescale 1ns/1ps
// Scales 24-bit signed audio to 16-bit PCM with digital gain and saturation clipping.
module pcm_gain_sat #(
  parameter GAIN_SHIFT = 4
) (
  input  logic signed [23:0] din,
  output logic signed [15:0] dout
);
  // Sign-extend to 32 bits, apply 2^GAIN_SHIFT gain, and align 24-bit input to 16-bit range
  wire signed [31:0] ext = din;
  wire signed [31:0] amp = (ext <<< GAIN_SHIFT) >>> 8;

  // Clamp to signed 16-bit bounds [-32768, 32767] to prevent wrap-around distortion
  assign dout = (amp >  32'sd32767) ? 16'sd32767 :
                (amp < -32'sd32768) ? -16'sd32768 : amp[15:0];
endmodule
