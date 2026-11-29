module bus_adapter #(
    parameter int ADDR_MSB = 23
) (
    bus_slave_interface.slave  bus_in,
    bus_slave_interface.master bus_out
);

// The CPU holds valid until it samples the registered response. Issue each
// access once, including adjacent accesses with no idle cycle between them.
logic pending;
logic response_valid;
assign response_valid = bus_in.rd_valid || bus_in.wr_ack || bus_in.error;

always_ff @(posedge bus_in.clk) begin
    if (!bus_in.rst_n) begin
        pending           <= 1'b0;
        bus_out.valid     <= 1'b0;
        bus_out.addr      <= '0;
        bus_out.wr_data   <= '0;
        bus_out.wr_strobe <= '0;
        bus_in.error      <= 1'b0;
        bus_in.wr_ack     <= 1'b0;
        bus_in.rd_data    <= '0;
        bus_in.rd_valid   <= 1'b0;
    end else begin
        bus_out.valid   <= 1'b0;
        bus_in.error    <= 1'b0;
        bus_in.wr_ack   <= 1'b0;
        bus_in.rd_valid <= 1'b0;

        if (pending) begin
            if (bus_out.rd_valid || bus_out.wr_ack || bus_out.error) begin
                pending         <= 1'b0;
                bus_in.error    <= bus_out.error;
                bus_in.wr_ack   <= bus_out.wr_ack;
                bus_in.rd_valid <= bus_out.rd_valid;
                bus_in.rd_data  <= bus_out.rd_data;
            end
        end else if (bus_in.valid && !response_valid) begin
            pending           <= 1'b1;
            bus_out.valid     <= 1'b1;
            bus_out.addr      <= bus_in.addr;
            bus_out.wr_data   <= bus_in.wr_data;
            bus_out.wr_strobe <= bus_in.wr_strobe;
        end
    end
end

endmodule
