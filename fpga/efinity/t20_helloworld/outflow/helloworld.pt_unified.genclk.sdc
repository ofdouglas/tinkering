

# PLL_BR0
create_generated_clock -divide_by 1 -multiply_by 2 -source [get_ports {pll_refclk}] -name clk [get_pins {pll_inst1~PLL|CLKOUT0}]

