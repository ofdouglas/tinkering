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

typedef enum logic [1:0] {
    CACHE_REQUEST_IDLE,
    CACHE_REQUEST_SEND,
    CACHE_REQUEST_PENDING,
    CACHE_REQUEST_DONE
} cache_request_state_t;

cache_request_state_t cache_request_state_reg;

logic cache_enabled_reg;

logic register_access;

always_ff @(posedge bus.clk) begin
    logic invalidate_request;
    logic request_done_seen;

    if (!bus.rst_n) begin
        bus.rd_data       <= '0;
        bus.rd_valid      <= 1'b0;
        bus.wr_ack        <= 1'b0;
        bus.error         <= 1'b0;
        register_access   <= 1'b0;

        cache_request_state_reg <= CACHE_REQUEST_IDLE;
        cache_enabled_reg <= 1'b0;
        i_cache_enable    <= 1'b0;
        i_cache_invalidate_req <= 1'b0;

    end else begin
        bus.rd_data    <= '0;
        bus.rd_valid   <= 1'b0;
        bus.wr_ack     <= 1'b0;
        bus.error      <= 1'b0;

        i_cache_enable <= cache_enabled_reg;
        i_cache_invalidate_req <= (cache_request_state_reg == CACHE_REQUEST_SEND);

        request_done_seen = '0;
        invalidate_request = '0;

        if (!bus.valid) begin
            register_access <= 1'b0;

        end else if (bus.valid && !register_access) begin
            register_access <= 1'b1;

            if (|bus.wr_strobe) begin
                if ((bus.addr[5:2] == 4'd0) && (bus.wr_strobe[0])) begin
                    cache_enabled_reg <= bus.wr_data[2];
                    invalidate_request = bus.wr_data[0];
                    bus.wr_ack     <= 1'b1;
                end else begin
                    bus.error      <= 1'b1;
                end
            end

            if (~|bus.wr_strobe) begin
                if (bus.addr[5:2] == 4'd0) begin
                    bus.rd_data <= {29'b0, cache_enabled_reg,
                                            (cache_request_state_reg == CACHE_REQUEST_DONE),
                                            (cache_request_state_reg == CACHE_REQUEST_PENDING)};
                    request_done_seen = 1'b1;
                    bus.rd_valid   <= 1'b1;
                end else begin
                    bus.error      <= 1'b1;
                end
            end
        end

        case (cache_request_state_reg)
            CACHE_REQUEST_IDLE: begin
                if (invalidate_request) begin
                    cache_request_state_reg <= CACHE_REQUEST_SEND;
                end
            end
            CACHE_REQUEST_SEND: begin
                cache_request_state_reg <= CACHE_REQUEST_PENDING;
            end
            CACHE_REQUEST_PENDING: begin
                if (i_cache_invalidate_done) begin
                    cache_request_state_reg <= CACHE_REQUEST_DONE;
                end
            end
            CACHE_REQUEST_DONE: begin
                if (request_done_seen) begin
                    cache_request_state_reg <= CACHE_REQUEST_IDLE;
                end
            end
            default: cache_request_state_reg <= CACHE_REQUEST_IDLE;
        endcase
    end
end

endmodule
