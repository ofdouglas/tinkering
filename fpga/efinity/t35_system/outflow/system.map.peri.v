// Efinix verilog description of module system
// Date : Dec 11 2026  14:14
// Copyright (C) 2013-2026 Efinix Inc. All rights reserved.

module system (clk_in, led, uart_tx_out, uart_rx_in, debug_uart_tx, debug_uart_rx, spi_clk, spi_miso, spi_mosi, spi_cs_n);
    input clk_in;
    output [7 : 0] led;
    output uart_tx_out;
    input uart_rx_in;
    output debug_uart_tx;
    input debug_uart_rx;
    output spi_clk;
    input spi_miso;
    output spi_mosi;
    output spi_cs_n;


    \system~core  \system~core~inst  (.clk_in(\clk_in~EFX_IBUF~O ), .led({\led[7]~EFX_OBUF~I , \led[6]~EFX_OBUF~I , \led[5]~EFX_OBUF~I , \led[4]~EFX_OBUF~I , \led[3]~EFX_OBUF~I , \led[2]~EFX_OBUF~I , \led[1]~EFX_OBUF~I , \led[0]~EFX_OBUF~I }), .uart_tx_out(\uart_tx_out~EFX_OBUF~I ), .uart_rx_in(\uart_rx_in~EFX_IBUF~O ), .debug_uart_tx(\debug_uart_tx~EFX_OBUF~I ), .debug_uart_rx(\debug_uart_rx~EFX_IBUF~O ), .spi_clk(\spi_clk~EFX_OBUF~I ), .spi_miso(\spi_miso~EFX_IBUF~O ), .spi_mosi(\spi_mosi~EFX_OBUF~I ), .spi_cs_n(\spi_cs_n~EFX_OBUF~I ));
    EFX_IBUF \clk_in~EFX_IBUF  (.O(\clk_in~EFX_IBUF~O ), .I(clk_in)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_IBUF, PULL_OPTION="NONE" */ ;
    defparam \clk_in~EFX_IBUF .PULL_OPTION = "NONE";
    EFX_OBUF \led[7]~EFX_OBUF  (.I(\led[7]~EFX_OBUF~I ), .O(led[7])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[6]~EFX_OBUF  (.I(\led[6]~EFX_OBUF~I ), .O(led[6])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[5]~EFX_OBUF  (.I(\led[5]~EFX_OBUF~I ), .O(led[5])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[4]~EFX_OBUF  (.I(\led[4]~EFX_OBUF~I ), .O(led[4])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[3]~EFX_OBUF  (.I(\led[3]~EFX_OBUF~I ), .O(led[3])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[2]~EFX_OBUF  (.I(\led[2]~EFX_OBUF~I ), .O(led[2])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[1]~EFX_OBUF  (.I(\led[1]~EFX_OBUF~I ), .O(led[1])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[0]~EFX_OBUF  (.I(\led[0]~EFX_OBUF~I ), .O(led[0])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \uart_tx_out~EFX_OBUF  (.I(\uart_tx_out~EFX_OBUF~I ), .O(uart_tx_out)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_IBUF \uart_rx_in~EFX_IBUF  (.O(\uart_rx_in~EFX_IBUF~O ), .I(uart_rx_in)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_IBUF, PULL_OPTION="NONE" */ ;
    defparam \uart_rx_in~EFX_IBUF .PULL_OPTION = "NONE";
    EFX_OBUF \debug_uart_tx~EFX_OBUF  (.I(\debug_uart_tx~EFX_OBUF~I ), .O(debug_uart_tx)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_IBUF \debug_uart_rx~EFX_IBUF  (.O(\debug_uart_rx~EFX_IBUF~O ), .I(debug_uart_rx)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_IBUF, PULL_OPTION="NONE" */ ;
    defparam \debug_uart_rx~EFX_IBUF .PULL_OPTION = "NONE";
    EFX_OBUF \spi_clk~EFX_OBUF  (.I(\spi_clk~EFX_OBUF~I ), .O(spi_clk)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_IBUF \spi_miso~EFX_IBUF  (.O(\spi_miso~EFX_IBUF~O ), .I(spi_miso)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_IBUF, PULL_OPTION="NONE" */ ;
    defparam \spi_miso~EFX_IBUF .PULL_OPTION = "NONE";
    EFX_OBUF \spi_mosi~EFX_OBUF  (.I(\spi_mosi~EFX_OBUF~I ), .O(spi_mosi)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \spi_cs_n~EFX_OBUF  (.I(\spi_cs_n~EFX_OBUF~I ), .O(spi_cs_n)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
endmodule// system