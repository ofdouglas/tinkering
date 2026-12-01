module bus_adapter #(
    parameter int ADDR_MSB = 23,
    parameter int unsigned NUM_PIPE_STAGES = 1 // Request registers before the slave
) (
    bus_slave_interface.slave  bus_in,
    bus_slave_interface.master bus_out
);

// The CPU holds valid until it samples the registered response. Issue each
// access once, including adjacent accesses with no idle cycle between them.
logic pending;
logic response_valid;
assign response_valid = bus_in.rd_valid || bus_in.wr_ack || bus_in.error;

typedef struct packed {
    logic [ADDR_MSB:2] addr;
    logic [31:0] wr_data;
    logic [3:0] wr_strobe;
} request_t;

request_t request [0:NUM_PIPE_STAGES];
logic request_valid [0:NUM_PIPE_STAGES];
assign request[0] = {bus_in.addr, bus_in.wr_data, bus_in.wr_strobe};
assign request_valid[0] = bus_in.rst_n && bus_in.valid && !pending && !response_valid;

for (genvar i = 1; i <= NUM_PIPE_STAGES; i++) begin : gen_request_stage
    always_ff @(posedge bus_in.clk) begin
        request_valid[i] <= bus_in.rst_n && request_valid[i-1];
        if (!bus_in.rst_n)
            request[i] <= '0;
        else if (request_valid[i-1])
            request[i] <= request[i-1];
    end
end

assign bus_out.valid = request_valid[NUM_PIPE_STAGES];
assign {bus_out.addr, bus_out.wr_data, bus_out.wr_strobe} = request[NUM_PIPE_STAGES];

always_ff @(posedge bus_in.clk) begin
    if (!bus_in.rst_n) begin
        pending           <= 1'b0;
        bus_in.error      <= 1'b0;
        bus_in.wr_ack     <= 1'b0;
        bus_in.rd_data    <= '0;
        bus_in.rd_valid   <= 1'b0;
    end else begin
        bus_in.error    <= 1'b0;
        bus_in.wr_ack   <= 1'b0;
        bus_in.rd_valid <= 1'b0;

        // A zero-stage request can receive a combinational error on its issue edge.
        if ((pending || (NUM_PIPE_STAGES == 0 && bus_out.valid)) &&
            (bus_out.rd_valid || bus_out.wr_ack || bus_out.error)) begin
            pending         <= 1'b0;
            bus_in.error    <= bus_out.error;
            bus_in.wr_ack   <= bus_out.wr_ack;
            bus_in.rd_valid <= bus_out.rd_valid;
            bus_in.rd_data  <= bus_out.rd_data;
        end else if (request_valid[0]) begin
            pending <= 1'b1;
        end
    end
end

endmodule
