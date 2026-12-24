module \system~chip  (
	output [7:0] led,
	input clk_in,
	input debug_uart_rx,
	output debug_uart_tx,
	output spi_clk,
	output spi_cs_n,
	input spi_miso,
	output spi_mosi,
	input uart_rx_in,
	output uart_tx_out
);




system \system~inst (
	.clk_in ( clk_in ),
	.debug_uart_rx ( debug_uart_rx ),
	.debug_uart_tx ( debug_uart_tx ),
	.led ( led ),
	.spi_clk ( spi_clk ),
	.spi_cs_n ( spi_cs_n ),
	.spi_miso ( spi_miso ),
	.spi_mosi ( spi_mosi ),
	.uart_rx_in ( uart_rx_in ),
	.uart_tx_out ( uart_tx_out )
);



endmodule
