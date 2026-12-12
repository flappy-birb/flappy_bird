`timescale 1ns/1ps
/ Adaptive Normalized Least Mean Squares (NLMS) noise canceller.
// Uses a TAPS-tap adaptive FIR filter on reference noise_in to estimate and subtract
// correlated ambient noise from primary voice_in (clean_out = e[n] = d[n] - y[n]).
module nlms_canceller #(
  parameter TAPS     = 32,
  parameter TAP_BITS = 5,
  parameter MU_SHIFT = 5
) (
  input  logic               clk, rst,
  input  logic               in_valid,
  input  logic signed [15:0] voice_in,
  input  logic signed [15:0] noise_in,
  output logic               out_valid,
  output logic signed [15:0] clean_out
);
  typedef enum logic [3:0] {
    IDLE,
    FIR_RD,
    FIR_MUL,
    FIR_ACC,
    FIR_DONE,
    ERR_CALC,
    UPD_RD,
    UPD_MUL,
    UPD_WR,
    DONE
  } st_t;

  st_t                 st       = IDLE;
  logic [TAP_BITS-1:0] k        = 0;
  logic [TAP_BITS-1:0] wr_ptr   = 0;
  logic signed [15:0]  d_hold   = 0;
  logic signed [39:0]  acc      = 0;
  logic [31:0]         pwr_acc  = 0;
  logic signed [15:0]  err_q    = 0;
  logic signed [15:0]  step_err = 0;

  logic                x_we, w_we;
  logic [TAP_BITS-1:0] x_addr, w_addr;
  logic [15:0]         x_wdata, w_wdata;
  logic signed [15:0]  xk, wk;
  logic signed [31:0]  prod;
  logic [15:0]         abs_xk;
  logic signed [15:0]  err_sat, next_step_err, w_sat;

  // Circular buffer pointers for the noise delay line
  wire [TAP_BITS-1:0] next_wr_ptr = wr_ptr + 1'b1;
  wire [TAP_BITS-1:0] tap_x_addr  = wr_ptr - k;

  // RAM read/write control for noise samples (x) and filter weights (w)
  always_comb begin
    x_we    = 1'b0;
    x_addr  = tap_x_addr;
    x_wdata = noise_in;

    w_we    = 1'b0;
    w_addr  = k;
    w_wdata = 16'd0;

    case (st)
      IDLE: begin
        if (in_valid) begin
          x_we    = 1'b1;
          x_addr  = next_wr_ptr;
          x_wdata = noise_in;
        end
      end
      UPD_WR: begin
        w_we    = 1'b1;
        w_addr  = k;
        w_wdata = w_sat;
      end
      default: ;
    endcase
  end

  nlms_ram_bank #(.TAPS(TAPS), .TAP_BITS(TAP_BITS)) u_ram (
    .clk(clk),
    .x_we(x_we), .x_addr(x_addr), .x_wdata(x_wdata), .xk(xk),
    .w_we(w_we), .w_addr(w_addr), .w_wdata(w_wdata), .wk(wk)
  );

  // Shared multiplier and normalization math
  nlms_math #(.MU_SHIFT(MU_SHIFT)) u_math (
    .clk(clk),
    .mul_sel_upd(st == UPD_MUL),
    .xk(xk), .wk(wk),
    .step_err(step_err),
    .d_hold(d_hold),
    .acc(acc),
    .pwr_acc(pwr_acc),
    .err_q(err_q),
    .prod(prod),
    .abs_xk(abs_xk),
    .err_sat(err_sat),
    .next_step_err(next_step_err),
    .w_sat(w_sat)
  );

  always_ff @(posedge clk) begin
    out_valid <= 1'b0;
    if (rst) begin
      st     <= IDLE;
      k      <= 0;
      wr_ptr <= 0;
    end else begin
      case (st)
        // Store new sample pair and reset accumulators
        IDLE: begin
          if (in_valid) begin
            wr_ptr  <= next_wr_ptr;
            d_hold  <= voice_in;
            k       <= 0;
            acc     <= 40'sd0;
            pwr_acc <= 32'd256;
            st      <= FIR_RD;
          end
        end
        // Run FIR filter to estimate noise and sum signal power
        FIR_RD:  st <= FIR_MUL;
        FIR_MUL: begin
          pwr_acc <= pwr_acc + {16'd0, abs_xk};
          st      <= FIR_ACC;
        end
        FIR_ACC: begin
          acc <= acc + {{8{prod[31]}}, prod};
          if (k == TAPS - 1) st <= FIR_DONE;
          else begin
            k  <= k + 1'b1;
            st <= FIR_RD;
          end
        end
        // Subtract estimated noise from voice and find normalized step size
        FIR_DONE: begin
          err_q <= err_sat;
          st    <= ERR_CALC;
        end
        ERR_CALC: begin
          step_err <= next_step_err;
          k        <= 0;
          st       <= UPD_RD;
        end
        // Update filter weights for the next sample
        UPD_RD:  st <= UPD_MUL;
        UPD_MUL: st <= UPD_WR;
        UPD_WR: begin
          if (k == TAPS - 1) st <= DONE;
          else begin
            k  <= k + 1'b1;
            st <= UPD_RD;
          end
        end
        DONE: begin
          clean_out <= err_q;
          out_valid <= 1'b1;
          st        <= IDLE;
        end
        default: st <= IDLE;
      endcase
    end
  end
endmodule
