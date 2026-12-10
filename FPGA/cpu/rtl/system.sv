import cpu_config_pkg::*;

module system #(
    parameter bit USE_BRAM_DECODER = 1'b0,
    parameter bit SAME_CYCLE_CSR_READ = 1'b1,
    parameter int unsigned ROM_READ_STAGES = 1,
    parameter int unsigned TCM_SRAM_WRITE_STAGES = 1,
    parameter int unsigned TCM_SRAM_READ_STAGES = 1,
    parameter int unsigned MAIN_SRAM_REQUEST_STAGES = 2,
    parameter int unsigned MAIN_SRAM_READ_STAGES = 2,
    parameter int unsigned MAIN_SRAM_WRITE_STAGES = 2
) (
    input  logic clk_in,
    output logic [7:0] led,
    output logic uart_tx_out,
    input logic uart_rx_in,
    output logic debug_uart_tx,
    input logic debug_uart_rx,
    output logic spi_clk,
    input logic spi_miso,
    output logic spi_mosi,
    output logic spi_cs_n
);

timeunit 1ps / 1ps;

logic rst_n;
logic clk;
logic clk_locked;
logic system_rst_n;
assign system_rst_n = rst_n && clk_locked;
logic watchdog_reset_request; // from watchdog peripheral
logic debug_reset_request; // from debug UART
logic reset_request; // combined reset request
assign reset_request = watchdog_reset_request || debug_reset_request;

