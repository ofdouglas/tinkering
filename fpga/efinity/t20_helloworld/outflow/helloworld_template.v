
// Efinity Top-level template
// Version: 2026.2.305
// Date: 2026-12-11 10:53

// Copyright (C) 2013 - 2026 Efinix Inc. All rights reserved.

// This file may be used as a starting point for Efinity synthesis top-level target.
// The port list here matches what is expected by Efinity constraint files generated
// by the Efinity Interface Designer.

// To use this:
//     #1)  Save this file with a different name to a different directory, where source files are kept.
//              Example: you may wish to save as helloworld.v
//     #2)  Add the newly saved file into Efinity project as design file
//     #3)  Edit the top level entity in Efinity project to:  helloworld
//     #4)  Insert design content.


module helloworld
(
  (* syn_peri_port = 0 *) input rstn,
  (* syn_peri_port = 0 *) input reverse,
  (* syn_peri_port = 0 *) input pll_refclk,
  (* syn_peri_port = 0 *) input clk,
  (* syn_peri_port = 0 *) output [5:0] led
);


endmodule

