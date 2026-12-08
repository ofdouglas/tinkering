module system_config (
    bus_slave_interface.slave bus,

    output logic i_cache_enable,
    output logic i_cache_invalidate_req,
    input  logic i_cache_invalidate_done
);

/* System Control register map (word addresses). Registers are {MSB ... LSB}
    base [0] = I-Cache Config: {
        29'bx | 1'b cache_enable | 1'b invalidate_done | 1'b invalidate_req/busy}  R/W

    TODO: not implemented yet
    base [1] = I-Cache Num Hits:   {32'b num_cache_hits }                           RO
    base [2] = I-Cache Num Misses: {32'b num_cache_misses }                         RO   
*/

logic iccfg_cache_enable_reg;

// Pipeline registers
logic icache_inv_done_reg [2];
logic icache_inv_req_reg;
logic icache_enable_reg;

logic register_access;

always_ff @(posedge bus.clk) begin
    if (!bus.rst_n) begin
        bus.rd_data       <= '0;
        bus.rd_valid      <= 1'b0;
        bus.wr_ack        <= 1'b0;
        bus.error         <= 1'b0;
        icache_inv_done_reg[0] <= 1'b0;
        icache_inv_done_reg[1] <= 1'b0;
        icache_inv_req_reg <= 1'b0;
        icache_enable_reg <= 1'b0;
        i_cache_enable <= 1'b0;
        i_cache_invalidate_req <= 1'b0;
    end else begin
        bus.rd_data    <= '0;
        bus.rd_valid   <= 1'b0;
        bus.wr_ack     <= 1'b0;
        bus.error      <= 1'b0;

        // I/O pipeline registers
        icache_inv_done_reg[1] <= i_cache_invalidate_done;
        icache_inv_done_reg[0] <= icache_inv_done_reg[1];
        i_cache_enable <= icache_enable_reg;
        i_cache_invalidate_req <= icache_inv_req_reg;

        if (!bus.valid) begin
            register_access <= 1'b0;

        end else if (bus.valid && !register_access) begin
            register_access <= 1'b1;

            if (|bus.wr_strobe) begin
                if ((bus.addr[5:2] == 4'd0) && (bus.wr_strobe[0])) begin
                    iccfg_cache_enable_reg <= bus.wr_data[2];

                end else begin
                    bus.error      <= 1'b1;
                end
            end

            if (~|bus.wr_strobe) begin
                if (bus.addr[5:2] == 4'd0) begin
                    bus.rd_data <= {29'b0, iccfg_cache_enable_reg, icache_inv_done_reg[0], icache_inv_req_reg};

                end else begin
                    bus.error      <= 1'b1;
                end
            end
        end

        if (icache_inv_done_reg[0]) begin
            icache_inv_req_reg <= 1'b0;
        end
    end
end

endmodule
