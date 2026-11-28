module bus_adapter #(
    parameter int ADDR_MSB = 23
) (
    bus_slave_interface.slave  bus_in,
    bus_slave_interface.master bus_out
);

always_ff @(posedge bus_in.clk) begin
    if (!bus_in.rst_n) begin
        bus_out.valid     <= '0;
        bus_out.addr      <= '0;
        bus_out.wr_data   <= '0;
        bus_out.wr_strobe <= '0;
    end else begin
        bus_out.valid     <= bus_in.valid;
        bus_out.addr      <= bus_in.addr;
        bus_out.wr_data   <= bus_in.wr_data;
        bus_out.wr_strobe <= bus_in.wr_strobe;
    end
end

always_ff @(posedge bus_in.clk) begin
    if (!bus_in.rst_n) begin
        bus_in.error    <= '0;
        bus_in.wr_ack   <= '0;
        bus_in.rd_data  <= '0;
        bus_in.rd_valid <= '0;
    end else begin
        bus_in.error    <= bus_out.error;
        bus_in.wr_ack   <= bus_out.wr_ack;
        bus_in.rd_data  <= bus_out.rd_data;
        bus_in.rd_valid <= bus_out.rd_valid;
    end
end

endmodule
