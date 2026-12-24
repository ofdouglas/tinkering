
// Efinity Top-level template
// Version: 2026.2.305
// Date: 2026-12-11 14:14

// Copyright (C) 2013 - 2026 Efinix Inc. All rights reserved.

// This file may be used as a starting point for Efinity synthesis top-level target.
// The port list here matches what is expected by Efinity constraint files generated
// by the Efinity Interface Designer.

// To use this:
//     #1)  Save this file with a different name to a different directory, where source files are kept.
//              Example: you may wish to save as system.v
//     #2)  Add the newly saved file into Efinity project as design file
//     #3)  Edit the top level entity in Efinity project to:  system
//     #4)  Insert design content.


module system
(
  (* syn_peri_port = 0 *) input uart_rx_in,
  (* syn_peri_port = 0 *) input debug_uart_rx,
  (* syn_peri_port = 0 *) input spi_miso,
  (* syn_peri_port = 0 *) input clk_in,
  (* syn_peri_port = 0 *) output uart_tx_out,
  (* syn_peri_port = 0 *) output debug_uart_tx,
  (* syn_peri_port = 0 *) output spi_clk,
  (* syn_peri_port = 0 *) output spi_mosi,
  (* syn_peri_port = 0 *) output spi_cs_n,
  (* syn_peri_port = 0 *) output [7:0] led
);


endmodule

