module instruction_cache #(
    parameter int WORD_SIZE_BYTES = 4,
    parameter int CACHE_LINE_SIZE_WORDS = 8,
    parameter int CACHE_NUM_SETS = 64
) (
    input  logic                clk,
    input  logic                rst_n,

    // CPU interface
    input  logic                invalidate_request,
    input  logic                cache_enable,
    input  logic [31 : 2]       cpu_fetch_addr,
    input  logic                cpu_fetch_redirect,
    input  logic                cpu_stall,
    output logic                cpu_fetch_valid,
    output logic                cpu_fetch_error,
    output logic [31 : 0]       cpu_instruction,

    // Memory interface
    output logic [31 : 0]       ext_fetch_addr,
    output logic                ext_fetch_request,
    input  logic                ext_fetch_valid,
    input  logic                ext_fetch_error,
    input  logic [31 : 0]       ext_instruction
);

// Hardcoded for now. TODO: support W != 2 ways
localparam int CACHE_NUM_WAYS = 2;

///////////////////////////////////////////////////////////////////////////////
// Prefetch Definitions
///////////////////////////////////////////////////////////////////////////////
localparam int BUS_REQ_QUEUE_DEPTH = 8;
localparam int READY_INSTR_QUEUE_DEPTH = 8;
localparam int MAX_NUM_PENDING_INSTRUCTIONS = 8;
localparam int PREFETCH_EPOCH_MAX = 7;
localparam int PREFETCH_EPOCH_BITS = $clog2(PREFETCH_EPOCH_MAX);
localparam int ADDR_MSB = 31;
localparam int ADDR_LSB = 2;
localparam int ADDR_BITS = ADDR_MSB - ADDR_LSB + 1;

typedef logic [PREFETCH_EPOCH_BITS - 1 : 0] epoch_t;
typedef logic [ADDR_MSB         : ADDR_LSB] cpu_address_t;
typedef logic [31:0] instruction_t;

typedef enum logic [1:0] {
    REDIRECT_STATE_IDLE    = 2'd0,
    REDIRECT_STATE_REQUEST = 2'd1,
    REDIRECT_STATE_PENDING = 2'd2,
    REDIRECT_STATE_FINISH  = 2'd3
} redirect_state_e;

typedef enum logic {
    CACHE_INHIBIT = 1'd0,
    CACHEABLE     = 1'd1
} cacheable_e;

typedef struct packed {
    epoch_t       fetch_epoch;
    cpu_address_t word_address;
    cacheable_e   cacheable;
} fetch_request_t;

typedef struct packed {
    epoch_t       fetch_epoch;
    cpu_address_t word_address;
    instruction_t instruction;
} ready_instruction_t;

localparam int BUS_REQ_BITS = $bits(fetch_request_t);
localparam int READY_INSTR_BITS = $bits(ready_instruction_t);

