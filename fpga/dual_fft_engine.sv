`timescale 1ns/1ps
// Dual-channel N-point radix-2 decimation-in-time (DIT) FFT controller.
module dual_fft_engine #(
  parameter LOGN      = 10,
  parameter USE_SPRAM = 1,
  parameter TW_LOGN   = 12,
  parameter MIN_BIN   = 12,
  parameter MAX_BIN   = 175
) (
  input  logic               clk, rst,
  input  logic               pair_valid,
  input  logic signed [15:0] voice_sample,
  input  logic signed [15:0] noise_sample,
  output logic               bin_valid,
  output logic [LOGN-1:0]    bin_idx,
  output logic [16:0]        voice_mag,
  output logic [16:0]        noise_mag,
  output logic               frame_done
);
  localparam N = 1 << LOGN;
  // FSM states: sample capture/windowing -> 9-cycle radix-2 butterfly -> magnitude readout
  typedef enum logic [4:0] {
    CAP_IDLE, CAP_WIN_V, CAP_WIN_N, CAP_WR_N,
    B0, B1, B2, B3, B4, B5, B6, B7, B8,
    PV0, PV1, PN0, PN1,
    DN
  } st_t;

  st_t                st         = CAP_IDLE;
  logic               ch         = 1'b0;
  logic [LOGN-1:0]    cnt        = 0;
  logic [3:0]         stage      = 0;
  logic [LOGN-2:0]    j          = 0;
  logic signed [15:0] v_hold     = 0;
  logic signed [15:0] n_hold     = 0;
  logic signed [15:0] ar, ai, br, bi, wr, wi;
  logic [16:0]        v_mag_hold = 0;

  // Butterfly index and twiddle index generation
  wire [LOGN-1:0] half  = {{(LOGN-1){1'b0}}, 1'b1} << stage;
  wire [LOGN-1:0] kk    = {1'b0, j} & (half - 1'b1);
  wire [LOGN-1:0] a_idx = (({1'b0, j} >> stage) << (stage + 4'd1)) | kk;
  wire [LOGN-1:0] b_idx = a_idx | half;
  wire [LOGN-2:0] ti    = kk[LOGN-2:0] << ((LOGN-1) - stage);

  function automatic [LOGN-1:0] brev(input [LOGN-1:0] x);
    for (int i = 0; i < LOGN; i++) brev[i] = x[LOGN-1-i];
  endfunction

  // Submodule interconnects
  logic signed [15:0] wre, wim, rre, rim;
  logic [LOGN:0]      raddr, waddr;
  logic               we;
  logic [15:0]        hann_q;
  logic signed [15:0] tw_cos, tw_sin;
  logic signed [15:0] win_sample, sa_r, sa_i, sb_r, sb_i;
  logic [16:0]        mag;

  fft_complex_ram #(.LOGN(LOGN), .USE_SPRAM(USE_SPRAM)) u_ram (
    .clk(clk), .we(we), .raddr(raddr), .waddr(waddr),
    .wre(wre), .wim(wim), .rre(rre), .rim(rim)
  );

  fft_rom_bank #(.LOGN(LOGN), .TW_LOGN(TW_LOGN)) u_roms (
    .clk(clk), .hann_addr(cnt), .hann_q(hann_q),
    .ti(ti), .sel_sin(st == B1), .tw_cos(tw_cos), .tw_sin(tw_sin)
  );

  // Time-multiplex the single DSP multiplier across windowing and complex butterfly products
  logic [2:0] mul_mode;
  always_comb begin
    case (st)
      CAP_WIN_V: mul_mode = 3'd0;
      CAP_WIN_N: mul_mode = 3'd1;
      B3:        mul_mode = 3'd2;
      B4:        mul_mode = 3'd3;
      B5:        mul_mode = 3'd4;
      default:   mul_mode = 3'd5; // B6
    endcase
  end

  fft_datapath u_dp (
    .clk(clk),
    .mul_mode(mul_mode),
    .acc_r_ld(st == B4),
    .acc_r_sub(st == B5),
    .acc_i_ld(st == B6),
    .acc_i_add(st == B7),
    .v_hold(v_hold), .n_hold(n_hold), .hann_q(hann_q),
    .ar(ar), .ai(ai), .br(br), .bi(bi), .wr(wr), .wi(wi),
    .rre(rre), .rim(rim),
    .win_sample(win_sample),
    .sa_r(sa_r), .sa_i(sa_i), .sb_r(sb_r), .sb_i(sb_i),
    .mag(mag)
  );

  // Memory port muxing
  always_comb begin
    we = 1'b0; waddr = 0; wre = 0; wim = 0; raddr = 0;
    case (st)
      CAP_WIN_N: begin we = 1'b1; waddr = {1'b0, brev(cnt)}; wre = win_sample; wim = 0; end
      CAP_WR_N:  begin we = 1'b1; waddr = {1'b1, brev(cnt)}; wre = win_sample; wim = 0; end
      B0:        raddr = {ch, a_idx};
      B1:        raddr = {ch, b_idx};
      B7:        begin we = 1'b1; waddr = {ch, a_idx}; wre = sa_r; wim = sa_i; end
      B8:        begin we = 1'b1; waddr = {ch, b_idx}; wre = sb_r; wim = sb_i; end
      PV0:       raddr = {1'b0, cnt};
      PN0:       raddr = {1'b1, cnt};
      default: ;
    endcase
  end

  always_ff @(posedge clk) begin
    bin_valid  <= 1'b0;
    frame_done <= 1'b0;
    if (rst) begin
      st <= CAP_IDLE; cnt <= 0; ch <= 1'b0;
    end else case (st)
      // Capture N sample pairs, apply Hann window, and store in bit-reversed order
      CAP_IDLE: begin
        if (pair_valid) begin
          v_hold <= voice_sample;
          n_hold <= noise_sample;
          st     <= CAP_WIN_V;
        end
      end
      CAP_WIN_V: st <= CAP_WIN_N;
      CAP_WIN_N: st <= CAP_WR_N;
      CAP_WR_N: begin
        if (cnt == N-1) begin
          cnt <= 0; ch <= 1'b0; stage <= 0; j <= 0; st <= B0;
        end else begin
          cnt <= cnt + 1'b1;
          st  <= CAP_IDLE;
        end
      end
      // Execute 9-cycle radix-2 butterfly across all stages for voice (ch=0) then noise (ch=1)
      B0: st <= B1;
      B1: begin
            ar <= rre; ai <= rim;
            wr <= tw_cos;
            st <= B2;
          end
      B2: begin
            br <= rre; bi <= rim;
            wi <= tw_sin;
            st <= B3;
          end
      B3: st <= B4;
      B4: st <= B5;
      B5: st <= B6;
      B6: st <= B7;
      B7: st <= B8;
      B8: begin
            if (j == N/2-1) begin
              j <= 0;
              if (stage == LOGN-1) begin
                if (!ch) begin
                  ch <= 1'b1; stage <= 0; st <= B0;
                end else begin
                  cnt <= MIN_BIN; st <= PV0;
                end
              end else begin
                stage <= stage + 1'b1; st <= B0;
              end
            end else begin
              j <= j + 1'b1; st <= B0;
            end
          end
      // Read voice and noise magnitudes per target bin and emit paired outputs
      PV0: st <= PV1;
      PV1: begin
             v_mag_hold <= mag;
             st         <= PN0;
           end
      PN0: st <= PN1;
      PN1: begin
             bin_valid <= 1'b1;
             bin_idx   <= cnt;
             voice_mag <= v_mag_hold;
             noise_mag <= mag;
             if (cnt == MAX_BIN) st <= DN;
             else begin cnt <= cnt + 1'b1; st <= PV0; end
           end
      DN: begin
            frame_done <= 1'b1;
            cnt        <= 0;
            st         <= CAP_IDLE;
          end
      default: st <= CAP_IDLE;
    endcase
  end
endmodule
