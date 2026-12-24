module \helloworld~chip  (
	output [5:0] led,
	input pll_refclk,
	input reverse,
	input rstn
);
wire clk;
wire \pll_refclk~ALT ;




helloworld \helloworld~inst (
	.clk ( clk ),
	.led ( led ),
	.reverse ( reverse ),
	.rstn ( rstn )
);


EFX_PLL_V2 #(
.N (1),
.M (2),
.O (4),
.CLKOUT0_DIV (9),
.CLKOUT1_DIV (1),
.CLKOUT2_DIV (1),
.CLKOUT0_PHASE (0),
.CLKOUT1_PHASE (0),
.CLKOUT2_PHASE (0),
.FEEDBACK_CLK ("CLK0"),
.FEEDBACK_MODE ("LOCAL"),
.REFCLK_FREQ (25.0)
) pll_inst1(
	.CLKIN ( {\pll_refclk~ALT ,1'bz,1'bz,1'bz} ),
	.CLKOUT0 ( clk ),
	.CLKSEL ( {1'b1,1'b1} ),
	.FBK ( clk )
);


EFX_GPIO_V2 #(
.MODE ("INPUT"),
.IO_STANDARD ("3.3_V_LVTTL_LVCMOS"),
.IN_REG ("BYPASS"),
.PULL_OPTION ("NONE"),
.IS_INCLK_INVERTED (0),
.CONNECTION_TYPE ("PLL_CLKIN"),
.SCHMITT_TRIGGER (0),
.OUT_REG ("BYPASS"),
.OE_REG ("BYPASS"),
.IS_OUTCLK_INVERTED (0),
.DRIVE_STRENGTH (1),
.SLEW_RATE (0)
) \pll_refclk~EFX_GPIO_V2 (
	.ALT ( \pll_refclk~ALT  ),
	.IO ( pll_refclk )
);



endmodule
