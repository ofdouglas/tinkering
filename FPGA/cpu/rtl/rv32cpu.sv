import RiscV_32_Definitions::*;

module rv32cpu #(
    parameter logic [31:0] RESET_PC = 32'h0001_0000,
    parameter bit USE_BRAM_DECODER = 1'b1,
    parameter bit SAME_CYCLE_CSR_READ = 1'b1
) (
    input  logic                clk,
    input  logic                rst_n,

    input  logic [31 : 0]       instruction_fetch,
    output logic [31 : 2]       fetch_addr,
    output logic [31 : 2]       next_fetch_addr,
    input  logic                fetch_valid,

    // Exception signals
    input  logic                fetch_fault,
    input  logic                load_fault,
    input  logic                store_fault,
    input  logic                store_unaligned,  // TODO: unaligned for either load or store
    input  logic [15 : 0]       external_irqs, // SoC External Interrupts
    input  logic                mei_irq, // Machine External IRQ
    input  logic                mti_irq, // Machine Timer IRQ   

    // CPU -> Bus Request
    output logic                valid,
    output logic [ 3 : 0]       wr_strobe,
    output logic [31 : 0]       wr_data,
    output logic [31 : 2]       addr,

    // Bus -> CPU Response
    input  logic                rd_valid,
    input  logic [31 : 0]       rd_data,
    input  logic                wr_ack
);

`ifndef RTL_BUILD_ID
    `define RTL_BUILD_ID 32'h00000000