// TODO: get rid of debug LEDs once we have better signaling for HW faults
logic [7:0] gpio_led_enables;
logic [3:0] debug_leds;
logic [63:0] mtime;
logic [15:0] external_irqs;
logic uart_irq_out;
logic mti_irq;
logic mei_irq;
// TODO: implement mei_irq
assign mei_irq = '0;
assign external_irqs = {15'b0, uart_irq_out};

reset_control reset_controller(
    .clk(clk),
    .rst_n(rst_n),
    .reset_request(reset_request)
);

`ifdef VERILATOR
// Model the clock wizard's 140 MHz output once the board clock starts.
localparam realtime CLK_HALF_PERIOD = 0.5s / 140_000_000;
initial begin
    clk = 1'b0;
    @(posedge clk_in);
    forever #(CLK_HALF_PERIOD) clk = ~clk;
end
assign clk_locked = 1'b1;
`else
clk_wiz_0 clk_wiz(
    .clk_out1(clk),
    .reset(1'b0),
    .locked(clk_locked),
    .clk_in1(clk_in)
);
`endif

debug_uart_controller debug_uart_controller_inst(
    .clk(clk),
    .rst_n(rst_n),
    .debug_uart_rx(debug_uart_rx),
    .debug_uart_tx(debug_uart_tx),
    .debug_reset_request(debug_reset_request)
);

// Instruction ROM for the CPU (private access)
bus_slave_interface #(.ADDR_MSB(ROM_ADDR_MSB)) rom_fetch();
// Alternate ROM access from main system bus, for loading data from ROM
bus_slave_read_port #(.ADDR_MSB(ROM_ADDR_MSB)) rom_alt_port();
block_rom #(
    .WORD_ADDR_BITS(ROM_ADDR_MSB-1),
    .ADDR_MSB(ROM_ADDR_MSB),
    .NUM_PIPE_STAGES(ROM_READ_STAGES)
) cpu_rom (
    .bus_main(rom_fetch.slave),
    .bus_port2(rom_alt_port.slave)
);

// Tightly-coupled data RAM for the CPU (bus_main = data, bus_port2 = instruction fetch)
bus_slave_interface #(.ADDR_MSB(TCM_SRAM_ADDR_MSB)) tcm_sram_bus();
bus_slave_read_port #(.ADDR_MSB(TCM_SRAM_ADDR_MSB)) tcm_sram_ifetch();
block_sram #(
    .WORD_ADDR_BITS(TCM_SRAM_ADDR_MSB-1),
    .READ_PIPE_STAGES(TCM_SRAM_READ_STAGES),
    .WRITE_PIPE_STAGES(TCM_SRAM_WRITE_STAGES)
) cpu_sram (
    .bus_main(tcm_sram_bus.slave),
    .bus_port2(tcm_sram_ifetch.slave)
);

// Main data RAM (larger, but has access latency)
bus_slave_interface #(.ADDR_MSB(MAIN_SRAM_ADDR_MSB)) main_sram_bus();
bus_slave_read_port #(.ADDR_MSB(MAIN_SRAM_ADDR_MSB)) main_sram_ifetch(); // Unused

bus_slave_interface #(.ADDR_MSB(MAIN_SRAM_ADDR_MSB)) main_sram_bus_reg();
bus_adapter #(
    .ADDR_MSB(MAIN_SRAM_ADDR_MSB),
    .NUM_PIPE_STAGES(MAIN_SRAM_REQUEST_STAGES)
) main_sram_bus_adapter (
    .bus_in (main_sram_bus.slave),
    .bus_out(main_sram_bus_reg.master)
);

block_sram #(
    .WORD_ADDR_BITS(MAIN_SRAM_ADDR_MSB-1),
    .READ_PIPE_STAGES(MAIN_SRAM_READ_STAGES),
    .WRITE_PIPE_STAGES(MAIN_SRAM_WRITE_STAGES)
) main_sram (
    .bus_main(main_sram_bus_reg.slave),
    .bus_port2(main_sram_ifetch.slave)
);

// Peripheral bus. Adapter is a 1-cycle pipeline, so the CPU-facing and
// peripheral-facing sides are separate interface instances.
bus_slave_interface #(.ADDR_MSB(PERIPH_ADDR_MSB+3)) periph_bus();
bus_slave_interface #(.ADDR_MSB(PERIPH_ADDR_MSB+3)) periph_bus_reg();

bus_adapter #(.ADDR_MSB(PERIPH_ADDR_MSB+3)) periph_bus_adapter (
    .bus_in (periph_bus.slave),
    .bus_out(periph_bus_reg.master)
);

system_peripherals #(.ADDR_MSB(PERIPH_ADDR_MSB+3)) peripherals (
    .bus(periph_bus_reg.slave),
    .sys_gpio_led_enables(gpio_led_enables),
    .uart_irq_out(uart_irq_out),
    .uart_tx_out(uart_tx_out),
    .uart_rx_in(uart_rx_in),
    .spi_clk(spi_clk),
    .spi_cs_n(spi_cs_n),
    .spi_mosi(spi_mosi),
    .spi_miso(spi_miso),
    .mti_irq(mti_irq),
    .mtime(mtime),
    .reset_request(watchdog_reset_request),
    .i_cache_enable(i_cache_enable),
    .i_cache_invalidate_req(i_cache_invalidate_req),
    .i_cache_invalidate_done(i_cache_invalidate_done)
);

assign led = {debug_leds, gpio_led_enables[3:0]};

// System bus. address_bus[31:28] selects regions
logic [31:0] address_bus;
logic [31:2] cpu_word_address;
logic [31:0] data_read_bus;
logic [31:0] data_write_bus;
logic [ 3:0] byte_enables;
logic memory_access_valid;
logic memory_rd_valid;
logic memory_wr_ack;
logic memory_access_error;
logic cpu_request;
logic rom_trap;
logic periph_trap;
logic unaligned_write_trap;

logic is_write;
assign is_write = |byte_enables;
assign address_bus = {cpu_word_address, 2'b00};

always_comb begin
    logic aligned_write;
    case (address_bus[1:0])
        // 1, 2, or 4 bytes
        2'b00 : aligned_write = (byte_enables == 4'b0001) || (byte_enables == 4'b0010) ||
                                (byte_enables == 4'b0100) || (byte_enables == 4'b1000) ||
                                (byte_enables == 4'b0011) || (byte_enables == 4'b1100) || 
                                (byte_enables == 4'b1111);
        default : aligned_write = 0;
    endcase

    unaligned_write_trap = cpu_request && is_write && !aligned_write;
end

logic [3:0] region;
assign region = address_bus[REGION_BITS_MSB:REGION_BITS_LSB];

logic region_rom, region_tcm_ram, region_main_ram, region_periph;
assign region_rom       = (region == REGION_BOOT_ROM);
assign region_tcm_ram   = (region == REGION_TCM_SRAM);
assign region_main_ram  = (region == REGION_MAIN_SRAM);
assign region_periph    = (region == REGION_PERIPH);

always_comb begin
    memory_access_valid = 1'b0;
    memory_rd_valid = 1'b0;
    memory_wr_ack = 1'b0;
    periph_trap = 1'b0;

    if (region_rom) begin
        memory_rd_valid = rom_alt_port.rd_valid;
    end else if (region_tcm_ram) begin
        memory_rd_valid = tcm_sram_bus.rd_valid;
        memory_wr_ack = tcm_sram_bus.wr_ack;
    end else if (region_main_ram) begin
        memory_rd_valid = main_sram_bus.rd_valid;
        memory_wr_ack = main_sram_bus.wr_ack;
    end else if (region_periph) begin
        memory_rd_valid = periph_bus.rd_valid;
        memory_wr_ack = periph_bus.wr_ack;
        periph_trap = periph_bus.error;
    end
    memory_access_valid = is_write ? memory_wr_ack : memory_rd_valid;
end

// Read bus multiplexing
always_comb begin
    data_read_bus = '0;
    
    if (region_rom) begin
        data_read_bus = rom_alt_port.rd_data;
    end else if (region_tcm_ram) begin
        data_read_bus = tcm_sram_bus.rd_data;
    end else if (region_main_ram) begin
        data_read_bus = main_sram_bus.rd_data;
    end else if (region_periph) begin
        data_read_bus = periph_bus.rd_data;
    end
end

// Queue of request regions (upper 4 address bits of each request)
logic region_queue_out_valid, region_queue_pop;
logic region_queue_in_ready, region_queue_in_valid;
logic [3:0] region_queue_data_in, region_queue_data_out;
queue #(
    .WIDTH(4),
    .DEPTH(8)
) rq_region_queue (
    .clk(clk),
    .rst_n(rst_n),
    .in_data(region_queue_data_in),
    .in_valid(region_queue_in_valid),
    .in_ready(region_queue_in_ready),
    .out_data(region_queue_data_out),
    .out_valid(region_queue_out_valid),
    .out_strobe(region_queue_pop),
    .out_num_items()
);

// CPU : I-Cache Interface (combinatorial)
logic [31:2] cpu_fetch_addr;
logic [31:0] cache_fetch_addr;
logic [31:0] cache_instruction, cpu_instruction;
logic        cache_fetch_valid, cpu_fetch_valid;
logic        cache_fetch_request;
logic        cpu_stall, cpu_fetch_redirect;
logic        cache_fetch_error, cpu_fetch_error;

logic i_cache_enable;
logic i_cache_invalidate_req;
logic i_cache_invalidate_done;

// Fetch Region Selection
logic fetch_region_rom, fetch_region_tcm_sram;
logic valid_rom_fetch, valid_tcm_sram_fetch;

assign fetch_region_rom      = (cache_fetch_addr[31:28] == REGION_BOOT_ROM);
assign fetch_region_tcm_sram = (cache_fetch_addr[31:28] == REGION_TCM_SRAM);
assign valid_rom_fetch       = cache_fetch_request && fetch_region_rom;
assign valid_tcm_sram_fetch  = cache_fetch_request && fetch_region_tcm_sram;

// Enqueue new transactions
assign region_queue_data_in  = cache_fetch_addr[31:28];
assign region_queue_in_valid = valid_rom_fetch || valid_tcm_sram_fetch;

always_comb begin
    // Complete pending transactions
    case (region_queue_data_out)
        REGION_BOOT_ROM: begin
            cache_instruction = rom_fetch.rd_data;
            cache_fetch_error = rom_fetch.error;
            cache_fetch_valid = rom_fetch.rd_valid && !rom_fetch.error && region_queue_out_valid;
        end
        REGION_TCM_SRAM: begin
            cache_instruction = tcm_sram_ifetch.rd_data;
            cache_fetch_error = tcm_sram_ifetch.error;
            cache_fetch_valid = tcm_sram_ifetch.rd_valid && !tcm_sram_ifetch.error && region_queue_out_valid;
        end
        default: begin
            cache_instruction = 32'h0000_0013;
            cache_fetch_error = 1'b0;
            cache_fetch_valid = 1'b0;
        end
    endcase

    region_queue_pop  = (cache_fetch_valid || cache_fetch_error) && region_queue_out_valid;
end


assign rom_fetch.clk   = clk;
assign rom_fetch.rst_n = system_rst_n;
assign rom_fetch.valid = valid_rom_fetch;
assign rom_fetch.wr_strobe = '0;
assign rom_fetch.wr_data = '0;
assign rom_fetch.addr = cache_fetch_addr[ROM_ADDR_MSB:2];
// A data load holds cpu_request until completion. Issue it once so a
// delayed copy of its response cannot satisfy the following load.
logic rom_load_pending;
always_ff @(posedge clk) begin
    if (!system_rst_n || rom_alt_port.rd_valid || rom_alt_port.error)
        rom_load_pending <= 1'b0;
    else if (rom_alt_port.valid)
        rom_load_pending <= 1'b1;
end
assign rom_alt_port.valid = region_rom && cpu_request && !is_write && !rom_load_pending;
assign rom_alt_port.addr = address_bus[ROM_ADDR_MSB:2];
assign rom_trap = rom_fetch.error || rom_alt_port.error;

assign tcm_sram_bus.clk   = clk;
assign tcm_sram_bus.rst_n = system_rst_n;
assign tcm_sram_bus.valid = region_tcm_ram && cpu_request;
assign tcm_sram_bus.wr_strobe = byte_enables;
assign tcm_sram_bus.wr_data = data_write_bus;
assign tcm_sram_bus.addr = address_bus[TCM_SRAM_ADDR_MSB:2];

assign tcm_sram_ifetch.valid = valid_tcm_sram_fetch;
assign tcm_sram_ifetch.addr = cache_fetch_addr[TCM_SRAM_ADDR_MSB:2];

assign main_sram_bus.clk   = clk;
assign main_sram_bus.rst_n = system_rst_n;
assign main_sram_bus.valid = region_main_ram && cpu_request;
assign main_sram_bus.wr_strobe = byte_enables;
assign main_sram_bus.wr_data = data_write_bus;
assign main_sram_bus.addr = address_bus[MAIN_SRAM_ADDR_MSB:2];

assign main_sram_bus_reg.clk   = clk;
assign main_sram_bus_reg.rst_n = system_rst_n;
assign main_sram_ifetch.valid = 1'b0;
assign main_sram_ifetch.addr = '0;

assign periph_bus.clk   = clk;
assign periph_bus.rst_n = system_rst_n;
assign periph_bus.valid = region_periph && cpu_request;
assign periph_bus.wr_strobe = byte_enables;
assign periph_bus.wr_data = data_write_bus;
assign periph_bus.addr = address_bus[PERIPH_ADDR_MSB+3:2];

assign periph_bus_reg.clk   = clk;
assign periph_bus_reg.rst_n = system_rst_n;

assign memory_access_error = cpu_request && (periph_trap || (region_rom && is_write) ||
                                            !(region_rom || region_tcm_ram || region_main_ram || region_periph));

// Latch HW faults
always_ff @(posedge clk) begin
    if (!system_rst_n) begin
        debug_leds <= '0;
    end else begin
        debug_leds[3] <= memory_access_error  ? 1'b1 : debug_leds[3];
        debug_leds[2] <= rom_trap             ? 1'b1 : debug_leds[2];
        debug_leds[1] <= periph_trap          ? 1'b1 : debug_leds[1];
        debug_leds[0] <= unaligned_write_trap ? 1'b1 : debug_leds[0];
    end
end

rv32cpu #(
    .USE_BRAM_DECODER(USE_BRAM_DECODER),
    .SAME_CYCLE_CSR_READ(SAME_CYCLE_CSR_READ)
) cpu(
    .clk               (clk),
    .rst_n             (system_rst_n),
    .instruction_fetch (cpu_instruction),
    .fetch_addr        (cpu_fetch_addr),
    .fetch_redirect    (cpu_fetch_redirect),
    .fetch_valid       (cpu_fetch_valid),
    .fetch_fault       (cpu_fetch_error),
    .cpu_stall         (cpu_stall),
    .load_fault        (memory_access_error && !is_write),
    .store_fault       (memory_access_error && is_write),
    .store_unaligned   (unaligned_write_trap),
    .mti_irq           (mti_irq),
    .mei_irq           (mei_irq),
    .external_irqs     (external_irqs),
    .valid             (cpu_request),
    .wr_strobe         (byte_enables),
    .wr_data           (data_write_bus),
    .addr              (cpu_word_address),
    .rd_valid          (memory_rd_valid),
    .rd_data           (data_read_bus),
    .wr_ack            (memory_wr_ack)
);

instruction_cache i_cache (
    .clk(clk),
    .rst_n(system_rst_n),
    .invalidate_request(i_cache_invalidate_req),
    .invalidate_done(i_cache_invalidate_done),
    .cache_enable(i_cache_enable),
    .cpu_fetch_addr(cpu_fetch_addr),
    .cpu_fetch_redirect(cpu_fetch_redirect),
    .cpu_stall(cpu_stall),
    .cpu_fetch_valid(cpu_fetch_valid),
    .cpu_fetch_error(cpu_fetch_error),
    .cpu_instruction(cpu_instruction),
    .ext_fetch_addr(cache_fetch_addr),
    .ext_fetch_request(cache_fetch_request),
    .ext_fetch_valid(cache_fetch_valid),
    .ext_fetch_error(cache_fetch_error),
    .ext_instruction(cache_instruction)
);

endmodule

