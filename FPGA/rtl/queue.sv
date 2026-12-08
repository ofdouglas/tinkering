module queue #(
    // User interface
    parameter int WIDTH = 8, 
    parameter int DEPTH = 4,
    // Internal use
    parameter int MAX_INDEX = DEPTH-1,
    parameter int INDEX_BITS = DEPTH > 1 ? $clog2(DEPTH) : 1,
    parameter int NUM_ITEMS_BITS = DEPTH > 1 ? $clog2(DEPTH+1) : 1
) (
    input  logic clk,
    input  logic rst_n,

    // Input port
    input  logic [WIDTH-1:0] in_data,
    input  logic in_valid,
    output logic in_ready,

    // Output port
    output logic [WIDTH-1:0] out_data,
    output logic out_valid,
    input  logic out_strobe,
    output logic [NUM_ITEMS_BITS-1:0] out_num_items
);

/******************************************************************************
 * Registers
 *****************************************************************************/

// Queue storage
logic [WIDTH-1:0] array [DEPTH];



// Next index to write to or read from
logic [INDEX_BITS-1:0] write_index, read_index;

// Register tracking current number of items
logic [NUM_ITEMS_BITS-1:0] num_items_reg;

/******************************************************************************
 * Logic
 *****************************************************************************/

logic push, pop;
assign in_ready  = num_items_reg < DEPTH;
assign out_valid = num_items_reg != 0;
assign push      = in_ready && in_valid;
assign pop       = out_strobe && out_valid;
assign out_data  = array[read_index];
assign out_num_items = num_items_reg;

function automatic logic [INDEX_BITS-1:0] increment_index(logic [INDEX_BITS-1:0] index);
    return (index == MAX_INDEX) ? '0 : (index + 1'b1);
endfunction

always_ff @(posedge clk) begin
    if (!rst_n) begin
        write_index <= '0;
        read_index  <= '0;
        num_items_reg   <= '0;
    end else begin
        if (pop) begin
            read_index <= increment_index(read_index);
        end

        if (push) begin
            array[write_index] <= in_data;
            write_index <= increment_index(write_index);
        end

        case ({push, pop})
            2'b10:   num_items_reg <= num_items_reg + 1'b1;
            2'b01:   num_items_reg <= num_items_reg - 1'b1;
            default: ; // Num items is unchanged
        endcase
    end
end

endmodule
