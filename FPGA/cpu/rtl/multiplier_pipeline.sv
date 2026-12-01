import RiscV_32_Definitions::*;

module multiplier_pipeline #(
    parameter int WIDTH = 32
) (
    // Control signals
    input  logic clk,
    input  logic rst_n,
    input  logic enable,
    input  logic in_valid,
    output logic out_valid,
    input  logic sel_upper_result,
    input  logic left_signed,
    input  logic right_signed,

    // Datapath
    input  logic [WIDTH-1:0] left,
    input  logic [WIDTH-1:0] right,
    output logic [WIDTH-1:0] result
);


typedef struct packed {
    logic signed [33:0] p01, p10;
    logic signed [16:0] a_lo_reg, a_hi_reg, b_lo_reg, b_hi_reg;
    logic is_valid;
    logic sel_upper_result;
} stage1_regs_t;

typedef struct packed {
    logic signed [33:0] sum_p01_p10;
    logic signed [33:0] p00;
    logic signed [33:0] p11;
    logic is_valid;
    logic sel_upper_result;
} stage2_regs_t;

typedef struct packed {
    logic [31:0] result_lo, result_hi;
    logic is_valid;
    logic sel_upper_result;
} stage3_regs_t;

// Registers
stage1_regs_t stage1_regs;
stage2_regs_t stage2_regs;
stage3_regs_t stage3_regs;

always_ff @(posedge clk) begin
    // Stage 1
    logic signed [16:0] a_lo, a_hi;
    logic signed [16:0] b_lo, b_hi;

    // Stage 2
    logic signed [33:0] mid, sum_p01_p10;
    logic [31:0] result_lo;
    logic [33:0] result_hi;

    if (!rst_n) begin
        stage1_regs.is_valid <= 1'b0;
        stage2_regs.is_valid <= 1'b0;
        stage3_regs.is_valid <= 1'b0;
    end else if (!enable) begin
        stage1_regs <= stage1_regs;
        stage2_regs <= stage2_regs;
        stage3_regs <= stage3_regs;
    end else begin
        // Multiplier Stage 1: Compute Middle Partial Products
        a_lo = $signed({1'b0, left[15:0]});
        b_lo = $signed({1'b0, right[15:0]});
        a_hi = $signed({left_signed & left[31], left[31:16]});
        b_hi = $signed({right_signed & right[31], right[31:16]});

        stage1_regs.p01 <= a_lo * b_hi;
        stage1_regs.p10 <= a_hi * b_lo;
        stage1_regs.a_lo_reg <= a_lo;
        stage1_regs.a_hi_reg <= a_hi;
        stage1_regs.b_lo_reg <= b_lo;
        stage1_regs.b_hi_reg <= b_hi;

        stage1_regs.sel_upper_result <= sel_upper_result;
        stage1_regs.is_valid <= in_valid;

        // Multiplier Stage 2: Compute Outer Partial Products and first term of middle sum
        stage2_regs.sum_p01_p10 <= stage1_regs.p01 + stage1_regs.p10;
        stage2_regs.p00 <= stage1_regs.a_lo_reg * stage1_regs.b_lo_reg;
        stage2_regs.p11 <= stage1_regs.a_hi_reg * stage1_regs.b_hi_reg;

        stage2_regs.sel_upper_result <= stage1_regs.sel_upper_result;
        stage2_regs.is_valid <= stage1_regs.is_valid;

        // Multiplier Stage 3: Assemble into high and low results
        mid       = stage2_regs.sum_p01_p10 + $signed({18'b0, stage2_regs.p00[31:16]});
        result_lo = {mid[15:0], stage2_regs.p00[15:0]};
        result_hi = stage2_regs.p11 + (mid >>> 16);

        stage3_regs.result_hi <= result_hi[31:0];
        stage3_regs.result_lo <= result_lo;
        stage3_regs.is_valid  <= stage2_regs.is_valid;
        stage3_regs.sel_upper_result <= stage2_regs.sel_upper_result;
    end
end

// Output and result selection (4th cycle from issue)
assign result = stage3_regs.sel_upper_result ? stage3_regs.result_hi : stage3_regs.result_lo;
assign out_valid = stage3_regs.is_valid;

endmodule