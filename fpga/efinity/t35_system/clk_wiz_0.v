// Throwaway T35 stub: replace Xilinx clk_wiz_0 with a wire-through clock.
// Core clock is the GPIO clk_in; PLL is not used.
module clk_wiz_0 (
    output wire clk_out1,
    input  wire reset,
    output wire locked,
    input  wire clk_in1
);
    assign clk_out1 = clk_in1;
    assign locked   = 1'b1;
endmodule