function automatic logic [31:0] to_full_address(cpu_address_t addr);
    return {addr, 2'b00};
endfunction


///////////////////////////////////////////////////////////////////////////////
// Cache Definitions
///////////////////////////////////////////////////////////////////////////////
localparam int CACHE_NUM_WORDS  = CACHE_NUM_SETS * CACHE_LINE_SIZE_WORDS;
localparam int WORD_INDEX_BITS  = $clog2(CACHE_NUM_WORDS);
localparam int SET_INDEX_BITS   = $clog2(CACHE_NUM_SETS);
localparam int WAY_INDEX_BITS   = $clog2(CACHE_NUM_WAYS);
localparam int LINE_INDEX_BITS  = $clog2(CACHE_LINE_SIZE_WORDS);
localparam int BYTE_INDEX_BITS  = $clog2(WORD_SIZE_BYTES);
localparam int ADDRESS_TAG_BITS = 32 - (SET_INDEX_BITS + LINE_INDEX_BITS + BYTE_INDEX_BITS);
localparam int FILL_COUNT_BITS  = LINE_INDEX_BITS + 1;

typedef logic [WORD_INDEX_BITS  - 1 : 0]  word_index_t;
typedef logic [ADDRESS_TAG_BITS - 1 : 0]  addr_tag_t;
typedef logic [SET_INDEX_BITS   - 1 : 0]  set_index_t;
typedef logic [LINE_INDEX_BITS  - 1 : 0]  line_index_t;
typedef logic [FILL_COUNT_BITS  - 1 : 0]  fill_counter_t;
typedef logic [BYTE_INDEX_BITS  - 1 : 0]  byte_index_t;
typedef logic [WAY_INDEX_BITS   - 1 : 0]  way_idx_t;
// typedef logic [CACHE_LINE_SIZE_WORDS - 1 : 0] word_valid_flags_t;

typedef enum logic [2:0] {
    FETCH_STATE_NORMAL        = 3'd0,
    FETCH_STATE_FILL_CONTINUE = 3'd1,
    FETCH_STATE_FILL_FINISH   = 3'd2,
    FETCH_STATE_FILL_COOLDOWN = 3'd3,
    FETCH_STATE_INVALIDATE_0  = 3'd4,
    FETCH_STATE_INVALIDATE_1  = 3'd5,
    FETCH_STATE_RSVD6         = 3'd6,
    FETCH_STATE_RSVD7         = 3'd7
} fetch_state_e;

typedef struct packed {
    addr_tag_t    tag_bits;
    set_index_t   set_index;
    line_index_t  line_index;
    byte_index_t  byte_index;
} cache_address_t;

typedef struct packed {
    set_index_t   set_index;
    line_index_t  line_index;
} cache_word_address_t;

typedef struct {
    addr_tag_t  addr_tag;
    logic       valid;
} set_tags_t;

function automatic cache_word_address_t extract_word_address(cache_address_t full_address);
    return {full_address.set_index, full_address.line_index};
endfunction

function automatic addr_tag_t extract_tag_bits(cache_address_t full_address);
    return full_address.tag_bits;
endfunction

function automatic cpu_address_t increment_modulo_line_size(cpu_address_t addr);
    cpu_address_t lower_bits, upper_bits, mask_bits;
    mask_bits  = {'0, CACHE_LINE_SIZE_WORDS'('1)};
    lower_bits = addr & mask_bits;
    upper_bits = addr & ~mask_bits;
    lower_bits = (lower_bits + cpu_address_t'(1)) & mask_bits;
    return upper_bits | lower_bits;
endfunction

function automatic cpu_address_t increment(cpu_address_t addr);
    return addr + cpu_address_t'(1);
endfunction


///////////////////////////////////////////////////////////////////////////////
// Uncached (Prefetch) Read Datapath
///////////////////////////////////////////////////////////////////////////////
ready_instruction_t queue_read_reg;
logic         queue_read_valid_reg;

// Queue of ready_instruction_t read from the bus.
ready_instruction_t instruction_queue_data_in, instruction_queue_data_out;
logic instruction_queue_enqueue, instruction_queue_dequeue;
logic instruction_queue_in_ready, instruction_queue_out_valid;
logic [instruction_queue.NUM_ITEMS_BITS-1:0] instruction_queue_num_items;
queue #(
    .WIDTH(READY_INSTR_BITS),
    .DEPTH(READY_INSTR_QUEUE_DEPTH)
) instruction_queue (
    .clk(clk),
    .rst_n(rst_n),
    .in_data(instruction_queue_data_in),
    .in_valid(instruction_queue_enqueue),
    .in_ready(instruction_queue_in_ready),
    .out_data(instruction_queue_data_out),
    .out_valid(instruction_queue_out_valid),
    .out_strobe(instruction_queue_dequeue),
    .out_num_items (instruction_queue_num_items)
);


///////////////////////////////////////////////////////////////////////////////
// Cache Read Datapath
///////////////////////////////////////////////////////////////////////////////
(* ram_style = "block" *)
instruction_t cache_memory[CACHE_NUM_WORDS][CACHE_NUM_WAYS];

(* ram_style = "distributed" *)
set_tags_t  cache_tags[CACHE_NUM_SETS][CACHE_NUM_WAYS];// = '{default: '{default: '0}};

(* ram_style = "distributed" *)
way_idx_t   cache_lru_info[CACHE_NUM_SETS];

// Cache state
logic cache_enabled_reg;

// Cache read registers
instruction_t cache_read_reg;
logic         cache_hit_reg, cache_miss_reg, is_cacheable_reg;
set_index_t   set_index_reg;
way_idx_t     lru_way_index_reg;
way_idx_t     new_victim_way_idx_reg;


///////////////////////////////////////////////////////////////////////////////
// Cache Read and Eviction Logic
///////////////////////////////////////////////////////////////////////////////
cache_address_t cache_read_addr;
logic           is_cacheable, cache_hit, cache_miss;
way_idx_t       way_hit_idx, lru_way_idx, victim_way_idx;

// TODO: resolve loop from fetch valid -> cpu address -> cacheable -> fetch valid
assign is_cacheable = cache_enabled_reg; // TODO: proper implementation

always_comb begin
    set_tags_t      active_set;
    cache_read_addr = cache_address_t'(to_full_address(cpu_fetch_addr));
    cache_hit      = '0;
    way_hit_idx    = '0;

    victim_way_idx = cache_lru_info[cache_read_addr.set_index];

    for (int i = 0; i < CACHE_NUM_WAYS; i++) begin
        active_set   = cache_tags[cache_read_addr.set_index][i];
        lru_way_idx  = cache_lru_info[cache_read_addr.set_index];

        if (active_set.valid && (active_set.addr_tag == cache_read_addr.tag_bits)) begin
            way_hit_idx = WAY_INDEX_BITS'(i);
            lru_way_idx = ~way_hit_idx;
            cache_hit   = 1'b1;

        end else if (!active_set.valid) begin
            victim_way_idx = way_idx_t'(i);
        end
    end

    cache_miss = is_cacheable && cache_enabled_reg && !cache_hit;
end


///////////////////////////////////////////////////////////////////////////////
// Prefetch Queue Read Logic
///////////////////////////////////////////////////////////////////////////////
logic read_epoch_match, read_addr_match;
logic queue_buf_ready, queue_buf_consumed;
logic queue_dequeue, queue_drop;
logic cpu_fetch_redirect_reg, new_redirect;
redirect_state_e redirect_state_reg;
epoch_t fetch_epoch_reg;

// A corrected prediction can arrive before the previous target returns.
// A redirect held high through a fetch is still a single request.
assign new_redirect = !is_cacheable && cpu_fetch_redirect &&
                      (!cpu_fetch_redirect_reg || redirect_state_reg == REDIRECT_STATE_IDLE);

assign read_epoch_match = instruction_queue_data_out.fetch_epoch == fetch_epoch_reg;
assign read_addr_match  = instruction_queue_data_out.word_address == cpu_fetch_addr;
assign queue_buf_consumed = queue_read_valid_reg && !is_cacheable_reg && !cpu_stall;
assign queue_buf_ready  = !queue_read_valid_reg || queue_buf_consumed;
assign queue_drop       = instruction_queue_out_valid && !is_cacheable && !read_epoch_match;
assign queue_dequeue    = instruction_queue_out_valid 
                        && !is_cacheable && !new_redirect
                        && read_addr_match 
                        && read_epoch_match 
                        && queue_buf_ready;

assign instruction_queue_dequeue = queue_dequeue || queue_drop;

always_ff @(posedge clk) begin
    if (!rst_n) begin
        cache_enabled_reg <= '0;
        is_cacheable_reg <= '0;
        cache_hit_reg    <= '0;
        cache_miss_reg   <= '0;        
        queue_read_valid_reg <= '0;
        cpu_fetch_redirect_reg <= 1'b0;
        lru_way_index_reg <= '0;
        cache_read_reg <= '0;
        queue_read_reg <= '0;
    end else begin
        cache_enabled_reg <= cache_enable;
        is_cacheable_reg  <= is_cacheable;

        // Cache Read
        if (cache_enabled_reg) begin
            cache_read_reg   <= cache_memory[extract_word_address(cache_read_addr)][way_hit_idx];
            cache_hit_reg    <= cache_hit;
            cache_miss_reg   <= cache_miss;

            if (cache_miss && !cache_miss_reg) begin
                new_victim_way_idx_reg <= victim_way_idx;
            end

            lru_way_index_reg <= lru_way_idx;
            set_index_reg     <= cache_read_addr.set_index;

            if (cache_hit_reg) begin
                cache_lru_info[set_index_reg] <= lru_way_index_reg;
            end
        end

        // Prefetch Queue
        cpu_fetch_redirect_reg <= cpu_fetch_redirect;
        if (new_redirect || queue_buf_ready) begin
            queue_read_valid_reg <= queue_dequeue;
        end

        if (queue_dequeue) begin
            queue_read_reg <= instruction_queue_data_out;
        end
    end
end


///////////////////////////////////////////////////////////////////////////////
// Combined Read Logic
///////////////////////////////////////////////////////////////////////////////
logic cache_available, queue_available;

assign cache_available = is_cacheable_reg && cache_hit_reg;
assign queue_available = !is_cacheable_reg && queue_read_valid_reg && !new_redirect;

assign cpu_fetch_valid = cache_available || queue_available;
assign cpu_instruction = cache_available ? cache_read_reg : queue_read_reg.instruction;

///////////////////////////////////////////////////////////////////////////////
// Bus Read Datapath
///////////////////////////////////////////////////////////////////////////////
cpu_address_t bus_addr_reg;
instruction_t bus_data_reg;
logic bus_req_valid_reg;
logic bus_data_valid_reg;

// Queue of address_request_t that are in the bus read pipeline.
fetch_request_t address_queue_data_in, address_queue_data_out;
logic address_queue_enqueue, address_queue_dequeue;
logic address_queue_in_ready, address_queue_out_valid;

queue #(
    .WIDTH(BUS_REQ_BITS),
    .DEPTH(BUS_REQ_QUEUE_DEPTH)
) pending_address_queue (
    .clk(clk),
    .rst_n(rst_n),
    .in_data(address_queue_data_in),
    .in_valid(address_queue_enqueue),
    .in_ready(address_queue_in_ready),
    .out_data(address_queue_data_out),
    .out_valid(address_queue_out_valid),
    .out_strobe(address_queue_dequeue),
    .out_num_items ()
);

// TBD
assign cpu_fetch_error   = ext_fetch_error;
assign ext_fetch_request = bus_req_valid_reg;
assign ext_fetch_addr    = to_full_address(bus_addr_reg);


///////////////////////////////////////////////////////////////////////////////
// Prefetch / Cache Fill / Cache Invalidate FSM
//
// TODO: optimize out unnecessary register bits (especially addresses)
///////////////////////////////////////////////////////////////////////////////
fetch_state_e    fetch_state_reg;
addr_tag_t     fill_addr_tag_reg;
way_idx_t      latched_victim_way_idx_reg;
cpu_address_t  cpu_fetch_addr_reg;  // Registered cpu_fetch_address
cpu_address_t  next_read_addr_reg;  // Next address to read from the bus for prefetch or linefill
cpu_address_t  next_fill_addr_reg;  // Next address to write cache fill data into
fill_counter_t num_reqs_to_send_reg;
fill_counter_t num_words_filled_reg;
fill_counter_t num_reqs_active_reg;
logic          invalidate_request_reg;
set_index_t    invalidate_set_idx_reg;
set_index_t    linefill_set_idx_reg;

logic fetch_available, prefetch_available;
logic cache_fill_start, redirect_start, prefetch_continue, cache_fill_continue;

always_comb begin
    fetch_available    = (num_reqs_active_reg  + instruction_queue_num_items) < fill_counter_t'(MAX_NUM_PENDING_INSTRUCTIONS);
    prefetch_available = fetch_available && instruction_queue_in_ready;

    cache_fill_start    = fetch_available && (fetch_state_reg == FETCH_STATE_NORMAL) && cache_miss_reg;
    redirect_start      = prefetch_available && (fetch_state_reg == FETCH_STATE_NORMAL)
                        && !new_redirect && (redirect_state_reg == REDIRECT_STATE_REQUEST);
    prefetch_continue   = prefetch_available && (fetch_state_reg == FETCH_STATE_NORMAL)
                        && !is_cacheable && !new_redirect;
    cache_fill_continue = fetch_available && (fetch_state_reg == FETCH_STATE_FILL_CONTINUE);

    address_queue_enqueue = fetch_available && (cache_fill_start || redirect_start || prefetch_continue || cache_fill_continue);

    address_queue_dequeue = bus_data_valid_reg && address_queue_out_valid &&
                           (instruction_queue_in_ready || (address_queue_data_out.cacheable == CACHEABLE));

    if (cache_fill_start) begin
        address_queue_data_in = fetch_request_t'{fetch_epoch_reg, cpu_fetch_addr_reg, CACHEABLE};

    end else if (redirect_start) begin
        address_queue_data_in = fetch_request_t'{fetch_epoch_reg, cpu_fetch_addr, CACHE_INHIBIT};

    end else if (prefetch_continue) begin
        address_queue_data_in = fetch_request_t'{fetch_epoch_reg, next_read_addr_reg, CACHE_INHIBIT};

    end else if (cache_fill_continue) begin
        address_queue_data_in = fetch_request_t'{fetch_epoch_reg, next_read_addr_reg, CACHEABLE};

    end else begin
        address_queue_data_in = 'x;
    end

    // TODO: this gets out of sync some how
    instruction_queue_data_in = '{
        fetch_epoch: address_queue_data_out.fetch_epoch,
        word_address: address_queue_data_out.word_address, 
        instruction: bus_data_reg};

    instruction_queue_enqueue = address_queue_dequeue && (address_queue_data_out.cacheable == CACHE_INHIBIT);
end

always_ff @(posedge clk) begin
    cache_word_address_t word_address;
    cache_address_t cache_addr;
    set_index_t set_index;

    if (!rst_n) begin
        fetch_state_reg <= FETCH_STATE_NORMAL;
        redirect_state_reg <= REDIRECT_STATE_IDLE;
        bus_req_valid_reg <= '0;
        fetch_epoch_reg <= '0;
        num_reqs_active_reg <= '0;
        invalidate_request_reg <= '0;
        invalidate_set_idx_reg <= '0;

    end else begin
        bus_data_valid_reg <= ext_fetch_valid;
        bus_data_reg <= ext_instruction;

        bus_req_valid_reg <= address_queue_enqueue;

        invalidate_request_reg <= invalidate_request;
        cpu_fetch_addr_reg <= cpu_fetch_addr;

        if (address_queue_enqueue != address_queue_dequeue) begin
            num_reqs_active_reg <= num_reqs_active_reg + 
                (address_queue_dequeue ? fill_counter_t'(-1) : fill_counter_t'(1));
        end

        // Prefetch + Cache Line Fill + Cache Invalidate FSM
        unique case (fetch_state_reg)
            FETCH_STATE_NORMAL: begin
                if (invalidate_request_reg) begin
                    fetch_state_reg    <= FETCH_STATE_INVALIDATE_0;
                    next_fill_addr_reg <= '0;
                    invalidate_set_idx_reg <= '0;

                end else if (cache_fill_start) begin
                    fetch_state_reg    <= FETCH_STATE_FILL_CONTINUE;
                    bus_addr_reg       <= cpu_fetch_addr_reg;
                    next_fill_addr_reg <= cpu_fetch_addr_reg;
                    next_read_addr_reg <= increment_modulo_line_size(cpu_fetch_addr_reg);
                    num_reqs_to_send_reg <= fill_counter_t'(CACHE_LINE_SIZE_WORDS - 1);
                    num_words_filled_reg <= '0;
                    fill_addr_tag_reg  <= extract_tag_bits(to_full_address(cpu_fetch_addr_reg));
                    latched_victim_way_idx_reg <= new_victim_way_idx_reg;

                    cache_addr = cache_address_t'(to_full_address(cpu_fetch_addr_reg));
                    linefill_set_idx_reg <= cache_addr.set_index;

                    cache_tags[cache_addr.set_index][new_victim_way_idx_reg] <= '{addr_tag: '0, valid: '0};

                end else if (redirect_start) begin
                    bus_addr_reg       <= cpu_fetch_addr;
                    next_read_addr_reg <= increment(cpu_fetch_addr);

                end else if (prefetch_continue) begin
                    bus_addr_reg       <= next_read_addr_reg;
                    next_read_addr_reg <= increment(next_read_addr_reg);
                end
            end
            FETCH_STATE_FILL_CONTINUE: begin
                if (cache_fill_continue) begin
                    bus_addr_reg <= next_read_addr_reg;
                    next_read_addr_reg <= increment_modulo_line_size(next_read_addr_reg);
                    num_reqs_to_send_reg <= num_reqs_to_send_reg - fill_counter_t'(1);

                    if (num_reqs_to_send_reg == fill_counter_t'(1)) begin
                        fetch_state_reg <= FETCH_STATE_FILL_FINISH;
                    end
                end
            end
            FETCH_STATE_FILL_FINISH: begin
                if (num_words_filled_reg == fill_counter_t'(CACHE_LINE_SIZE_WORDS)) begin
                    fetch_state_reg <= FETCH_STATE_FILL_COOLDOWN;
                    cache_tags[linefill_set_idx_reg][latched_victim_way_idx_reg] <= '{addr_tag: fill_addr_tag_reg, valid: '1};
                end
            end
            FETCH_STATE_FILL_COOLDOWN: begin
                fetch_state_reg <= FETCH_STATE_NORMAL;
            end
            FETCH_STATE_INVALIDATE_0: begin
                cache_addr = cache_address_t'(to_full_address(cpu_fetch_addr_reg));
                set_index <= cache_addr.set_index;

                cache_tags[set_index][way_idx_t'(0)] <= '{addr_tag: '0, valid: '0};
                fetch_state_reg <= FETCH_STATE_INVALIDATE_1;
            end
            FETCH_STATE_INVALIDATE_1: begin
                cache_addr = cache_address_t'(to_full_address(cpu_fetch_addr_reg));
                set_index <= cache_addr.set_index;

                cache_tags[set_index][way_idx_t'(1)] <= '{addr_tag: '0, valid: '0};
                fetch_state_reg <= FETCH_STATE_INVALIDATE_0;

                next_fill_addr_reg     <= increment(next_fill_addr_reg);
                invalidate_set_idx_reg <= invalidate_set_idx_reg + set_index_t'(1);

                if (invalidate_set_idx_reg == set_index_t'('1)) begin
                    fetch_state_reg <= FETCH_STATE_NORMAL;
                end
            end
            FETCH_STATE_RSVD6, FETCH_STATE_RSVD7: begin
                fetch_state_reg <= FETCH_STATE_NORMAL; // Should not get here
            end
        endcase

        // Write Received Instructions to Cache
        if (cache_enabled_reg && address_queue_dequeue && (address_queue_data_out.cacheable == CACHEABLE)) begin
            word_address = extract_word_address(to_full_address(next_fill_addr_reg));

            cache_memory[word_address][latched_victim_way_idx_reg] <= bus_data_reg;
            num_words_filled_reg <= num_words_filled_reg + fill_counter_t'(1);
            next_fill_addr_reg <= increment_modulo_line_size(next_fill_addr_reg);
        end

        // Prefetch Redirect FSM
        if (new_redirect) begin
            fetch_epoch_reg <= fetch_epoch_reg + epoch_t'(1);
            redirect_state_reg <= REDIRECT_STATE_REQUEST;
        end else unique case (redirect_state_reg)
            REDIRECT_STATE_IDLE: ;
            REDIRECT_STATE_REQUEST: begin
                if (redirect_start) begin
                    redirect_state_reg <= REDIRECT_STATE_PENDING;
                end
            end
            REDIRECT_STATE_PENDING: begin
                if (queue_buf_consumed && (fetch_epoch_reg == queue_read_reg.fetch_epoch)) begin 
                    redirect_state_reg <= REDIRECT_STATE_FINISH;
                end
            end
            REDIRECT_STATE_FINISH: begin
                redirect_state_reg <= REDIRECT_STATE_IDLE;
            end
        endcase
    end
end

endmodule
