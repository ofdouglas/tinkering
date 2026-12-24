# Dummy 25 MHz constraint on the board clock (GPIO clk_in).
create_clock -period 40.000 -name clk_in [get_ports {clk_in}]
