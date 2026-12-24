// Efinix verilog description of module helloworld
// Date : Dec 11 2026  10:53
// Copyright (C) 2013-2026 Efinix Inc. All rights reserved.

module helloworld (led, rstn, reverse, clk);
    output [5 : 0] led;
    input rstn;
    input reverse;
    input clk;


    \helloworld~core  \helloworld~core~inst  (.led({\led[5]~EFX_OBUF~I , \led[4]~EFX_OBUF~I , \led[3]~EFX_OBUF~I , \led[2]~EFX_OBUF~I , \led[1]~EFX_OBUF~I , \led[0]~EFX_OBUF~I }), .rstn(\rstn~EFX_IBUF~O ), .reverse(\reverse~EFX_IBUF~O ), .clk(clk));
    EFX_OBUF \led[5]~EFX_OBUF  (.I(\led[5]~EFX_OBUF~I ), .O(led[5])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[4]~EFX_OBUF  (.I(\led[4]~EFX_OBUF~I ), .O(led[4])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[3]~EFX_OBUF  (.I(\led[3]~EFX_OBUF~I ), .O(led[3])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[2]~EFX_OBUF  (.I(\led[2]~EFX_OBUF~I ), .O(led[2])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[1]~EFX_OBUF  (.I(\led[1]~EFX_OBUF~I ), .O(led[1])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_OBUF \led[0]~EFX_OBUF  (.I(\led[0]~EFX_OBUF~I ), .O(led[0])) /* EFX_ATTRIBUTE_CELL_NAME=EFX_OBUF */ ;
    EFX_IBUF \rstn~EFX_IBUF  (.O(\rstn~EFX_IBUF~O ), .I(rstn)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_IBUF, PULL_OPTION="NONE" */ ;
    defparam \rstn~EFX_IBUF .PULL_OPTION = "NONE";
    EFX_IBUF \reverse~EFX_IBUF  (.O(\reverse~EFX_IBUF~O ), .I(reverse)) /* EFX_ATTRIBUTE_CELL_NAME=EFX_IBUF, PULL_OPTION="NONE" */ ;
    defparam \reverse~EFX_IBUF .PULL_OPTION = "NONE";
endmodule// helloworld