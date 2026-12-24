/////////////////////////////////////////////////////////////////////////////
//
// Copyright (C) 2013-2025 Efinix Inc. All rights reserved.
//
// helloworld.v
//
// *******************************
// Revisions:
// 0.0 Initial rev
// 1.0 Updated to use the Trion T8 board
// 2.0 Updated to work with the Ti60
// *******************************
/////////////////////////////////////////////////////////////////////////////

// Comment this out to run in HW, otherwise the delay is too short and the LED will be constantly on.
// `define SIM_ONLY

module helloworld #(
`ifdef SIM_ONLY
    parameter DELAY_SIZE = 4,
`else 
    parameter DELAY_SIZE = 25,
`endif
    parameter DWIDTH = 6
)(
    output [DWIDTH-1:0] led,
    (* syn_peri_port = 0 *) input   clk,
    input   rstn,
    input   reverse
);

    // DWIDTH is the width of the LED outputs.
	 // NUM_PATTERNS is 2xWIDTH.
	 // AWIDTH is log2(NUM_PATTERNS).
	 // MAX_COUNT is the value where the pattern counter should reset
    localparam AWIDTH = 4;
    localparam NUM_PATTERNS = 2 * DWIDTH;
    localparam MAX_COUNT = NUM_PATTERNS * (2 ** DELAY_SIZE);
    localparam COUNTER_SIZE = AWIDTH + DELAY_SIZE;

    wire [AWIDTH-1:0] raddr;
    reg [DWIDTH-1:0]  rdata;

    // This ROM is small, but we still want to use a BRAM, so set this attribute
    (* syn_ramstyle = "block_ram" *) reg [DWIDTH-1:0]  mem [NUM_PATTERNS-1:0];
    reg [COUNTER_SIZE-1:0] counter = 0;

    initial begin
        mem[0] <= 6'b000001;
        mem[1] <= 6'b000010;
        mem[2] <= 6'b000100;
        mem[3] <= 6'b001000;
        mem[4] <= 6'b010000;
        mem[5] <= 6'b100000;
        mem[6] <= 6'b000001;
        mem[7] <= 6'b000010;
        mem[8] <= 6'b000100;
        mem[9] <= 6'b001000;
        mem[10] <= 6'b010000;
        mem[11] <= 6'b100000;
    end 

    // LED ROM
    always @(posedge clk) begin
	    rdata <= mem[raddr];
    end

    // Use the high-order counter bits as the ROM address
    assign raddr = counter[COUNTER_SIZE-1:DELAY_SIZE];

    // Delay counter
    always @(posedge clk) begin
	    if(~rstn)
		    counter <= 0;
        else if(reverse)
            if (counter == 0) counter <= MAX_COUNT-1;
            else counter <= counter - 1'd1;
        else
            if (counter == MAX_COUNT-1) counter <= 0;
            else counter <= counter + 1'd1;
    end

    // Assign LED values, invert since low enables LED
    assign led = ~rdata;

endmodule

//////////////////////////////////////////////////////////////////////////////
// Copyright (C) 2013-2025 Efinix Inc. All rights reserved.
//
// This   document  contains  proprietary information  which   is
// protected by  copyright. All rights  are reserved.  This notice
// refers to original work by Efinix, Inc. which may be derivitive
// of other work distributed under license of the authors.  In the
// case of derivative work, nothing in this notice overrides the
// original author's license agreement.  Where applicable, the 
// original license agreement is included in it's original 
// unmodified form immediately below this header.
//
// WARRANTY DISCLAIMER.  
//     THE  DESIGN, CODE, OR INFORMATION ARE PROVIDED “AS IS” AND 
//     EFINIX MAKES NO WARRANTIES, EXPRESS OR IMPLIED WITH 
//     RESPECT THERETO, AND EXPRESSLY DISCLAIMS ANY IMPLIED WARRANTIES, 
//     INCLUDING, WITHOUT LIMITATION, THE IMPLIED WARRANTIES OF 
//     MERCHANTABILITY, NON-INFRINGEMENT AND FITNESS FOR A PARTICULAR 
//     PURPOSE.  SOME STATES DO NOT ALLOW EXCLUSIONS OF AN IMPLIED 
//     WARRANTY, SO THIS DISCLAIMER MAY NOT APPLY TO LICENSEE.
//
// LIMITATION OF LIABILITY.  
//     NOTWITHSTANDING ANYTHING TO THE CONTRARY, EXCEPT FOR BODILY 
//     INJURY, EFINIX SHALL NOT BE LIABLE WITH RESPECT TO ANY SUBJECT 
//     MATTER OF THIS AGREEMENT UNDER TORT, CONTRACT, STRICT LIABILITY 
//     OR ANY OTHER LEGAL OR EQUITABLE THEORY (I) FOR ANY INDIRECT, 
//     SPECIAL, INCIDENTAL, EXEMPLARY OR CONSEQUENTIAL DAMAGES OF ANY 
//     CHARACTER INCLUDING, WITHOUT LIMITATION, DAMAGES FOR LOSS OF 
//     GOODWILL, DATA OR PROFIT, WORK STOPPAGE, OR COMPUTER FAILURE OR 
//     MALFUNCTION, OR IN ANY EVENT (II) FOR ANY AMOUNT IN EXCESS, IN 
//     THE AGGREGATE, OF THE FEE PAID BY LICENSEE TO EFINIX HEREUNDER 
//     (OR, IF THE FEE HAS BEEN WAIVED, $100), EVEN IF EFINIX SHALL HAVE 
//     BEEN INFORMED OF THE POSSIBILITY OF SUCH DAMAGES.  SOME STATES DO 
//     NOT ALLOW THE EXCLUSION OR LIMITATION OF INCIDENTAL OR 
//     CONSEQUENTIAL DAMAGES, SO THIS LIMITATION AND EXCLUSION MAY NOT 
//     APPLY TO LICENSEE.
//
/////////////////////////////////////////////////////////////////////////////


    
