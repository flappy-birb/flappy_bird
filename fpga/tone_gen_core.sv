`timescale 1ns/1ps
// Direct Digital Synthesis (DDS) sine-wave test generator: outputs a clean tone
module tone_gen_core #(
  parameter SINE_BITS = 10,
  parameter [15:0] STEP_INC = 16'd1400  // 125.17 Hz per binary step
) (
  input  logic               clk,
  input  logic               rst,
  input  logic               sample_tick,
  input  logic [2:0]         tone_sel,
  output logic               gen_valid,
  output logic signed [15:0] gen_voice_pcm,
  output logic signed [15:0] gen_noise_pcm
);

  // 2-FF synchronizer for external switch inputs
  logic [2:0] sel_s1 = 3'd0, sel_s2 = 3'd0;
  always_ff @(posedge clk) begin
    sel_s1 <= tone_sel;
    sel_s2 <= sel_s1;
  end

  wire [15:0] phase_step = sel_s2 * STEP_INC;

  // 16-bit phase accumulator and sine lookup table
  logic [15:0] phase = 16'd0;
  logic [1:0]  tick_sr = 2'd0;
  logic signed [15:0] sine_rom [0:(1<<SINE_BITS)-1];
  initial $readmemh("sine.hex", sine_rom);

  logic signed [15:0] sine_q = 16'sd0;

  always_ff @(posedge clk) begin
    sine_q  <= (sel_s2 == 3'd0) ? 16'sd0 : sine_rom[phase[15 -: SINE_BITS]];
    tick_sr <= {tick_sr[0], 1'b0};
    if (rst) begin
      phase   <= 16'd0;
      tick_sr <= 2'd0;
    end else if (sample_tick) begin
      phase      <= (sel_s2 == 3'd0) ? 16'd0 : (phase + phase_step);
      tick_sr[0] <= 1'b1;
    end
  end

  assign gen_valid     = tick_sr[1];
  assign gen_voice_pcm = sine_q;
  assign gen_noise_pcm = 16'sd0;
endmodule
