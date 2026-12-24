
//
// Verific Verilog Description of module \helloworld~core 
//

module \helloworld~core  (led, clk, rstn, reverse) /* verific EFX_ATTRIBUTE_NETLIST__EFINITY_VERSION=2026.2.305 */ ;
    output [5:0]led /* verific EFX_ATTRIBUTE_PORT__IS_PRIMARY_OUTPUT=TRUE */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(26)
    input clk /* verific EFX_ATTRIBUTE_PORT__IS_PRIMARY_INPUT=TRUE, syn_peri_port=0, EFX_ATTRIBUTE_PORT__TOP_PORT_COPIED_TO_PERI_NL=1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(27)
    input rstn /* verific EFX_ATTRIBUTE_PORT__IS_PRIMARY_INPUT=TRUE, EFX_ATTRIBUTE_PORT__TOP_PORT_COPIED_TO_PERI_NL=1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(28)
    input reverse /* verific EFX_ATTRIBUTE_PORT__IS_PRIMARY_INPUT=TRUE, EFX_ATTRIBUTE_PORT__TOP_PORT_COPIED_TO_PERI_NL=1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(29)
    
    wire [28:0]n27;
    wire [28:0]n89_2;
    wire [28:0]n89_3;
    wire [28:0]n149_2;
    wire [28:0]n149_3;
    wire [28:0]n149_4;
    wire [28:0]n149_5;
    wire [28:0]n149_6;
    wire [28:0]n149_7;
    wire [28:0]n149_8;
    wire [28:0]n149_9;
    wire [28:0]n149_28;
    wire [28:0]n149_29;
    wire [28:0]counter;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(46)
    
    wire \sub_10/add_2/n2 , \sub_10/add_2/n10 , \sub_10/add_2/n8 , \sub_10/add_2/n6 , 
        \add_21/n4 , \add_21/n2 , \sub_10/add_2/n4 , \rdata[0] , \rdata[1] , 
        \rdata[2] , \rdata[3] , \rdata[4] , \rdata[5] , \sub_10/add_2/n56 , 
        \sub_10/add_2/n54 , \sub_10/add_2/n52 , \sub_10/add_2/n50 , \sub_10/add_2/n48 , 
        \sub_10/add_2/n46 , \sub_10/add_2/n44 , \sub_10/add_2/n42 , \sub_10/add_2/n40 , 
        \sub_10/add_2/n38 , \sub_10/add_2/n36 , \sub_10/add_2/n34 , \sub_10/add_2/n32 , 
        \sub_10/add_2/n30 , \sub_10/add_2/n28 , \sub_10/add_2/n26 , \sub_10/add_2/n24 , 
        \sub_10/add_2/n22 , \sub_10/add_2/n20 , \sub_10/add_2/n18 , \sub_10/add_2/n16 , 
        \sub_10/add_2/n14 , \sub_10/add_2/n12 ;
    wire [28:0]n89;
    
    wire \add_21/n54 , \add_21/n52 , \add_21/n50 , \add_21/n48 , \add_21/n46 , 
        \add_21/n44 , \add_21/n42 , \add_21/n40 , \add_21/n38 , \add_21/n36 , 
        \add_21/n34 , \add_21/n32 , \add_21/n30 , \add_21/n28 , \add_21/n26 , 
        \add_21/n24 , \add_21/n22 , \add_21/n20 , \add_21/n18 , \add_21/n16 , 
        \add_21/n14 , \add_21/n12 , \add_21/n10 , \add_21/n8 , \add_21/n6 , 
        \clk~O , n211;
    wire [28:0]n149_10;
    wire [28:0]n149_11;
    wire [28:0]n149_12;
    wire [28:0]n149_13;
    wire [28:0]n149_14;
    wire [28:0]n149_15;
    wire [28:0]n149_16;
    wire [28:0]n149_17;
    wire [28:0]n149_18;
    wire [28:0]n149_19;
    wire [28:0]n149_20;
    wire [28:0]n149_21;
    wire [28:0]n149_22;
    wire [28:0]n149_23;
    wire [28:0]n149_24;
    wire [28:0]n149_25;
    wire [28:0]n149_26;
    wire [28:0]n149_27;
    
    wire n189, n190, n191, n192, n193, n194, n195, n196, n197, 
        n198, n199, n200, n201, n202, n203, n204, n205, n206, 
        n207, n208, n209, n210;
    
    EFX_LUT4 LUT__423 (.I0(n27[4]), .I1(n89[4]), .I2(reverse), .O(n149_3[4])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__423.LUTMASK = 16'hacac;
    EFX_FF \counter[5]~FF  (.D(n149_2[5]), .CE(1'b1), .CLK(\clk~O ), .SR(rstn), 
           .Q(counter[5])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[5]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[5]~FF .CE_POLARITY = 1'b1;
    defparam \counter[5]~FF .SR_POLARITY = 1'b0;
    defparam \counter[5]~FF .D_POLARITY = 1'b1;
    defparam \counter[5]~FF .SR_SYNC = 1'b1;
    defparam \counter[5]~FF .SR_VALUE = 1'b0;
    defparam \counter[5]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[4]~FF  (.D(n149_3[4]), .CE(1'b1), .CLK(\clk~O ), .SR(rstn), 
           .Q(counter[4])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[4]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[4]~FF .CE_POLARITY = 1'b1;
    defparam \counter[4]~FF .SR_POLARITY = 1'b0;
    defparam \counter[4]~FF .D_POLARITY = 1'b1;
    defparam \counter[4]~FF .SR_SYNC = 1'b1;
    defparam \counter[4]~FF .SR_VALUE = 1'b0;
    defparam \counter[4]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[3]~FF  (.D(n149_4[3]), .CE(1'b1), .CLK(\clk~O ), .SR(rstn), 
           .Q(counter[3])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[3]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[3]~FF .CE_POLARITY = 1'b1;
    defparam \counter[3]~FF .SR_POLARITY = 1'b0;
    defparam \counter[3]~FF .D_POLARITY = 1'b1;
    defparam \counter[3]~FF .SR_SYNC = 1'b1;
    defparam \counter[3]~FF .SR_VALUE = 1'b0;
    defparam \counter[3]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[0]~FF  (.D(counter[0]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[0])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b0, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[0]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[0]~FF .CE_POLARITY = 1'b1;
    defparam \counter[0]~FF .SR_POLARITY = 1'b0;
    defparam \counter[0]~FF .D_POLARITY = 1'b0;
    defparam \counter[0]~FF .SR_SYNC = 1'b1;
    defparam \counter[0]~FF .SR_VALUE = 1'b0;
    defparam \counter[0]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[2]~FF  (.D(n149_5[2]), .CE(1'b1), .CLK(\clk~O ), .SR(rstn), 
           .Q(counter[2])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[2]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[2]~FF .CE_POLARITY = 1'b1;
    defparam \counter[2]~FF .SR_POLARITY = 1'b0;
    defparam \counter[2]~FF .D_POLARITY = 1'b1;
    defparam \counter[2]~FF .SR_SYNC = 1'b1;
    defparam \counter[2]~FF .SR_VALUE = 1'b0;
    defparam \counter[2]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[1]~FF  (.D(n149_6[1]), .CE(1'b1), .CLK(\clk~O ), .SR(rstn), 
           .Q(counter[1])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[1]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[1]~FF .CE_POLARITY = 1'b1;
    defparam \counter[1]~FF .SR_POLARITY = 1'b0;
    defparam \counter[1]~FF .D_POLARITY = 1'b1;
    defparam \counter[1]~FF .SR_SYNC = 1'b1;
    defparam \counter[1]~FF .SR_VALUE = 1'b0;
    defparam \counter[1]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[6]~FF  (.D(n149_7[6]), .CE(1'b1), .CLK(\clk~O ), .SR(rstn), 
           .Q(counter[6])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[6]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[6]~FF .CE_POLARITY = 1'b1;
    defparam \counter[6]~FF .SR_POLARITY = 1'b0;
    defparam \counter[6]~FF .D_POLARITY = 1'b1;
    defparam \counter[6]~FF .SR_SYNC = 1'b1;
    defparam \counter[6]~FF .SR_VALUE = 1'b0;
    defparam \counter[6]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[7]~FF  (.D(n149_8[7]), .CE(1'b1), .CLK(\clk~O ), .SR(rstn), 
           .Q(counter[7])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[7]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[7]~FF .CE_POLARITY = 1'b1;
    defparam \counter[7]~FF .SR_POLARITY = 1'b0;
    defparam \counter[7]~FF .D_POLARITY = 1'b1;
    defparam \counter[7]~FF .SR_SYNC = 1'b1;
    defparam \counter[7]~FF .SR_VALUE = 1'b0;
    defparam \counter[7]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[8]~FF  (.D(n149_9[8]), .CE(1'b1), .CLK(\clk~O ), .SR(rstn), 
           .Q(counter[8])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[8]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[8]~FF .CE_POLARITY = 1'b1;
    defparam \counter[8]~FF .SR_POLARITY = 1'b0;
    defparam \counter[8]~FF .D_POLARITY = 1'b1;
    defparam \counter[8]~FF .SR_SYNC = 1'b1;
    defparam \counter[8]~FF .SR_VALUE = 1'b0;
    defparam \counter[8]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[9]~FF  (.D(n149_10[9]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[9])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[9]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[9]~FF .CE_POLARITY = 1'b1;
    defparam \counter[9]~FF .SR_POLARITY = 1'b0;
    defparam \counter[9]~FF .D_POLARITY = 1'b1;
    defparam \counter[9]~FF .SR_SYNC = 1'b1;
    defparam \counter[9]~FF .SR_VALUE = 1'b0;
    defparam \counter[9]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[10]~FF  (.D(n149_11[10]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[10])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[10]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[10]~FF .CE_POLARITY = 1'b1;
    defparam \counter[10]~FF .SR_POLARITY = 1'b0;
    defparam \counter[10]~FF .D_POLARITY = 1'b1;
    defparam \counter[10]~FF .SR_SYNC = 1'b1;
    defparam \counter[10]~FF .SR_VALUE = 1'b0;
    defparam \counter[10]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[11]~FF  (.D(n149_12[11]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[11])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[11]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[11]~FF .CE_POLARITY = 1'b1;
    defparam \counter[11]~FF .SR_POLARITY = 1'b0;
    defparam \counter[11]~FF .D_POLARITY = 1'b1;
    defparam \counter[11]~FF .SR_SYNC = 1'b1;
    defparam \counter[11]~FF .SR_VALUE = 1'b0;
    defparam \counter[11]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[12]~FF  (.D(n149_13[12]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[12])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[12]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[12]~FF .CE_POLARITY = 1'b1;
    defparam \counter[12]~FF .SR_POLARITY = 1'b0;
    defparam \counter[12]~FF .D_POLARITY = 1'b1;
    defparam \counter[12]~FF .SR_SYNC = 1'b1;
    defparam \counter[12]~FF .SR_VALUE = 1'b0;
    defparam \counter[12]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[13]~FF  (.D(n149_14[13]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[13])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[13]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[13]~FF .CE_POLARITY = 1'b1;
    defparam \counter[13]~FF .SR_POLARITY = 1'b0;
    defparam \counter[13]~FF .D_POLARITY = 1'b1;
    defparam \counter[13]~FF .SR_SYNC = 1'b1;
    defparam \counter[13]~FF .SR_VALUE = 1'b0;
    defparam \counter[13]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[14]~FF  (.D(n149_15[14]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[14])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[14]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[14]~FF .CE_POLARITY = 1'b1;
    defparam \counter[14]~FF .SR_POLARITY = 1'b0;
    defparam \counter[14]~FF .D_POLARITY = 1'b1;
    defparam \counter[14]~FF .SR_SYNC = 1'b1;
    defparam \counter[14]~FF .SR_VALUE = 1'b0;
    defparam \counter[14]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[15]~FF  (.D(n149_16[15]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[15])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[15]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[15]~FF .CE_POLARITY = 1'b1;
    defparam \counter[15]~FF .SR_POLARITY = 1'b0;
    defparam \counter[15]~FF .D_POLARITY = 1'b1;
    defparam \counter[15]~FF .SR_SYNC = 1'b1;
    defparam \counter[15]~FF .SR_VALUE = 1'b0;
    defparam \counter[15]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[16]~FF  (.D(n149_17[16]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[16])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[16]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[16]~FF .CE_POLARITY = 1'b1;
    defparam \counter[16]~FF .SR_POLARITY = 1'b0;
    defparam \counter[16]~FF .D_POLARITY = 1'b1;
    defparam \counter[16]~FF .SR_SYNC = 1'b1;
    defparam \counter[16]~FF .SR_VALUE = 1'b0;
    defparam \counter[16]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[17]~FF  (.D(n149_18[17]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[17])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[17]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[17]~FF .CE_POLARITY = 1'b1;
    defparam \counter[17]~FF .SR_POLARITY = 1'b0;
    defparam \counter[17]~FF .D_POLARITY = 1'b1;
    defparam \counter[17]~FF .SR_SYNC = 1'b1;
    defparam \counter[17]~FF .SR_VALUE = 1'b0;
    defparam \counter[17]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[18]~FF  (.D(n149_19[18]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[18])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[18]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[18]~FF .CE_POLARITY = 1'b1;
    defparam \counter[18]~FF .SR_POLARITY = 1'b0;
    defparam \counter[18]~FF .D_POLARITY = 1'b1;
    defparam \counter[18]~FF .SR_SYNC = 1'b1;
    defparam \counter[18]~FF .SR_VALUE = 1'b0;
    defparam \counter[18]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[19]~FF  (.D(n149_20[19]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[19])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[19]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[19]~FF .CE_POLARITY = 1'b1;
    defparam \counter[19]~FF .SR_POLARITY = 1'b0;
    defparam \counter[19]~FF .D_POLARITY = 1'b1;
    defparam \counter[19]~FF .SR_SYNC = 1'b1;
    defparam \counter[19]~FF .SR_VALUE = 1'b0;
    defparam \counter[19]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[20]~FF  (.D(n149_21[20]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[20])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[20]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[20]~FF .CE_POLARITY = 1'b1;
    defparam \counter[20]~FF .SR_POLARITY = 1'b0;
    defparam \counter[20]~FF .D_POLARITY = 1'b1;
    defparam \counter[20]~FF .SR_SYNC = 1'b1;
    defparam \counter[20]~FF .SR_VALUE = 1'b0;
    defparam \counter[20]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[21]~FF  (.D(n149_22[21]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[21])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[21]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[21]~FF .CE_POLARITY = 1'b1;
    defparam \counter[21]~FF .SR_POLARITY = 1'b0;
    defparam \counter[21]~FF .D_POLARITY = 1'b1;
    defparam \counter[21]~FF .SR_SYNC = 1'b1;
    defparam \counter[21]~FF .SR_VALUE = 1'b0;
    defparam \counter[21]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[22]~FF  (.D(n149_23[22]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[22])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[22]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[22]~FF .CE_POLARITY = 1'b1;
    defparam \counter[22]~FF .SR_POLARITY = 1'b0;
    defparam \counter[22]~FF .D_POLARITY = 1'b1;
    defparam \counter[22]~FF .SR_SYNC = 1'b1;
    defparam \counter[22]~FF .SR_VALUE = 1'b0;
    defparam \counter[22]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[23]~FF  (.D(n149_24[23]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[23])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[23]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[23]~FF .CE_POLARITY = 1'b1;
    defparam \counter[23]~FF .SR_POLARITY = 1'b0;
    defparam \counter[23]~FF .D_POLARITY = 1'b1;
    defparam \counter[23]~FF .SR_SYNC = 1'b1;
    defparam \counter[23]~FF .SR_VALUE = 1'b0;
    defparam \counter[23]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[24]~FF  (.D(n149_25[24]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[24])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[24]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[24]~FF .CE_POLARITY = 1'b1;
    defparam \counter[24]~FF .SR_POLARITY = 1'b0;
    defparam \counter[24]~FF .D_POLARITY = 1'b1;
    defparam \counter[24]~FF .SR_SYNC = 1'b1;
    defparam \counter[24]~FF .SR_VALUE = 1'b0;
    defparam \counter[24]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[25]~FF  (.D(n149_26[25]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[25])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[25]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[25]~FF .CE_POLARITY = 1'b1;
    defparam \counter[25]~FF .SR_POLARITY = 1'b0;
    defparam \counter[25]~FF .D_POLARITY = 1'b1;
    defparam \counter[25]~FF .SR_SYNC = 1'b1;
    defparam \counter[25]~FF .SR_VALUE = 1'b0;
    defparam \counter[25]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[26]~FF  (.D(n149_27[26]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[26])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[26]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[26]~FF .CE_POLARITY = 1'b1;
    defparam \counter[26]~FF .SR_POLARITY = 1'b0;
    defparam \counter[26]~FF .D_POLARITY = 1'b1;
    defparam \counter[26]~FF .SR_SYNC = 1'b1;
    defparam \counter[26]~FF .SR_VALUE = 1'b0;
    defparam \counter[26]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[27]~FF  (.D(n149_28[27]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[27])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[27]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[27]~FF .CE_POLARITY = 1'b1;
    defparam \counter[27]~FF .SR_POLARITY = 1'b0;
    defparam \counter[27]~FF .D_POLARITY = 1'b1;
    defparam \counter[27]~FF .SR_SYNC = 1'b1;
    defparam \counter[27]~FF .SR_VALUE = 1'b0;
    defparam \counter[27]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_FF \counter[28]~FF  (.D(n149_29[28]), .CE(1'b1), .CLK(\clk~O ), 
           .SR(rstn), .Q(counter[28])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_FF, CLK_POLARITY=1'b1, D_POLARITY=1'b1, CE_POLARITY=1'b1, SR_SYNC=1'b1, SR_SYNC_PRIORITY=1'b1, SR_VALUE=1'b0, SR_POLARITY=1'b0 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(81)
    defparam \counter[28]~FF .CLK_POLARITY = 1'b1;
    defparam \counter[28]~FF .CE_POLARITY = 1'b1;
    defparam \counter[28]~FF .SR_POLARITY = 1'b0;
    defparam \counter[28]~FF .D_POLARITY = 1'b1;
    defparam \counter[28]~FF .SR_SYNC = 1'b1;
    defparam \counter[28]~FF .SR_VALUE = 1'b0;
    defparam \counter[28]~FF .SR_SYNC_PRIORITY = 1'b1;
    EFX_ADD \sub_10/add_2/i1  (.I0(counter[0]), .I1(1'b0), .CI(n211), 
            .CO(\sub_10/add_2/n2 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i1 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i1 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i5  (.I0(counter[4]), .I1(1'b1), .CI(\sub_10/add_2/n8 ), 
            .O(n27[4]), .CO(\sub_10/add_2/n10 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i5 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i5 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i4  (.I0(counter[3]), .I1(1'b1), .CI(\sub_10/add_2/n6 ), 
            .O(n27[3]), .CO(\sub_10/add_2/n8 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i4 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i4 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i3  (.I0(counter[2]), .I1(1'b1), .CI(\sub_10/add_2/n4 ), 
            .O(n27[2]), .CO(\sub_10/add_2/n6 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i3 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i3 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i2  (.I0(counter[2]), .I1(1'b0), .CI(\add_21/n2 ), 
            .O(n89_2[2]), .CO(\add_21/n4 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i2 .I0_POLARITY = 1'b1;
    defparam \add_21/i2 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i1  (.I0(counter[1]), .I1(counter[0]), .CI(1'b0), 
            .O(n89_3[1]), .CO(\add_21/n2 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i1 .I0_POLARITY = 1'b1;
    defparam \add_21/i1 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i2  (.I0(counter[1]), .I1(1'b1), .CI(\sub_10/add_2/n2 ), 
            .O(n27[1]), .CO(\sub_10/add_2/n4 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i2 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i2 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i29  (.I0(counter[28]), .I1(1'b1), .CI(\sub_10/add_2/n56 ), 
            .O(n27[28])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i29 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i29 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i28  (.I0(counter[27]), .I1(1'b1), .CI(\sub_10/add_2/n54 ), 
            .O(n27[27]), .CO(\sub_10/add_2/n56 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i28 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i28 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i27  (.I0(counter[26]), .I1(1'b1), .CI(\sub_10/add_2/n52 ), 
            .O(n27[26]), .CO(\sub_10/add_2/n54 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i27 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i27 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i26  (.I0(counter[25]), .I1(1'b1), .CI(\sub_10/add_2/n50 ), 
            .O(n27[25]), .CO(\sub_10/add_2/n52 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i26 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i26 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i25  (.I0(counter[24]), .I1(1'b1), .CI(\sub_10/add_2/n48 ), 
            .O(n27[24]), .CO(\sub_10/add_2/n50 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i25 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i25 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i24  (.I0(counter[23]), .I1(1'b1), .CI(\sub_10/add_2/n46 ), 
            .O(n27[23]), .CO(\sub_10/add_2/n48 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i24 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i24 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i23  (.I0(counter[22]), .I1(1'b1), .CI(\sub_10/add_2/n44 ), 
            .O(n27[22]), .CO(\sub_10/add_2/n46 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i23 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i23 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i22  (.I0(counter[21]), .I1(1'b1), .CI(\sub_10/add_2/n42 ), 
            .O(n27[21]), .CO(\sub_10/add_2/n44 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i22 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i22 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i21  (.I0(counter[20]), .I1(1'b1), .CI(\sub_10/add_2/n40 ), 
            .O(n27[20]), .CO(\sub_10/add_2/n42 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i21 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i21 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i20  (.I0(counter[19]), .I1(1'b1), .CI(\sub_10/add_2/n38 ), 
            .O(n27[19]), .CO(\sub_10/add_2/n40 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i20 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i20 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i19  (.I0(counter[18]), .I1(1'b1), .CI(\sub_10/add_2/n36 ), 
            .O(n27[18]), .CO(\sub_10/add_2/n38 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i19 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i19 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i18  (.I0(counter[17]), .I1(1'b1), .CI(\sub_10/add_2/n34 ), 
            .O(n27[17]), .CO(\sub_10/add_2/n36 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i18 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i18 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i17  (.I0(counter[16]), .I1(1'b1), .CI(\sub_10/add_2/n32 ), 
            .O(n27[16]), .CO(\sub_10/add_2/n34 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i17 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i17 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i16  (.I0(counter[15]), .I1(1'b1), .CI(\sub_10/add_2/n30 ), 
            .O(n27[15]), .CO(\sub_10/add_2/n32 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i16 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i16 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i15  (.I0(counter[14]), .I1(1'b1), .CI(\sub_10/add_2/n28 ), 
            .O(n27[14]), .CO(\sub_10/add_2/n30 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i15 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i15 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i14  (.I0(counter[13]), .I1(1'b1), .CI(\sub_10/add_2/n26 ), 
            .O(n27[13]), .CO(\sub_10/add_2/n28 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i14 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i14 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i13  (.I0(counter[12]), .I1(1'b1), .CI(\sub_10/add_2/n24 ), 
            .O(n27[12]), .CO(\sub_10/add_2/n26 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i13 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i13 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i12  (.I0(counter[11]), .I1(1'b1), .CI(\sub_10/add_2/n22 ), 
            .O(n27[11]), .CO(\sub_10/add_2/n24 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i12 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i12 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i11  (.I0(counter[10]), .I1(1'b1), .CI(\sub_10/add_2/n20 ), 
            .O(n27[10]), .CO(\sub_10/add_2/n22 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i11 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i11 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i10  (.I0(counter[9]), .I1(1'b1), .CI(\sub_10/add_2/n18 ), 
            .O(n27[9]), .CO(\sub_10/add_2/n20 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i10 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i10 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i9  (.I0(counter[8]), .I1(1'b1), .CI(\sub_10/add_2/n16 ), 
            .O(n27[8]), .CO(\sub_10/add_2/n18 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i9 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i9 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i8  (.I0(counter[7]), .I1(1'b1), .CI(\sub_10/add_2/n14 ), 
            .O(n27[7]), .CO(\sub_10/add_2/n16 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i8 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i8 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i7  (.I0(counter[6]), .I1(1'b1), .CI(\sub_10/add_2/n12 ), 
            .O(n27[6]), .CO(\sub_10/add_2/n14 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i7 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i7 .I1_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i6  (.I0(counter[5]), .I1(1'b1), .CI(\sub_10/add_2/n10 ), 
            .O(n27[5]), .CO(\sub_10/add_2/n12 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i6 .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i6 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i28  (.I0(counter[28]), .I1(1'b0), .CI(\add_21/n54 ), 
            .O(n89[28])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i28 .I0_POLARITY = 1'b1;
    defparam \add_21/i28 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i27  (.I0(counter[27]), .I1(1'b0), .CI(\add_21/n52 ), 
            .O(n89[27]), .CO(\add_21/n54 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i27 .I0_POLARITY = 1'b1;
    defparam \add_21/i27 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i26  (.I0(counter[26]), .I1(1'b0), .CI(\add_21/n50 ), 
            .O(n89[26]), .CO(\add_21/n52 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i26 .I0_POLARITY = 1'b1;
    defparam \add_21/i26 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i25  (.I0(counter[25]), .I1(1'b0), .CI(\add_21/n48 ), 
            .O(n89[25]), .CO(\add_21/n50 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i25 .I0_POLARITY = 1'b1;
    defparam \add_21/i25 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i24  (.I0(counter[24]), .I1(1'b0), .CI(\add_21/n46 ), 
            .O(n89[24]), .CO(\add_21/n48 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i24 .I0_POLARITY = 1'b1;
    defparam \add_21/i24 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i23  (.I0(counter[23]), .I1(1'b0), .CI(\add_21/n44 ), 
            .O(n89[23]), .CO(\add_21/n46 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i23 .I0_POLARITY = 1'b1;
    defparam \add_21/i23 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i22  (.I0(counter[22]), .I1(1'b0), .CI(\add_21/n42 ), 
            .O(n89[22]), .CO(\add_21/n44 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i22 .I0_POLARITY = 1'b1;
    defparam \add_21/i22 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i21  (.I0(counter[21]), .I1(1'b0), .CI(\add_21/n40 ), 
            .O(n89[21]), .CO(\add_21/n42 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i21 .I0_POLARITY = 1'b1;
    defparam \add_21/i21 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i20  (.I0(counter[20]), .I1(1'b0), .CI(\add_21/n38 ), 
            .O(n89[20]), .CO(\add_21/n40 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i20 .I0_POLARITY = 1'b1;
    defparam \add_21/i20 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i19  (.I0(counter[19]), .I1(1'b0), .CI(\add_21/n36 ), 
            .O(n89[19]), .CO(\add_21/n38 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i19 .I0_POLARITY = 1'b1;
    defparam \add_21/i19 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i18  (.I0(counter[18]), .I1(1'b0), .CI(\add_21/n34 ), 
            .O(n89[18]), .CO(\add_21/n36 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i18 .I0_POLARITY = 1'b1;
    defparam \add_21/i18 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i17  (.I0(counter[17]), .I1(1'b0), .CI(\add_21/n32 ), 
            .O(n89[17]), .CO(\add_21/n34 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i17 .I0_POLARITY = 1'b1;
    defparam \add_21/i17 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i16  (.I0(counter[16]), .I1(1'b0), .CI(\add_21/n30 ), 
            .O(n89[16]), .CO(\add_21/n32 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i16 .I0_POLARITY = 1'b1;
    defparam \add_21/i16 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i15  (.I0(counter[15]), .I1(1'b0), .CI(\add_21/n28 ), 
            .O(n89[15]), .CO(\add_21/n30 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i15 .I0_POLARITY = 1'b1;
    defparam \add_21/i15 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i14  (.I0(counter[14]), .I1(1'b0), .CI(\add_21/n26 ), 
            .O(n89[14]), .CO(\add_21/n28 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i14 .I0_POLARITY = 1'b1;
    defparam \add_21/i14 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i13  (.I0(counter[13]), .I1(1'b0), .CI(\add_21/n24 ), 
            .O(n89[13]), .CO(\add_21/n26 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i13 .I0_POLARITY = 1'b1;
    defparam \add_21/i13 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i12  (.I0(counter[12]), .I1(1'b0), .CI(\add_21/n22 ), 
            .O(n89[12]), .CO(\add_21/n24 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i12 .I0_POLARITY = 1'b1;
    defparam \add_21/i12 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i11  (.I0(counter[11]), .I1(1'b0), .CI(\add_21/n20 ), 
            .O(n89[11]), .CO(\add_21/n22 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i11 .I0_POLARITY = 1'b1;
    defparam \add_21/i11 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i10  (.I0(counter[10]), .I1(1'b0), .CI(\add_21/n18 ), 
            .O(n89[10]), .CO(\add_21/n20 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i10 .I0_POLARITY = 1'b1;
    defparam \add_21/i10 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i9  (.I0(counter[9]), .I1(1'b0), .CI(\add_21/n16 ), 
            .O(n89[9]), .CO(\add_21/n18 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i9 .I0_POLARITY = 1'b1;
    defparam \add_21/i9 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i8  (.I0(counter[8]), .I1(1'b0), .CI(\add_21/n14 ), 
            .O(n89[8]), .CO(\add_21/n16 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i8 .I0_POLARITY = 1'b1;
    defparam \add_21/i8 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i7  (.I0(counter[7]), .I1(1'b0), .CI(\add_21/n12 ), 
            .O(n89[7]), .CO(\add_21/n14 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i7 .I0_POLARITY = 1'b1;
    defparam \add_21/i7 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i6  (.I0(counter[6]), .I1(1'b0), .CI(\add_21/n10 ), 
            .O(n89[6]), .CO(\add_21/n12 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i6 .I0_POLARITY = 1'b1;
    defparam \add_21/i6 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i5  (.I0(counter[5]), .I1(1'b0), .CI(\add_21/n8 ), 
            .O(n89[5]), .CO(\add_21/n10 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i5 .I0_POLARITY = 1'b1;
    defparam \add_21/i5 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i4  (.I0(counter[4]), .I1(1'b0), .CI(\add_21/n6 ), 
            .O(n89[4]), .CO(\add_21/n8 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i4 .I0_POLARITY = 1'b1;
    defparam \add_21/i4 .I1_POLARITY = 1'b1;
    EFX_ADD \add_21/i3  (.I0(counter[3]), .I1(1'b0), .CI(\add_21/n4 ), 
            .O(n89[3]), .CO(\add_21/n6 )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam \add_21/i3 .I0_POLARITY = 1'b1;
    defparam \add_21/i3 .I1_POLARITY = 1'b1;
    EFX_RAM_5K mem (.WCLK(1'b0), .RCLK(\clk~O ), .WCLKE(1'b0), .WE(1'b0), 
            .RE(1'b1), .WDATA({8'b00000000}), .WADDR({9'b000000000}), 
            .RADDR({5'b00000, counter[28:25]}), .RDATA({Open_0, Open_1, 
            \rdata[5] , \rdata[4] , \rdata[3] , \rdata[2] , \rdata[1] , 
            \rdata[0] })) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_RAM_5K, READ_WIDTH=8, WRITE_WIDTH=8, WCLK_POLARITY=1'b1, WCLKE_POLARITY=1'b1, WE_POLARITY=1'b1, RCLK_POLARITY=1'b1, RE_POLARITY=1'b1, OUTPUT_REG=1'b0, WRITE_MODE="READ_UNKNOWN", INIT_0=256'h0000000000000000000000000000000000000000201008040201201008040201, INIT_1=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_2=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_3=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_4=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_5=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_6=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_7=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_8=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_9=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_A=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_B=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_C=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_D=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_E=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_F=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_10=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_11=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_12=256'h0000000000000000000000000000000000000000000000000000000000000000, INIT_13=256'h0000000000000000000000000000000000000000000000000000000000000000, PRESERVE_USER_INIT=1'b1, RAMSIZE=96 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(45)
    defparam mem.READ_WIDTH = 8;
    defparam mem.WRITE_WIDTH = 8;
    defparam mem.WCLK_POLARITY = 1'b1;
    defparam mem.WCLKE_POLARITY = 1'b1;
    defparam mem.WE_POLARITY = 1'b1;
    defparam mem.RCLK_POLARITY = 1'b1;
    defparam mem.RE_POLARITY = 1'b1;
    defparam mem.INIT_0 = 256'h0000000000000000000000000000000000000000201008040201201008040201;
    defparam mem.INIT_1 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_2 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_3 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_4 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_5 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_6 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_7 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_8 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_9 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_A = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_B = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_C = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_D = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_E = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_F = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_10 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_11 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_12 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.INIT_13 = 256'h0000000000000000000000000000000000000000000000000000000000000000;
    defparam mem.OUTPUT_REG = 1'b0;
    defparam mem.WRITE_MODE = "READ_UNKNOWN";
    EFX_LUT4 LUT__424 (.I0(n27[3]), .I1(n89[3]), .I2(reverse), .O(n149_4[3])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__424.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__425 (.I0(n27[2]), .I1(n89_2[2]), .I2(reverse), .O(n149_5[2])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__425.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__426 (.I0(counter[14]), .I1(counter[18]), .I2(counter[19]), 
            .I3(counter[20]), .O(n189)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__426.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__427 (.I0(n189), .I1(counter[15]), .I2(counter[16]), 
            .I3(counter[17]), .O(n190)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__427.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__428 (.I0(counter[6]), .I1(counter[12]), .O(n191)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8888 */ ;
    defparam LUT__428.LUTMASK = 16'h8888;
    EFX_LUT4 LUT__429 (.I0(counter[5]), .I1(counter[4]), .I2(counter[3]), 
            .I3(counter[0]), .O(n192)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__429.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__430 (.I0(counter[2]), .I1(counter[1]), .I2(counter[7]), 
            .I3(counter[13]), .O(n193)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__430.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__431 (.I0(counter[8]), .I1(counter[9]), .I2(counter[10]), 
            .I3(counter[11]), .O(n194)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__431.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__432 (.I0(n191), .I1(n192), .I2(n193), .I3(n194), .O(n195)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__432.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__433 (.I0(counter[22]), .I1(counter[23]), .I2(counter[24]), 
            .I3(counter[25]), .O(n196)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__433.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__434 (.I0(counter[27]), .I1(counter[26]), .I2(counter[21]), 
            .I3(counter[28]), .O(n197)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h4000 */ ;
    defparam LUT__434.LUTMASK = 16'h4000;
    EFX_LUT4 LUT__435 (.I0(n190), .I1(n195), .I2(n196), .I3(n197), .O(n198)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__435.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__436 (.I0(counter[6]), .I1(counter[12]), .O(n199)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h1111 */ ;
    defparam LUT__436.LUTMASK = 16'h1111;
    EFX_LUT4 LUT__437 (.I0(counter[5]), .I1(counter[4]), .I2(counter[3]), 
            .I3(counter[0]), .O(n200)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h0001 */ ;
    defparam LUT__437.LUTMASK = 16'h0001;
    EFX_LUT4 LUT__438 (.I0(counter[2]), .I1(counter[1]), .I2(counter[7]), 
            .I3(counter[13]), .O(n201)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h0001 */ ;
    defparam LUT__438.LUTMASK = 16'h0001;
    EFX_LUT4 LUT__439 (.I0(counter[8]), .I1(counter[9]), .I2(counter[10]), 
            .I3(counter[11]), .O(n202)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h0001 */ ;
    defparam LUT__439.LUTMASK = 16'h0001;
    EFX_LUT4 LUT__440 (.I0(n199), .I1(n200), .I2(n201), .I3(n202), .O(n203)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__440.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__441 (.I0(counter[15]), .I1(counter[16]), .I2(counter[17]), 
            .O(n204)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h0101 */ ;
    defparam LUT__441.LUTMASK = 16'h0101;
    EFX_LUT4 LUT__442 (.I0(counter[14]), .I1(counter[18]), .I2(counter[19]), 
            .I3(counter[20]), .O(n205)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h0001 */ ;
    defparam LUT__442.LUTMASK = 16'h0001;
    EFX_LUT4 LUT__443 (.I0(counter[22]), .I1(counter[23]), .I2(counter[24]), 
            .I3(counter[25]), .O(n206)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h0001 */ ;
    defparam LUT__443.LUTMASK = 16'h0001;
    EFX_LUT4 LUT__444 (.I0(counter[21]), .I1(counter[26]), .I2(counter[27]), 
            .I3(counter[28]), .O(n207)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h0001 */ ;
    defparam LUT__444.LUTMASK = 16'h0001;
    EFX_LUT4 LUT__445 (.I0(n204), .I1(n205), .I2(n206), .I3(n207), .O(n208)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h8000 */ ;
    defparam LUT__445.LUTMASK = 16'h8000;
    EFX_LUT4 LUT__446 (.I0(n208), .I1(n203), .I2(n27[1]), .O(n209)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h0707 */ ;
    defparam LUT__446.LUTMASK = 16'h0707;
    EFX_LUT4 LUT__447 (.I0(n198), .I1(n89_3[1]), .I2(n209), .I3(reverse), 
            .O(n149_6[1])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h0f44 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__447.LUTMASK = 16'h0f44;
    EFX_LUT4 LUT__448 (.I0(n27[6]), .I1(n89[6]), .I2(reverse), .O(n149_7[6])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__448.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__449 (.I0(n27[7]), .I1(n89[7]), .I2(reverse), .O(n149_8[7])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__449.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__450 (.I0(n27[8]), .I1(n89[8]), .I2(reverse), .O(n149_9[8])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__450.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__451 (.I0(n27[9]), .I1(n89[9]), .I2(reverse), .O(n149_10[9])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__451.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__452 (.I0(n27[10]), .I1(n89[10]), .I2(reverse), .O(n149_11[10])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__452.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__453 (.I0(n27[11]), .I1(n89[11]), .I2(reverse), .O(n149_12[11])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__453.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__454 (.I0(n27[12]), .I1(n89[12]), .I2(reverse), .O(n149_13[12])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__454.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__455 (.I0(n27[13]), .I1(n89[13]), .I2(reverse), .O(n149_14[13])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__455.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__456 (.I0(n27[14]), .I1(n89[14]), .I2(reverse), .O(n149_15[14])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__456.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__457 (.I0(n27[15]), .I1(n89[15]), .I2(reverse), .O(n149_16[15])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__457.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__458 (.I0(n27[16]), .I1(n89[16]), .I2(reverse), .O(n149_17[16])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__458.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__459 (.I0(n27[17]), .I1(n89[17]), .I2(reverse), .O(n149_18[17])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__459.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__460 (.I0(n27[18]), .I1(n89[18]), .I2(reverse), .O(n149_19[18])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__460.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__461 (.I0(n27[19]), .I1(n89[19]), .I2(reverse), .O(n149_20[19])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__461.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__462 (.I0(n27[20]), .I1(n89[20]), .I2(reverse), .O(n149_21[20])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__462.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__463 (.I0(n27[21]), .I1(n89[21]), .I2(reverse), .O(n149_22[21])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__463.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__464 (.I0(n27[22]), .I1(n89[22]), .I2(reverse), .O(n149_23[22])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__464.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__465 (.I0(n27[23]), .I1(n89[23]), .I2(reverse), .O(n149_24[23])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__465.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__466 (.I0(n27[24]), .I1(n89[24]), .I2(reverse), .O(n149_25[24])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__466.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__467 (.I0(n27[25]), .I1(n89[25]), .I2(reverse), .O(n149_26[25])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__467.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__468 (.I0(n27[26]), .I1(n89[26]), .I2(reverse), .O(n149_27[26])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__468.LUTMASK = 16'hacac;
    EFX_LUT4 LUT__469 (.I0(n208), .I1(n203), .I2(n27[27]), .O(n210)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h7070 */ ;
    defparam LUT__469.LUTMASK = 16'h7070;
    EFX_LUT4 LUT__470 (.I0(n198), .I1(n89[27]), .I2(n210), .I3(reverse), 
            .O(n149_28[27])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hf044 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__470.LUTMASK = 16'hf044;
    EFX_LUT4 LUT__471 (.I0(n198), .I1(n89[28]), .I2(n27[28]), .I3(reverse), 
            .O(n149_29[28])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hf044 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__471.LUTMASK = 16'hf044;
    EFX_LUT4 LUT__474 (.I0(\rdata[5] ), .O(led[5])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h5555, EFX_ATTRIBUTE_INSTANCE__IS_LUT_SOP_INF_INV=TRUE */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(84)
    defparam LUT__474.LUTMASK = 16'h5555;
    EFX_LUT4 LUT__475 (.I0(\rdata[4] ), .O(led[4])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h5555, EFX_ATTRIBUTE_INSTANCE__IS_LUT_SOP_INF_INV=TRUE */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(84)
    defparam LUT__475.LUTMASK = 16'h5555;
    EFX_LUT4 LUT__476 (.I0(\rdata[3] ), .O(led[3])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h5555, EFX_ATTRIBUTE_INSTANCE__IS_LUT_SOP_INF_INV=TRUE */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(84)
    defparam LUT__476.LUTMASK = 16'h5555;
    EFX_LUT4 LUT__477 (.I0(\rdata[2] ), .O(led[2])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h5555, EFX_ATTRIBUTE_INSTANCE__IS_LUT_SOP_INF_INV=TRUE */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(84)
    defparam LUT__477.LUTMASK = 16'h5555;
    EFX_LUT4 LUT__478 (.I0(\rdata[1] ), .O(led[1])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h5555, EFX_ATTRIBUTE_INSTANCE__IS_LUT_SOP_INF_INV=TRUE */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(84)
    defparam LUT__478.LUTMASK = 16'h5555;
    EFX_LUT4 LUT__479 (.I0(\rdata[0] ), .O(led[0])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'h5555, EFX_ATTRIBUTE_INSTANCE__IS_LUT_SOP_INF_INV=TRUE */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(84)
    defparam LUT__479.LUTMASK = 16'h5555;
    EFX_LUT4 LUT__422 (.I0(n27[5]), .I1(n89[5]), .I2(reverse), .O(n149_2[5])) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_LUT4, LUTMASK=16'hacac */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(80)
    defparam LUT__422.LUTMASK = 16'hacac;
    EFX_GBUFCE CLKBUF__0 (.CE(1'b1), .I(clk), .O(\clk~O )) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_GBUFCE, CE_POLARITY=1'b1 */ ;
    defparam CLKBUF__0.CE_POLARITY = 1'b1;
    EFX_ADD \sub_10/add_2/i1__AUX_ADD_CI  (.I0(1'b1), .I1(1'b1), .CI(1'b0), 
            .CO(n211)) /* verific EFX_ATTRIBUTE_CELL_NAME=EFX_ADD, I0_POLARITY=1'b1, I1_POLARITY=1'b1 */ ;   // /home/ofdouglas/Design/tinkering/FPGA/efinity/t20_helloworld/helloworld.v(77)
    defparam \sub_10/add_2/i1__AUX_ADD_CI .I0_POLARITY = 1'b1;
    defparam \sub_10/add_2/i1__AUX_ADD_CI .I1_POLARITY = 1'b1;
    
endmodule

//
// Verific Verilog Description of module EFX_LUT4_c22341f8_0
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_FF_c22341f8_0
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_FF_c22341f8_1
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_ADD_c22341f8_0
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_RAM_5K_c22341f8__8_8_0
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_1
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_2
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_3
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_4
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_5
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_6
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_7
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_8
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_9
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_10
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_LUT4_c22341f8_11
// module not written out since it is a black box. 
//


//
// Verific Verilog Description of module EFX_GBUFCE_c22341f8_0
// module not written out since it is a black box. 
//

