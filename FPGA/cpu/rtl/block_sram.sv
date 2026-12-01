module block_sram #(
    parameter int WORD_ADDR_BITS = 11,
    parameter int unsigned READ_PIPE_STAGES = 1, // Minimum of 1. After the synchronous read on both ports
    parameter int unsigned WRITE_PIPE_STAGES = 1 // Registers before the array write
) (
    bus_slave_interface.slave bus_main,
    bus_slave_read_port.slave bus_port2
);

localparam int EXTRA_READ_STAGES = READ_PIPE_STAGES - 1;
localparam int NUM_WORDS = 2 ** WORD_ADDR_BITS;

(* ram_style = "block" *)
logic [31:0] sram_word_array [0 : NUM_WORDS-1];

typedef struct packed {
    logic        valid;
    logic [31:0] data;
} read_response_t;

read_response_t main_read [0:EXTRA_READ_STAGES];
read_response_t port2_read [0:EXTRA_READ_STAGES];

for (genvar i = 1; i <= EXTRA_READ_STAGES; i++) begin : gen_read_stage
    always_ff @(posedge bus_main.clk) begin
        main_read[i].data   <= main_read[i-1].data;
        port2_read[i].data  <= port2_read[i-1].data;
        main_read[i].valid  <= bus_main.rst_n && main_read[i-1].valid;
        port2_read[i].valid <= bus_main.rst_n && port2_read[i-1].valid;
    end
end

assign {bus_main.rd_valid, bus_main.rd_data} = main_read[EXTRA_READ_STAGES];
assign {bus_port2.rd_valid, bus_port2.rd_data} = port2_read[EXTRA_READ_STAGES];

typedef struct packed {
    logic [WORD_ADDR_BITS-1:0] addr;
    logic [31:0] data;
    logic [3:0] strobe;
} write_request_t;

write_request_t write_input, write_output;
logic accept_write, commit_write, write_busy;

assign write_input = {bus_main.addr, bus_main.wr_data, bus_main.wr_strobe};
assign accept_write = !write_busy && bus_main.valid && (|bus_main.wr_strobe);

if (WRITE_PIPE_STAGES == 0) begin : gen_direct_write
    assign write_output = write_input;
    assign commit_write = accept_write;
    always_ff @(posedge bus_main.clk)
        bus_main.wr_ack <= bus_main.rst_n && accept_write;
    assign write_busy = bus_main.wr_ack;
end else begin : gen_buffered_write
    write_request_t writes [0:WRITE_PIPE_STAGES];
    logic [WRITE_PIPE_STAGES:1] occupied;

    assign writes[0] = write_input;
    always_ff @(posedge bus_main.clk) begin
        if (!bus_main.rst_n)
            occupied <= '0;
        else
            occupied <= (occupied << 1) | WRITE_PIPE_STAGES'(accept_write);
    end
    for (genvar i = 1; i <= WRITE_PIPE_STAGES; i++) begin : gen_write_stage
        always_ff @(posedge bus_main.clk)
            writes[i] <= writes[i-1];
    end

    // The CPU consumes the acknowledgment on the edge that commits the write.
    assign write_output = writes[WRITE_PIPE_STAGES];
    assign commit_write = occupied[WRITE_PIPE_STAGES];
    assign bus_main.wr_ack = commit_write;
    assign write_busy = |occupied;
end

always_ff @(posedge bus_main.clk) begin
    if (!bus_main.rst_n) begin
        main_read[0].data   <= '0;
        port2_read[0].data  <= '0;
        main_read[0].valid  <= 1'b0;
        bus_main.error      <= 1'b0;
        port2_read[0].valid <= 1'b0;
        bus_port2.error     <= 1'b0;
    end else begin
        bus_main.error     <= 1'b0;
        main_read[0].valid <= 1'b0;

        if (commit_write) begin
            for (int i = 0; i < 4; i++) begin
                if (write_output.strobe[i])
                    sram_word_array[write_output.addr][8*i +: 8]
                        <= write_output.data[8*i +: 8];
            end
        end else if (!write_busy && bus_main.valid && !(|bus_main.wr_strobe)) begin
            main_read[0].data  <= sram_word_array[bus_main.addr];
            main_read[0].valid <= 1'b1;
        end

        port2_read[0].valid <= bus_port2.valid;
        bus_port2.error    <= 1'b0;

        if (bus_port2.valid) begin
            port2_read[0].data <= sram_word_array[bus_port2.addr];
        end
    end
end

endmodule
