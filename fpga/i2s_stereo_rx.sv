`timescale 1ns/1ps

module i2s_stereo_rx (
  input  logic               clk,
  output logic               sck,
  output logic               ws,
  input  logic               sd,
  output logic signed [23:0] voice_sample,   // Left channel (WS = 0)
  output logic               voice_valid,    // 1-clk pulse @ 46.875 kHz
  output logic signed [23:0] noise_sample,   // Right channel (WS = 1)
  output logic               noise_valid     // 1-clk pulse @ 46.875 kHz
);
  logic [1:0]  ph   = 0;
  logic [5:0]  bc   = 0;
  logic        sd_q = 0;
  logic [22:0] sh   = 0;

  assign sck = ph[1];
  assign ws  = bc[5];

  wire [4:0] bit_i   = bc[4:0];
  wire       in_slot = (bit_i >= 5'd1) && (bit_i <= 5'd24);

  always_ff @(posedge clk) begin
    ph          <= ph + 1'b1;
    if (ph == 2'd3) bc <= bc + 1'b1;
    sd_q        <= sd;
    voice_valid <= 1'b0;
    noise_valid <= 1'b0;

    if (ph == 2'd2 && in_slot) begin
      sh <= {sh[21:0], sd_q};
      if (bit_i == 5'd24) begin
        if (bc[5] == 1'b0) begin
          voice_sample <= {sh, sd_q};
          voice_valid  <= 1'b1;
        end else begin
          noise_sample <= {sh, sd_q};
          noise_valid  <= 1'b1;
        end
      end
    end
  end
endmodule
