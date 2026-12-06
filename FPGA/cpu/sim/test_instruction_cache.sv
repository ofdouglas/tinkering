`timescale 1ns / 1ps

module test_instruction_cache;

logic clk;
logic rst_n;
logic cpu_run_enabled;
logic cpu_run_finished;

logic invalidate_request;
logic cache_enable;
logic [31:2] cpu_fetch_addr, ext_fetch_addr_narrow;
logic cpu_fetch_redirect;
logic cpu_stall;
logic cpu_fetch_valid;
logic cpu_fetch_error;
logic [31:0] cpu_instruction;
logic [31:0] ext_fetch_addr;
logic ext_fetch_request;
logic ext_fetch_valid;
logic ext_fetch_error;
logic [31:0] ext_instruction;

assign ext_fetch_addr_narrow = ext_fetch_addr[31:2];

int unsigned cur_addr_index;

int unsigned instruction_results [$];

instruction_cache #(
    .WORD_SIZE_BYTES(4),
    .CACHE_LINE_SIZE_WORDS(8),
    .CACHE_NUM_SETS(64),
    .CACHE_NUM_WAYS(2)
) dut (
    .clk(clk),
    .rst_n(rst_n),
    .invalidate_request(invalidate_request),
    .cache_enable(cache_enable),
    .cpu_fetch_addr(cpu_fetch_addr),
    .cpu_fetch_redirect(cpu_fetch_redirect),
    .cpu_stall(cpu_stall),
    .cpu_fetch_valid(cpu_fetch_valid),
    .cpu_fetch_error(cpu_fetch_error),
    .cpu_instruction(cpu_instruction),
    .ext_fetch_addr(ext_fetch_addr),
    .ext_fetch_request(ext_fetch_request),
    .ext_fetch_valid(ext_fetch_valid),
    .ext_fetch_error(ext_fetch_error),
    .ext_instruction(ext_instruction)
);

localparam int NUM_FETCH_ADDRESSES = 56;
localparam int MAX_REQUESTED_ADDRESS = 38;
localparam int PREFETCH_ADDRESS_TOLERANCE = 32;
localparam int MAX_ALLOWED_READ_ADDRESS = MAX_REQUESTED_ADDRESS + PREFETCH_ADDRESS_TOLERANCE;

function automatic logic should_cpu_stall();
//    int unsigned x;
//    x = $urandom();
//    return (x % 5) == 0;
    
    return 0;
endfunction

function automatic int unsigned data_from_address(int unsigned address);
    return address | (15 << 27); 
endfunction

int unsigned fetch_address_table [NUM_FETCH_ADDRESSES] = '{
    0, 1, 2, 3, 4, 5, 6, 7,
    4, 5, 6, 7, 4, 5, 6, 7,
    4, 5, 6, 7, 8, 9, 10, 11,
    15, 16, 17, 18, 19, 20, 21, 24,
    25, 26, 27, 28, 29, 30, 31, 32,
    31, 32, 33, 34, 35, 36, 37, 38,
    38, 38, 38, 38, 38, 38, 38, 38
};

function automatic logic does_cpu_address_jump(int unsigned table_index);
    int delta;
    
    if ((table_index < 0) || (table_index > NUM_FETCH_ADDRESSES)) begin
        return '0;
    end

    delta = fetch_address_table[table_index + 1] - fetch_address_table[table_index];
    
    return (delta != 0) && (delta != 1);
endfunction

initial begin
    int unsigned index, expected_value;

    clk = 0;
    rst_n = 0;
    cpu_run_enabled = 0;
    invalidate_request = 0;
    cache_enable = 0;

//    #10 invalidate_request = 1;
//    #10 invalidate_request = 0;
//    repeat (70) @(posedge clk);
    
    cache_enable = 1;
    cpu_run_enabled = 1;

    #10 rst_n = 1;

    wait (cpu_run_finished);

    instruction_results.pop_front();

    index = 0;
    foreach (instruction_results[i]) begin
        expected_value = data_from_address(fetch_address_table[index]);

        if (instruction_results[i] != expected_value) begin
            $error("Index %0d: got %0X, expected %0X", 
                    i, instruction_results[i], expected_value);
        end

        index++;
    end
    
    $finish;
end

always #5 clk = ~clk;


always_ff @(posedge clk) begin
    int unsigned delta;
    
    if (!rst_n) begin
        cur_addr_index     <= 0;
        cpu_fetch_addr     <= '0;
        cpu_stall          <= '0;
        cpu_fetch_redirect <= '1;
        cpu_run_finished   <= '0;

    end else if (cpu_run_enabled && (cur_addr_index < NUM_FETCH_ADDRESSES)) begin
        cpu_stall <= 1'b0;
    
        if (should_cpu_stall()) begin
            cpu_stall <= 1'b1;
            
        end else if (cpu_fetch_valid) begin
            cpu_fetch_addr     <= 30'(fetch_address_table[cur_addr_index + 1]);
            cpu_fetch_redirect <= does_cpu_address_jump(cur_addr_index);
            cur_addr_index     <= cur_addr_index + 1;

            instruction_results.push_back(int'(cpu_instruction));
        end
    end else if (cpu_run_enabled) begin
        cpu_run_finished <= 1'b1;
    end
end

// Serve bus read requests to the cache controller
always_ff @(posedge clk) begin
    int unsigned  address;
    address = int'(ext_fetch_addr_narrow);

    if (!rst_n) begin
        ext_fetch_valid <= '0;
        ext_fetch_error <= '0;
        ext_instruction <= '0;
    end else begin
        ext_fetch_valid <= '0;
        ext_fetch_error <= '0;

        if (ext_fetch_request) begin
            if (address > MAX_ALLOWED_READ_ADDRESS) begin
                ext_instruction <= '0;
                ext_fetch_error <= 1'b1;
            end else begin
                ext_fetch_valid <= 1'b1;
                ext_instruction <= 32'(data_from_address(address));
            end
        end
    end
end


endmodule