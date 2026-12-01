// Dual-port Block ROM
module block_rom #(
    parameter int WORD_ADDR_BITS = 11,
    parameter int ADDR_MSB = WORD_ADDR_BITS + 1,
    parameter int unsigned NUM_PIPE_STAGES = 1 // Includes the synchronous ROM read
) (
    bus_slave_interface.slave bus_main,
    bus_slave_read_port.slave bus_port2
);

localparam int NUM_WORDS = 2 ** WORD_ADDR_BITS;

(* rom_style = "block" *)
logic [31:0] rom_word_array [0 : NUM_WORDS-1];

logic [WORD_ADDR_BITS-1:0] main_word_addr;
logic [WORD_ADDR_BITS-1:0] port2_word_addr;
logic write_error, main_word_addr_error, port2_word_addr_error;

assign main_word_addr        = bus_main.addr[WORD_ADDR_BITS+1:2];
assign port2_word_addr       = bus_port2.addr[WORD_ADDR_BITS+1:2];
assign write_error           = bus_main.valid && (|bus_main.wr_strobe);

generate
    if (ADDR_MSB > WORD_ADDR_BITS + 1) begin : gen_main_addr_error
        assign main_word_addr_error = bus_main.valid &&
                                      (|bus_main.addr[ADDR_MSB:WORD_ADDR_BITS+2]);
    end else begin : gen_no_main_addr_error
        assign main_word_addr_error = 1'b0;
    end

    if (ADDR_MSB > WORD_ADDR_BITS + 1) begin : gen_port2_addr_error
        assign port2_word_addr_error = bus_port2.valid &&
                                       (|bus_port2.addr[ADDR_MSB:WORD_ADDR_BITS+2]);
    end else begin : gen_no_port2_addr_error
        assign port2_word_addr_error = 1'b0;
    end
endgenerate

if (NUM_PIPE_STAGES < 1) begin : gen_invalid_depth
    $error("block_rom requires at least one synchronous read stage");
end

typedef struct packed {
    logic        valid;
    logic        error;
    logic [31:0] data;
} rom_response_t;

rom_response_t main_read [1:NUM_PIPE_STAGES];
rom_response_t port2_read [1:NUM_PIPE_STAGES];

always_ff @(posedge bus_main.clk) begin
    if (!bus_main.rst_n) begin
        main_read[1]  <= '0;
        port2_read[1] <= '0;
    end else begin
        main_read[1].data   <= rom_word_array[main_word_addr];
        main_read[1].valid  <= bus_main.valid && !(|bus_main.wr_strobe);
        main_read[1].error  <= write_error || main_word_addr_error;
        port2_read[1].data  <= rom_word_array[port2_word_addr];
        port2_read[1].valid <= bus_port2.valid && !port2_word_addr_error;
        port2_read[1].error <= port2_word_addr_error;
    end
end

for (genvar i = 2; i <= NUM_PIPE_STAGES; i++) begin : gen_read_stage
    always_ff @(posedge bus_main.clk) begin
        if (!bus_main.rst_n) begin
            main_read[i]  <= '0;
            port2_read[i] <= '0;
        end else begin
            main_read[i]  <= main_read[i-1];
            port2_read[i] <= port2_read[i-1];
        end
    end
end

assign {bus_main.rd_valid, bus_main.error, bus_main.rd_data} = main_read[NUM_PIPE_STAGES];
assign {bus_port2.rd_valid, bus_port2.error, bus_port2.rd_data} = port2_read[NUM_PIPE_STAGES];
assign bus_main.wr_ack = 1'b0;

`ifdef SYNTHESIS
initial begin
    // ROM contents are the UART bootloader image (mem/bootloader.hex).
    $readmemh("bootloader.hex", rom_word_array);
end
`else
initial begin
    string rom_path;
    int rom_fd;

    if (!$value$plusargs("FIRMWARE_HEX=%s", rom_path) &&
        !$value$plusargs("BOOTLOADER_HEX=%s", rom_path)) begin
        rom_path = "bootloader.hex";
        rom_fd = $fopen(rom_path, "r");
        if (rom_fd == 0) begin
            rom_path = "mem/bootloader.hex";
            rom_fd = $fopen(rom_path, "r");
        end
        if (rom_fd == 0) begin
            // xsim cwd is cpu.sim/sim_1/behav/xsim.
            rom_path = "../../../../../cpu/mem/bootloader.hex";
            rom_fd = $fopen(rom_path, "r");
        end
    end else begin
        rom_fd = $fopen(rom_path, "r");
    end

    if (rom_fd == 0) begin
        $fatal(1, "block_rom: could not load bootloader hex - run make in firmware/ and pass +FIRMWARE_HEX=<path> if needed");
    end
    $fclose(rom_fd);
    $readmemh(rom_path, rom_word_array);
    $display("block_rom: loaded %s, %0d words, [0]=0x%08x", rom_path, NUM_WORDS, rom_word_array[0]);
end
`endif

endmodule