`endif

///////////////////////////////////////////////////////////////////////////////
// Core Registers, Special Registers, and Pipeline Registers
///////////////////////////////////////////////////////////////////////////////
logic [31:0]         x_register_file[31:0];

FetchStageRegs       fetch_regs;    // Pipeline Stage 1 result
DecodeStageRegs      decode_regs;   // Pipeline Stage 2 results
ExecuteStageRegs     execute_regs;  // Pipeline Stage 3 results
MemoryStageRegs      memory_regs;   // Pipeline Stage 4 result


///////////////////////////////////////////////////////////////////////////////
// Control Signals (Combinatorial)
///////////////////////////////////////////////////////////////////////////////
// NOP the ID instruction; decode it again next cycle. Pause IF.
logic decode_stall; // AKA pipeline bubble

// Discard IF and ID
logic branch_redirect_taken, branch_redirect_predicted, branch_redirect_mispredicted;
logic [31:0]  branch_pc, branch_pc_predicted;

// Pause everything
logic memory_stall;

// Resolved in MEM stage. Flushes IF/ID/EX.
logic exception_redirect;
logic exception_entry;
logic [31:0] exception_redirect_pc;

// Pipeline stage flush signals
logic flush_if_stage;
logic flush_id_stage;
logic flush_ex_stage;

// TODO (later optimization): some instructions are safe to retire after an interrupt is started.
// Ex: an ALU operation in EX doesn't need to be flushed when entering an interrupt.
assign flush_if_stage = exception_redirect || branch_redirect_taken || branch_redirect_predicted || branch_redirect_mispredicted;
assign flush_id_stage = exception_redirect || branch_redirect_taken || branch_redirect_mispredicted;
assign flush_ex_stage = exception_redirect;


///////////////////////////////////////////////////////////////////////////////
// Stage 1: Instruction Fetch
///////////////////////////////////////////////////////////////////////////////
logic [31:0] next_pc;

// Address generation
always_comb begin
    if (exception_redirect) begin
        next_pc = exception_redirect_pc;
    end else if (branch_redirect_taken) begin
        next_pc = branch_pc;
    end else if (branch_redirect_mispredicted) begin
        next_pc = decode_regs.current_pc + 32'd4;
    end else if (branch_redirect_predicted && !decode_stall) begin
        next_pc = branch_pc_predicted;
    end else begin
        next_pc = fetch_regs.current_pc + 32'd4;
    end

    fetch_addr = fetch_regs.current_pc[31:2];
    next_fetch_addr = next_pc[31:2];
end

always_ff @(posedge clk) begin
    logic is_valid, flush_needed;
    flush_needed = decode_stall || memory_stall || flush_if_stage;
    is_valid = fetch_valid && !flush_needed;

    if (!rst_n) begin
        fetch_regs.valid <= '0;
        fetch_regs.current_pc <= RESET_PC;
    end else if (memory_stall || (decode_stall && !flush_if_stage)) begin
        fetch_regs <= fetch_regs;
    end else begin
        fetch_regs.valid        <= is_valid;
        fetch_regs.unaligned_pc <= next_pc[1:0] != '0;
        fetch_regs.access_fault <= fetch_fault; // TODO: this and valid at the same time?
        fetch_regs.instruction  <= instruction_fetch;
        fetch_regs.fetch_pc     <= fetch_regs.current_pc;

        if (flush_if_stage || fetch_valid) begin
            fetch_regs.current_pc <= next_pc;
        end
    end
end


///////////////////////////////////////////////////////////////////////////////
// Stage 2: Decode
///////////////////////////////////////////////////////////////////////////////
// Datapath results
logic [31:0]  rs1_reg_mux, rs2_reg_mux, id_left_op, id_right_op, immediate_bits;
logic [31:0]  csr_read_value;
logic         csr_response_ready;
logic         rd_addr_invalid, wr_addr_invalid;

// Decoded control signals
logic [11:0]  csr_address;
logic [2:0]   funct_3;
logic [4:0]   rs1_reg_select, rs2_reg_select;

// Decoded control signals (rv32_decoder module)
AluControls        decoded_alu_ctrl, final_alu_ctrl;
branch_cmp_type_e  branch_cmp_type;    // Registered and used by EX
logic              is_branch_instr;
MemoryControls     mem_ctrl;
WritebackControls  wb_ctrl;
logic              csr_instruction;
logic              illegal_instruction;
logic              ecall_instruction;
logic              mret_instruction;
If_Id_Traps        if_id_traps;

// Control logic
logic              csr_read_stall; // Stall due to dependency on CSR read response
logic              csr_wb_stall; // Stall on repeated access to same CSR
logic              csr_read_addr_invalid;
logic              csr_stall; // Stall on reading CSR reg file
logic              load_use_stall;

rv32_special_regs #(.SAME_CYCLE_CSR_READ(SAME_CYCLE_CSR_READ)) csr_file(
    .clk(clk),
    .rst_n(rst_n),
    .rd_class_bits(csr_address[11:8]),
    .rd_offset_bits(csr_address[7:0]),
    .csr_read_value(csr_read_value),
    .read_enable(csr_instruction && (SAME_CYCLE_CSR_READ || !csr_response_ready)),
    .response_ready(csr_response_ready),
    .rd_addr_invalid(csr_read_addr_invalid),
    .wr_class_bits(execute_regs.wb_ctrl.csr_address[11:8]),
    .wr_offset_bits(execute_regs.wb_ctrl.csr_address[7:0]),
    .write_enable(execute_regs.valid && execute_regs.wb_ctrl.csr_writeback_en),
    .csr_write_value(execute_regs.exec_result),
    .wr_addr_invalid(wr_addr_invalid),
    .mti_irq(mti_irq),
    .mei_irq(mei_irq),
    .external_irqs(external_irqs),
    .traps(execute_regs.if_id_traps),
    .mem_fault(mem_fault),
    .mem_stall(memory_stall),
    .load_fault(load_fault),
    .store_unaligned(store_unaligned),
    .traps_valid(execute_regs.valid),
    .mepc(execute_regs.current_pc),
    .exception_redirect(exception_redirect),
    .exception_entry(exception_entry),
    .exception_redirect_pc(exception_redirect_pc)
);

rv32_decoder decode_logic(
    .instruction(fetch_regs.instruction),
    .immediate_bits(immediate_bits),
    .csr_address(csr_address),
    .alu_ctrl(decoded_alu_ctrl),
    .mem_ctrl(mem_ctrl),
    .wb_ctrl(wb_ctrl),
    .branch_cmp_type(branch_cmp_type),
    .is_branch_instr(is_branch_instr),
    .csr_instruction(csr_instruction),
    .illegal_instruction(illegal_instruction),
    .ecall_instruction(ecall_instruction),
    .mret_instruction(mret_instruction)
);

// Basic instruction decode and Register file Read
always_comb begin
    funct_3         = fetch_regs.instruction[14:12];
    rs1_reg_select  = fetch_regs.instruction[19:15];
    rs2_reg_select  = fetch_regs.instruction[24:20];

    if (rs1_reg_select == '0) begin
        rs1_reg_mux = '0;
    end else if (register_writeback_hazard(memory_regs.wb_ctrl, rs1_reg_select)) begin
        rs1_reg_mux = memory_regs.writeback_data;
    end else begin
        rs1_reg_mux = x_register_file[rs1_reg_select];
    end

    if (rs2_reg_select == '0) begin
        rs2_reg_mux = '0;
    end else if (register_writeback_hazard(memory_regs.wb_ctrl, rs2_reg_select)) begin
        rs2_reg_mux = memory_regs.writeback_data;
    end else begin
        rs2_reg_mux = x_register_file[rs2_reg_select];
    end
end

// Operand forwarding and control hazards
always_comb begin
    logic id_uses_rs1, id_uses_rs2;

    if_id_traps.fetch_access_fault    = fetch_regs.access_fault;
    if_id_traps.fetch_alignment_fault = fetch_regs.access_fault && fetch_regs.unaligned_pc;
    if_id_traps.illegal_instruction   = illegal_instruction;
    if_id_traps.mret_instruction      = mret_instruction;
    if_id_traps.ecall_instruction     = ecall_instruction;

    unique case (decoded_alu_ctrl.alu_left_src)
        ALU_LEFT_SRC_IMM:   id_left_op = immediate_bits;
        ALU_LEFT_SRC_PC:    id_left_op = fetch_regs.fetch_pc;
        ALU_LEFT_SRC_RS1:   id_left_op = rs1_reg_mux;
        ALU_LEFT_SRC_RSVD0: id_left_op = rs1_reg_mux;
    endcase

    unique case (decoded_alu_ctrl.alu_right_src)
        ALU_RIGHT_SRC_ZERO:  id_right_op = '0;
        ALU_RIGHT_SRC_IMM:   id_right_op = immediate_bits;
        ALU_RIGHT_SRC_CSR:   id_right_op = csr_read_value;
        ALU_RIGHT_SRC_RS2:   id_right_op = rs2_reg_mux;
    endcase

    // Potentially more expensive than it's worth -- csr_address is somewhat wide.
    // csr_wb_stall = csr_instruction && (
    //     csr_writeback_hazard(decode_regs.wb_ctrl, csr_address) || 
    //     csr_writeback_hazard(execute_regs.wb_ctrl, csr_address));

    csr_wb_stall = csr_instruction &&
        (decode_regs.wb_ctrl.csr_writeback_en || execute_regs.wb_ctrl.csr_writeback_en);

    csr_read_stall = csr_read_hazard(decode_regs.wb_ctrl, rs1_reg_select) || 
                     csr_read_hazard(execute_regs.wb_ctrl, rs1_reg_select);

    id_uses_rs1 = decoded_alu_ctrl.alu_left_src  == ALU_LEFT_SRC_RS1;
    id_uses_rs2 = (decoded_alu_ctrl.alu_right_src == ALU_RIGHT_SRC_RS2) || (mem_ctrl.write_enable);

    load_use_stall = decode_regs.mem_ctrl.read_enable && (
                     (id_uses_rs1 && register_writeback_hazard(decode_regs.wb_ctrl, rs1_reg_select)) || 
                     (id_uses_rs2 && register_writeback_hazard(decode_regs.wb_ctrl, rs2_reg_select)));

    final_alu_ctrl = decoded_alu_ctrl;

    if (final_alu_ctrl.alu_left_src  == ALU_LEFT_SRC_RS1) begin
        if (register_writeback_hazard(decode_regs.wb_ctrl, rs1_reg_select)) begin
            final_alu_ctrl.alu_left_mux = ALU_LEFT_MUX_FWD_EX;
        end else if (register_writeback_hazard(execute_regs.wb_ctrl, rs1_reg_select)) begin
            final_alu_ctrl.alu_left_mux = ALU_LEFT_MUX_FWD_MEM;
        end
    end

    if (final_alu_ctrl.alu_right_src == ALU_RIGHT_SRC_RS2) begin
        if (register_writeback_hazard(decode_regs.wb_ctrl, rs2_reg_select)) begin
            final_alu_ctrl.alu_right_mux     = ALU_RIGHT_MUX_FWD_EX;
        end else if (register_writeback_hazard(execute_regs.wb_ctrl, rs2_reg_select)) begin
            final_alu_ctrl.alu_right_mux     = ALU_RIGHT_MUX_FWD_MEM;
        end
    end

    if (final_alu_ctrl.pc_adder_src == PC_ADDER_SRC_DIRECT) begin
        if (register_writeback_hazard(decode_regs.wb_ctrl, rs1_reg_select)) begin
            final_alu_ctrl.pc_adder_src = PC_ADDER_SRC_FWD_EX;
        end else if (register_writeback_hazard(execute_regs.wb_ctrl, rs1_reg_select)) begin
            final_alu_ctrl.pc_adder_src = PC_ADDER_SRC_FWD_MEM;
        end
    end

    // Store is a special case: ALU gets RS1 + Immediate, and we forward RS2 to the LSU.
    if (mem_ctrl.write_enable) begin
        if (register_writeback_hazard(decode_regs.wb_ctrl, rs2_reg_select)) begin
            final_alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_FWD_EX;
        end else if (register_writeback_hazard(execute_regs.wb_ctrl, rs2_reg_select)) begin
            final_alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_FWD_MEM;
        end
    end

    csr_stall = wb_ctrl.csr_read && !csr_response_ready;
    decode_stall = load_use_stall || csr_wb_stall || csr_read_stall || csr_stall;
end

// Static branch predictor:
// - Backwards always predicted as taken
// - Forwards always predicted as not taken
always_comb begin
    logic [31:0] address_sum;
    logic branch_valid, branch_backwards;
    branch_backwards = fetch_regs.instruction[31]; // MSB of sign-extended immediate (branch displacement)
    branch_valid     = fetch_regs.valid && is_branch_instr;

    branch_redirect_predicted = branch_valid && branch_backwards;
    address_sum               = fetch_regs.fetch_pc + immediate_bits;
    branch_pc_predicted       = {address_sum[31:1], 1'b0};
end

logic id_valid, id_issued;
assign id_valid = fetch_regs.valid && !(decode_stall || flush_id_stage);
assign id_issued = id_valid && !if_id_traps.illegal_instruction;

DecodeStageRegs decode_pipe;
if (USE_BRAM_DECODER) begin : gen_bram_decoder
    DecodeRomWord rom_ctrl;
    rv32_decoder_bram control_rom (
        .clk(clk),
        .enable(!memory_stall || !rst_n),
        .issue(rst_n && id_issued),
        .instruction(fetch_regs.instruction),
        .controls(rom_ctrl)
    );

    // Both sources advance on the same edge. Forwarding selects, bit 30
    // (SUB/SRA), operands and writeback qualifications come from ID flops.
    always_comb begin
        decode_regs = decode_pipe;
        decode_regs.alu_ctrl.alu_mux_ctrl = rom_ctrl.alu_mux_ctrl;
        decode_regs.alu_ctrl.ex_mux_ctrl  = rom_ctrl.ex_mux_ctrl;
        decode_regs.alu_ctrl.logic_ctrl   = rom_ctrl.logic_ctrl;
        decode_regs.alu_ctrl.mul_ctrl     = rom_ctrl.mul_ctrl;
        decode_regs.branch_cmp_type       = rom_ctrl.branch_cmp_type;
        decode_regs.mem_ctrl              = rom_ctrl.mem_ctrl;
    end
end else begin : gen_logic_decoder
    assign decode_regs = decode_pipe;
end

always_ff @(posedge clk) begin
    // TODO: handle  if_id_traps.illegal_instruction.  id_valid should be mutually
    // exclusive with illegal_instruction.

    if (!rst_n) begin
        decode_pipe.valid <= '0;
        decode_pipe.branch_cmp_type <= BRANCH_CMP_FALSE;
        decode_pipe.wb_ctrl.writeback_en <= '0;
        decode_pipe.wb_ctrl.csr_writeback_en <= '0;
    end else if (memory_stall) begin
        decode_pipe <= decode_pipe;
    end else begin
        // Data path
        decode_pipe.left_op                <= id_left_op;
        decode_pipe.right_op               <= id_right_op;
        decode_pipe.rs2_csr_reg            <= csr_instruction ? csr_read_value : rs2_reg_mux;
        decode_pipe.current_pc             <= fetch_regs.fetch_pc;
        decode_pipe.immediate              <= immediate_bits;
        decode_pipe.rs1_index              <= rs1_reg_select;
        decode_pipe.rs2_index              <= rs2_reg_select;

        // Control path
        decode_pipe.valid                  <= id_valid;
        decode_pipe.funct_3                <= funct_3;
        decode_pipe.alu_ctrl               <= final_alu_ctrl;
        decode_pipe.branch_cmp_type        <= id_issued ? branch_cmp_type : BRANCH_CMP_FALSE;
        decode_pipe.mem_ctrl               <= id_issued ? mem_ctrl : invalidate_memory_ctrl(mem_ctrl);
        decode_pipe.wb_ctrl                <= id_issued ? wb_ctrl  : invalidate_writeback_ctrl(wb_ctrl);
  
        decode_pipe.if_id_traps               <= if_id_traps;
        decode_pipe.branch_redirect_predicted <= branch_redirect_predicted;
    end
end


///////////////////////////////////////////////////////////////////////////////
// Stage 3: Execute
///////////////////////////////////////////////////////////////////////////////
logic [63:0] multiplier_full_result;
logic [31:0] mul_result;
logic [31:0] alu_left, alu_right, rs2_store_value, pc_adder_left;
logic [31:0] logic_result, shifter_result, adder_sum, alu_result, ex_result;
logic negative_flag;
logic cmp_less_than, cmp_less_than_signed;

// Operand muxing
always_comb begin
    unique case (decode_regs.alu_ctrl.alu_left_mux)
        ALU_LEFT_MUX_FWD_EX: begin
            alu_left = execute_regs.exec_result;
        end
        ALU_LEFT_MUX_FWD_MEM: begin
            alu_left = memory_regs.writeback_data;
        end
        default: begin
            alu_left = decode_regs.left_op;
        end
    endcase

    unique case (decode_regs.alu_ctrl.alu_right_mux)
        ALU_RIGHT_MUX_FWD_EX: begin
            alu_right = execute_regs.exec_result;
        end
        ALU_RIGHT_MUX_FWD_MEM: begin
            alu_right = memory_regs.writeback_data;
        end
        default: begin
            alu_right = decode_regs.right_op;
        end
    endcase

    // JALR uses rs1 + immediate; all other branching uses PC + immediate
    unique case (decode_regs.alu_ctrl.pc_adder_src)
        PC_ADDER_SRC_CURR_PC: begin
            pc_adder_left = decode_regs.current_pc;
        end
        PC_ADDER_SRC_DIRECT: begin
            pc_adder_left = decode_regs.left_op;
        end
        PC_ADDER_SRC_FWD_EX: begin
            pc_adder_left = execute_regs.exec_result;
        end
        PC_ADDER_SRC_FWD_MEM: begin
            pc_adder_left = memory_regs.writeback_data;
        end
    endcase

    unique case (decode_regs.alu_ctrl.ex_store_mux_ctrl)
        EX_STORE_MUX_RSVD0, EX_STORE_MUX_DIRECT: begin
            rs2_store_value = decode_regs.rs2_csr_reg;
        end
        EX_STORE_MUX_FWD_EX: begin
            rs2_store_value = execute_regs.exec_result;
        end
        EX_STORE_MUX_FWD_MEM: begin
            rs2_store_value = memory_regs.writeback_data;
        end
    endcase
end

// Multiplier
always_comb begin
    logic [32:0] multiplier_left, multiplier_right;
    logic left_sign, right_sign;

    left_sign  = decode_regs.alu_ctrl.mul_ctrl.rs1_signed ? 1'b0 : alu_left[31];
    right_sign = decode_regs.alu_ctrl.mul_ctrl.rs2_signed ? 1'b0 : alu_right[31];

    multiplier_left  = {left_sign ? alu_left[31] : 1'b0, alu_left};
    multiplier_right = {right_sign ? alu_right[31] : 1'b0, alu_right};

    multiplier_full_result = '0; //$signed(multiplier_left) * $signed(multiplier_right);
end

// Shifter and Logic units
always_comb begin
    logic is_arithmetic;
    is_arithmetic = decode_regs.alu_ctrl.shift_sign_ctrl == SHIFTER_CTRL_SRA;

    case (alu_logic_e'(decode_regs.alu_ctrl.logic_ctrl))
        LOGIC_AND:   logic_result = alu_left & alu_right;
        LOGIC_CLEAR: logic_result = ~alu_left & alu_right;
        LOGIC_XOR:   logic_result = alu_left ^ alu_right;
        LOGIC_LUI:   logic_result = alu_left | alu_right; // (imm | imm) == imm
        LOGIC_OR:    logic_result = alu_left | alu_right;
        default:     logic_result = alu_left | alu_right;
    endcase

    if (decode_regs.funct_3[2] == SHIFT_LEFT) begin
        shifter_result = alu_left << alu_right[4:0];
    end else if (is_arithmetic) begin
        shifter_result = $signed(alu_left) >>> alu_right[4:0];
    end else begin
        shifter_result = alu_left >> alu_right[4:0];
    end
end

// Datapath Adder 
always_comb begin
    logic is_subtract;
    logic [32:0] adder_result;

    is_subtract   = decode_regs.alu_ctrl.adder_ctrl == ADDER_CTRL_SUB;
    adder_result  = {1'b0, alu_left}
                  + {1'b0, (is_subtract ? ~alu_right : alu_right)}
                  + {32'b0, is_subtract};

    negative_flag = adder_result[32];
    adder_sum     = adder_result[31:0];
end

// Comparator and PC Adder / Branch Decision (read by earlier stages)
// Use the comparator for both branches and SLT instructions
// TODO: can we improve timing by using a separate comparator for SLT, SLTU, etc?
always_comb begin
    logic [31:0] base_address, address_sum;
    logic equal_flag;
    logic compare_result;

    equal_flag           = alu_left == alu_right;
    cmp_less_than        = $unsigned(alu_left) < $unsigned(alu_right);
    cmp_less_than_signed = (alu_left[31] ^ alu_right[31]) ? alu_left[31] : cmp_less_than;

    unique case (branch_cmp_type_e'(decode_regs.branch_cmp_type))
        BRANCH_CMP_EQ:    compare_result = equal_flag;
        BRANCH_CMP_NE:    compare_result = ~equal_flag;
        BRANCH_CMP_TRUE:  compare_result = 1'b1;                    // Jump instruction
        BRANCH_CMP_FALSE: compare_result = 1'b0;                    // Not a jump or a branch
        BRANCH_CMP_LT_S:  compare_result = cmp_less_than_signed;
        BRANCH_CMP_GE_S:  compare_result = ~cmp_less_than_signed;
        BRANCH_CMP_LTU:   compare_result = cmp_less_than;
        BRANCH_CMP_GEU:   compare_result = ~cmp_less_than;
    endcase

    address_sum = pc_adder_left[31:0] + decode_regs.immediate[31:0];
    branch_pc = {address_sum[31:1], 1'b0};

    branch_redirect_taken = compare_result && !decode_regs.branch_redirect_predicted;

    // Only handles the case where the branch is predicted as taken but it was not taken.
    branch_redirect_mispredicted = !compare_result && decode_regs.branch_redirect_predicted;
    // branch_redirect_mispredicted = '0;
end

// ALU Result Muxes. The multiplier is separated from the ALU because it is
// on the critical path.
always_comb begin
    logic is_unsigned;
    is_unsigned = decode_regs.funct_3[0]; // SLTU or SLTIU

    unique case (alu_mux_e'(decode_regs.alu_ctrl.alu_mux_ctrl))
        ALU_MUX_COMPARE:  alu_result = {31'b0, is_unsigned ? cmp_less_than : cmp_less_than_signed};
        ALU_MUX_ADDER:    alu_result = adder_sum;
        ALU_MUX_SHIFT:    alu_result = shifter_result;
        ALU_MUX_LOGIC:    alu_result = logic_result;
    endcase

    unique case (ex_mux_e'(decode_regs.alu_ctrl.ex_mux_ctrl))
        EX_MUX_MUL_HI:   ex_result = multiplier_full_result[63:32];
        EX_MUX_MUL_LO:   ex_result = multiplier_full_result[31:0];
        EX_MUX_ALU:      ex_result = alu_result;
        EX_MUX_PC4:      ex_result = decode_regs.current_pc + 32'd4;
    endcase
end

// ALU Mux and Pipeline Registers
always_ff @(posedge clk) begin
    logic is_valid;
    is_valid = decode_regs.valid && !flush_ex_stage;

    if (!rst_n) begin
        execute_regs.valid                    <= '0;
        execute_regs.wb_ctrl.writeback_en     <= '0;
        execute_regs.wb_ctrl.csr_writeback_en <= '0;
    end else if (memory_stall) begin
        execute_regs <= execute_regs;
    end else begin
        execute_regs.valid          <= is_valid;
        // Result from ALU, MUL, or PC+4
        execute_regs.exec_result    <= ex_result;
        // Forward unmodified rs2 for store instructions
        execute_regs.rs2_csr_reg    <= rs2_store_value;
        execute_regs.current_pc     <= decode_regs.current_pc;
        execute_regs.rs2_index      <= decode_regs.rs2_index;
        execute_regs.funct_3        <= decode_regs.funct_3;
        execute_regs.mem_ctrl       <= is_valid ? decode_regs.mem_ctrl : invalidate_memory_ctrl(decode_regs.mem_ctrl);
        execute_regs.wb_ctrl        <= is_valid ? decode_regs.wb_ctrl  : invalidate_writeback_ctrl(decode_regs.wb_ctrl);

        // TODO: invalidate this too?
        execute_regs.if_id_traps    <= decode_regs.if_id_traps;
    end
end


///////////////////////////////////////////////////////////////////////////////
// Stage 4A: Memory Access
///////////////////////////////////////////////////////////////////////////////
logic [3:0] byte_lanes;
logic [31:0] shifted_wr_data, shifted_rd_data;
logic mem_response_wait;
logic mem_stage_is_load;
logic mem_stage_is_store;
logic mem_response_ready;
logic mem_fault;

logic load_fault_prev, store_fault_prev;

assign wr_data = shifted_wr_data;
assign addr = execute_regs.exec_result[31:2];
assign wr_strobe = (mem_stage_is_store) ? byte_lanes : '0;
assign mem_stage_is_store  = execute_regs.mem_ctrl.write_enable;
assign mem_stage_is_load   = execute_regs.mem_ctrl.read_enable;
assign mem_response_ready  = (mem_stage_is_store && wr_ack) || (mem_stage_is_load && rd_valid);
assign mem_fault           = (mem_stage_is_store && store_fault_prev) || (mem_stage_is_load && load_fault_prev);
assign valid               = mem_stage_is_store || mem_stage_is_load;

always_comb begin
    logic [31:0] store_value_mux;
    mem_size_e mem_size;
    logic      zero_extend;

    mem_size = mem_size_e'(execute_regs.funct_3[1:0]);
    zero_extend = (execute_regs.funct_3[2] == LOAD_UNSIGNED);

    if (register_writeback_hazard(memory_regs.wb_ctrl, execute_regs.rs2_index)) begin
        store_value_mux = memory_regs.writeback_data;
    end else begin
        store_value_mux = execute_regs.rs2_csr_reg;
    end

    case (mem_size)
        MEM_BYTE : begin
            byte_lanes = 1'b0001 << execute_regs.exec_result[1:0];
            shifted_wr_data = store_value_mux << (execute_regs.exec_result[1:0] * 8);
        end
        MEM_HALF : begin
            byte_lanes = (execute_regs.exec_result[1]) ? 4'b1100 : 4'b0011;
            shifted_wr_data = store_value_mux << (execute_regs.exec_result[1] ? 16 : 0);
        end
        MEM_WORD : begin
            byte_lanes = 4'b1111;
            shifted_wr_data = store_value_mux;
        end
        default: begin
            byte_lanes = 4'b0000;
            shifted_wr_data = store_value_mux;
        end
        // TODO: unaligned access traps
    endcase

    case (byte_lanes)
        4'b0001 : shifted_rd_data = zero_extend ? {24'd0, rd_data[7:0]}   : {{24{rd_data[7]}}, rd_data[7:0]};
        4'b0010 : shifted_rd_data = zero_extend ? {24'd0, rd_data[15:8]}  : {{24{rd_data[15]}}, rd_data[15:8]};
        4'b0100 : shifted_rd_data = zero_extend ? {24'd0, rd_data[23:16]} : {{24{rd_data[23]}}, rd_data[23:16]};
        4'b1000 : shifted_rd_data = zero_extend ? {24'd0, rd_data[31:24]} : {{24{rd_data[31]}}, rd_data[31:24]};
        4'b0011 : shifted_rd_data = zero_extend ? {16'd0, rd_data[15:0]}    : {{16{rd_data[15]}}, rd_data[15:0]};
        4'b1100 : shifted_rd_data = zero_extend ? {16'd0, rd_data[31:16]}   : {{16{rd_data[31]}}, rd_data[31:16]};
        4'b1111 : shifted_rd_data = rd_data;
        default : shifted_rd_data = rd_data;
    endcase
end

assign memory_stall = (mem_stage_is_store || mem_stage_is_load)
                      && (!mem_response_wait || !mem_response_ready)
                      && !mem_fault;

always_ff @(posedge clk) begin
    if (!rst_n) begin
        mem_response_wait <= 1'b0;
    end else if (!execute_regs.valid || !(mem_stage_is_store || mem_stage_is_load)) begin
        mem_response_wait <= 1'b0;
    end else if (!mem_response_wait) begin
        mem_response_wait <= 1'b1;
    end else if (mem_response_ready) begin
        mem_response_wait <= 1'b0;
    end
end

logic [31:0] mem_result_mux;
assign mem_result_mux = execute_regs.mem_ctrl.read_enable ? shifted_rd_data : 
                        (execute_regs.wb_ctrl.csr_read ? execute_regs.rs2_csr_reg : execute_regs.exec_result);

always_ff @(posedge clk) begin
    logic is_valid;
    is_valid = execute_regs.valid && !exception_entry; // Skip WB for an instruction that caused a trap

    if (!rst_n) begin
        memory_regs.valid <= '0;
        memory_regs.wb_ctrl.writeback_en <= '0;
        memory_regs.wb_ctrl.csr_writeback_en <= '0;
        load_fault_prev  <= '0;
        store_fault_prev <= '0;
    end else if (memory_stall) begin
        memory_regs <= memory_regs;
    end else if (!memory_stall) begin
        memory_regs.valid          <= is_valid;
        memory_regs.writeback_data <= mem_result_mux;
        memory_regs.wb_ctrl        <= is_valid ? execute_regs.wb_ctrl : invalidate_writeback_ctrl(execute_regs.wb_ctrl);
        load_fault_prev   <= load_fault;
        store_fault_prev  <= store_fault;
    end
end


///////////////////////////////////////////////////////////////////////////////
// Stage 5  Writeback
///////////////////////////////////////////////////////////////////////////////

// X-Register File
always_ff @(posedge clk) begin
    if (!memory_stall && memory_regs.wb_ctrl.writeback_en) begin
        x_register_file[memory_regs.wb_ctrl.rd_reg_select] <= memory_regs.writeback_data;
    end
end

endmodule