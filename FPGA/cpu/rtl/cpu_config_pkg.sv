package cpu_config_pkg;

    // Bus geometry
    localparam int DATA_BYTES       = 4;
    localparam int REGION_BITS_MSB  = 31;
    localparam int REGION_BITS_LSB  = 28;

    localparam int ROM_ADDR_MSB       = 12; // [12:2] ->  8 KiB
    // localparam int TCM_SRAM_ADDR_MSB  = 12; // [14:2] ->  8 KiB
    localparam int TCM_SRAM_ADDR_MSB  = 14; // [14:2] ->  32 KiB
    // localparam int MAIN_SRAM_ADDR_MSB = 16; // [16:2] ->  128 KiB
    localparam int MAIN_SRAM_ADDR_MSB = 15; // [15:2] ->  64 KiB
    localparam int MEMORY_ADDR_MSB    = MAIN_SRAM_ADDR_MSB;
    localparam int PERIPH_ADDR_MSB    = 7;  // [7:2]  -> 256 B

    // Memory regions (64 KiB each)
    localparam logic [31:0] BOOT_ROM_BASE   = 32'h0001_0000;
    localparam logic [31:0] TCM_SRAM_BASE   = 32'h1000_0000;
    localparam logic [31:0] MAIN_SRAM_BASE  = 32'h2000_0000;
    localparam logic [31:0] RESERVED_2      = 32'h2000_0000;
    localparam logic [31:0] RESERVED_3      = 32'h3000_0000;
    localparam logic [31:0] RESERVED_4      = 32'h4000_0000;
    localparam logic [31:0] RESERVED_5      = 32'h5000_0000;
    localparam logic [31:0] RESERVED_6      = 32'h6000_0000;
    localparam logic [31:0] RESERVED_7      = 32'h7000_0000;
    localparam logic [31:0] PERIPH_BASE     = 32'h8000_0000;

    // Region decode (address bits [31:28])
    localparam logic [3:0] REGION_BOOT_ROM    = 4'h0;
    localparam logic [3:0] REGION_TCM_SRAM    = 4'h1;
    localparam logic [3:0] REGION_MAIN_SRAM   = 4'h2;
    localparam logic [3:0] REGION_RESERVED_3  = 4'h3;
    localparam logic [3:0] REGION_RESERVED_4  = 4'h4;
    localparam logic [3:0] REGION_RESERVED_5  = 4'h5;
    localparam logic [3:0] REGION_RESERVED_6  = 4'h6;
    localparam logic [3:0] REGION_RESERVED_7  = 4'h7;
    localparam logic [3:0] REGION_PERIPH      = 4'h8;

endpackage