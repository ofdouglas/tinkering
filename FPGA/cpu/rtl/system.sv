import cpu_config_pkg::*;

module system #(
    parameter bit USE_BRAM_DECODER = 1'b0,
    parameter bit SAME_CYCLE_CSR_READ = 1'b1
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

logic rst_n;
logic clk;
logic clk_locked;
logic system_rst_n;
assign system_rst_n = rst_n && clk_locked;
logic watchdog_reset_request; // from watchdog peripheral
logic debug_reset_request; // from debug UART
logic reset_request; // combined reset request
assign reset_request = watchdog_reset_request || debug_reset_request;

reset_control reset_controller(
    .clk(clk),
    .rst_n(rst_n),
    .reset_request(reset_request)
);

`ifdef VERILATOR
logic verilator_clk_div = 1'b0;
always_ff @(posedge clk_in) begin
    verilator_clk_div <= ~verilator_clk_div;
end
assign clk = verilator_clk_div;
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
    .ADDR_MSB(ROM_ADDR_MSB)
) cpu_rom (
    .bus_main(rom_fetch.slave),
    .bus_port2(rom_alt_port.slave)
);

// Data RAM for the CPU (bus_main = data, bus_port2 = instruction fetch)
bus_slave_interface #(.ADDR_MSB(SRAM_ADDR_MSB)) sram_bus();
bus_slave_read_port #(.ADDR_MSB(SRAM_ADDR_MSB)) sram_ifetch();
block_sram #(.WORD_ADDR_BITS(SRAM_ADDR_MSB-1)) cpu_sram (
    .bus_main(sram_bus.slave),
    .bus_port2(sram_ifetch.slave)
);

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
    .reset_request(watchdog_reset_request)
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
        2'b00 : aligned_write = (byte_enables == 4'b0001) ||  (byte_enables == 4'b0010) ||
                                (byte_enables == 4'b0100) || (byte_enables == 4'b1000) ||
                                (byte_enables == 4'b0011) || (byte_enables == 4'b1100) || 
                                (byte_enables == 4'b1111);
        default : aligned_write = 0;
    endcase

    unaligned_write_trap = cpu_request && is_write && !aligned_write;
end

logic [3:0] region;
assign region = address_bus[REGION_BITS_MSB:REGION_BITS_LSB];

logic region_rom, region_ram, region_periph;
assign region_rom     = (region == REGION_BOOT_ROM);
assign region_ram     = (region == REGION_SHARED_RAM);
assign region_periph  = (region == REGION_PERIPH);

always_comb begin
    memory_access_valid = 1'b0;
    memory_rd_valid = 1'b0;
    memory_wr_ack = 1'b0;
    periph_trap = 1'b0;

    if (region_rom) begin
        memory_rd_valid = rom_alt_port.rd_valid;
    end else if (region_ram) begin
        memory_rd_valid = sram_bus.rd_valid;
        memory_wr_ack = sram_bus.wr_ack;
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
    end else if (region_ram) begin
        data_read_bus = sram_bus.rd_data;
    end else if (region_periph) begin
        data_read_bus = periph_bus.rd_data;
    end
end


typedef enum logic [1:0] {
    FETCH_ROM,
    FETCH_SRAM,
    FETCH_NONE,
    FETCH_INVALID
} fetch_type_e;

// Registers (Pipelined fetch)
logic [31:2] reg_cpu_fetch_addr, reg_cpu_next_addr;
logic [31:2] reg_fetched_address;
fetch_type_e pending_fetch_type;
logic        is_empty;

// TODO: only need to store and compare MEMORY_ADDR_MSB:2 bits of the address

// Combinatorial
logic [31:2] pc_to_fetch;
logic        fetch_hit;
fetch_type_e next_fetch_type;

// CPU Interface (combinatorial)
logic [31:2] cpu_fetch_addr;
logic [31:2] cpu_next_fetch_addr;
logic [31:0] instruction_fetch;
logic        fetch_valid;
logic        fetch_fault;

// TODO: only need to compare MEMORY_ADDR_MSB:2 bits of the address, plus fetch_type
always_comb begin
    fetch_hit     = (cpu_fetch_addr == reg_fetched_address) && !is_empty;
    pc_to_fetch   = (is_empty || !fetch_hit) ? reg_cpu_fetch_addr : reg_cpu_next_addr;

    case (pc_to_fetch[31:28])
        REGION_BOOT_ROM:    next_fetch_type = FETCH_ROM;
        REGION_SHARED_RAM:  next_fetch_type = FETCH_SRAM;
        default:            next_fetch_type = FETCH_INVALID;
    endcase

    unique case (pending_fetch_type)
        FETCH_ROM: begin
            instruction_fetch = rom_fetch.rd_data;
            fetch_fault       = fetch_hit && rom_fetch.error;
            fetch_valid       = fetch_hit && rom_fetch.rd_valid && !rom_fetch.error;
        end
        FETCH_SRAM: begin
            instruction_fetch = sram_ifetch.rd_data;
            fetch_fault       = fetch_hit && sram_ifetch.error;
            fetch_valid       = fetch_hit && sram_ifetch.rd_valid && !sram_ifetch.error;
        end
        FETCH_NONE: begin
            instruction_fetch = 32'h0000_0013;
            fetch_fault       = '0; // No fault: this is the startup condition.
            fetch_valid       = '0;
        end
        FETCH_INVALID: begin
            instruction_fetch = 32'h0000_0013;
            fetch_fault       = '1;
            fetch_valid       = '0;
        end
        default: begin
            instruction_fetch = 32'h0000_0013;
            fetch_fault       = '1;
            fetch_valid       = '0;
        end
    endcase
end

always_ff @(posedge clk) begin
    if (!system_rst_n) begin
        is_empty            <= '1;
        pending_fetch_type  <= FETCH_NONE;
    end else begin
        is_empty            <= '0;

        // Register the CPU address requests
        reg_cpu_fetch_addr  <= cpu_fetch_addr;
        reg_cpu_next_addr   <= cpu_next_fetch_addr;

        // Set up the next memory read
        reg_fetched_address <= pc_to_fetch;
        pending_fetch_type  <= next_fetch_type;
    end
end

assign rom_fetch.clk   = clk;
assign rom_fetch.rst_n = system_rst_n;
assign rom_fetch.valid = pending_fetch_type == FETCH_ROM;
assign rom_fetch.wr_strobe = '0;
assign rom_fetch.wr_data = '0;
assign rom_fetch.addr = pc_to_fetch[ROM_ADDR_MSB:2];
assign rom_alt_port.valid = region_rom && cpu_request && !is_write;
assign rom_alt_port.addr = address_bus[ROM_ADDR_MSB:2];
assign rom_trap = rom_fetch.error || rom_alt_port.error;

assign sram_bus.clk   = clk;
assign sram_bus.rst_n = system_rst_n;
assign sram_bus.valid = region_ram && cpu_request;
assign sram_bus.wr_strobe = byte_enables;
assign sram_bus.wr_data = data_write_bus;
assign sram_bus.addr = address_bus[SRAM_ADDR_MSB:2];
assign sram_ifetch.valid = pending_fetch_type == FETCH_SRAM;
assign sram_ifetch.addr = pc_to_fetch[SRAM_ADDR_MSB:2];

assign periph_bus.clk   = clk;
assign periph_bus.rst_n = system_rst_n;
assign periph_bus.valid = region_periph && cpu_request;
assign periph_bus.wr_strobe = byte_enables;
assign periph_bus.wr_data = data_write_bus;
assign periph_bus.addr = address_bus[PERIPH_ADDR_MSB+3:2];

assign periph_bus_reg.clk   = clk;
assign periph_bus_reg.rst_n = system_rst_n;

assign memory_access_error = cpu_request && (periph_trap || (region_rom && is_write) ||
                                            !(region_rom || region_ram || region_periph));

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
    .instruction_fetch (instruction_fetch),
    .fetch_addr        (cpu_fetch_addr),
    .next_fetch_addr   (cpu_next_fetch_addr),
    .fetch_valid       (fetch_valid),
    .fetch_fault       (fetch_fault),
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

endmodule

