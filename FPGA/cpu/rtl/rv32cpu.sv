import RiscV_32_Definitions::*;

module rv32cpu #(
    parameter logic [31:0] RESET_PC = 32'h0001_0000,
    parameter bit USE_BRAM_DECODER = 1'b1,
    parameter bit SAME_CYCLE_CSR_READ = 1'b1
) (
    input  logic                clk,
    input  logic                rst_n,

    // Instruction fetch interface
    input  logic [31 : 0]       instruction_fetch,
    output logic [31 : 2]       fetch_addr,
    output logic                fetch_redirect,
    input  logic                fetch_valid,
    output logic                cpu_stall,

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

logic mult_stall;

// TODO: revise this
assign cpu_stall = decode_stall || memory_stall || mult_stall;

// PC updates from Exception / CSR unit
logic trap_entry, interrupt_entry, exception_return;
logic [31:0] irq_vector_pc;
logic [31:0] shadow_mtvec_next; // Next value for mtvec.base shadow reg
logic [31:0] shadow_mepc_next;  // Next value for mepc shadow reg

// Pipeline stage flush signals
logic flush_if_stage;
logic flush_id_stage;
logic flush_ex_stage;
logic exception_redirect;

assign exception_redirect = trap_entry || interrupt_entry || exception_return;

// TODO (later optimization): some instructions are safe to retire after an interrupt is started.
// Ex: an ALU operation in EX doesn't need to be flushed when entering an interrupt.
assign flush_if_stage = exception_redirect || branch_redirect_taken || branch_redirect_predicted || branch_redirect_mispredicted;
assign flush_id_stage = exception_redirect || branch_redirect_taken || branch_redirect_mispredicted;
assign flush_ex_stage = exception_redirect;


///////////////////////////////////////////////////////////////////////////////
// Stage 1: Instruction Fetch
///////////////////////////////////////////////////////////////////////////////
logic [31:0]    main_pc_next, branch_miss_pc, fetch_addr_full;
fetch_source_e  fetch_source_next;

logic fetch_redirect_next, fetch_redirect_next_reg;
assign fetch_redirect = fetch_redirect_next_reg && !cpu_stall;

logic [4:0] predecode_rs1_reg_select, predecode_rs2_reg_select;
opcode_e    predecode_opcode;

// Address generation
always_comb begin
    // 1. Select current fetch address from candidate PC registers
    unique case (fetch_regs.fetch_source)
        FETCH_SRC_MAIN_PC:      fetch_addr_full = fetch_regs.main_pc;
        FETCH_SRC_BRANCH_RES:   fetch_addr_full = fetch_regs.branch_res_pc;
        FETCH_SRC_BRANCH_PRED:  fetch_addr_full = fetch_regs.branch_pred_pc;
        FETCH_SRC_IRQ_OR_MISS:  fetch_addr_full = fetch_regs.irq_or_miss_pc;
    endcase

    fetch_addr = fetch_addr_full[31:2];

    if (fetch_valid && !cpu_stall && !flush_if_stage)
        fetch_addr = fetch_addr_full[31:2] + 30'd1;

    // 2. Determine the next fetch source, and the next Main PC register value
    // Trap entry, exception return, and normal PC increment use FETCH_SRC_MAIN_PC
    fetch_source_next  = FETCH_SRC_MAIN_PC;
    main_pc_next       = fetch_addr_full + 32'd4;
    fetch_redirect_next = 1'b1; // Prefetch hint -- false by default

    if (trap_entry) begin
        main_pc_next       = fetch_regs.shadow_mtvec;

    end else if (exception_return) begin
        main_pc_next       = fetch_regs.shadow_mepc;

    end else if (interrupt_entry) begin
        fetch_source_next  = FETCH_SRC_IRQ_OR_MISS;

    end else if (branch_redirect_taken) begin
        fetch_source_next  = FETCH_SRC_BRANCH_RES;

    end else if (branch_redirect_mispredicted) begin
        fetch_source_next  = FETCH_SRC_IRQ_OR_MISS;

    end else if (branch_redirect_predicted) begin
        fetch_source_next  = FETCH_SRC_BRANCH_PRED;

    end else begin // Default: use FETCH_SRC_MAIN_PC; no redirect
        fetch_redirect_next = 1'b0;
    end

    // 3. Generate PC for branch misses
    branch_miss_pc = decode_regs.current_pc + 32'd4;

    // Predecode control signals
    predecode_opcode         = opcode_e'(instruction_fetch[6:2]);
    predecode_rs1_reg_select = instruction_fetch[19:15];
    predecode_rs2_reg_select = instruction_fetch[24:20];
end

always_ff @(posedge clk) begin
    if (!rst_n) begin
        fetch_redirect_next_reg <= 1'b1;
        fetch_regs.valid        <= '0;
        fetch_regs.main_pc      <= RESET_PC;
        fetch_regs.fetch_source <= FETCH_SRC_MAIN_PC;
        // fetch_regs.rs1_load_use_conflict <= '0;
        // fetch_regs.rs2_load_use_hazard <= '0;
        // fetch_regs.op_uses_rs2         <= '0;
    end else begin
        // Unconditional write for potential-next-pc values in the hot path,
        // as well as exception PC shadow registers
        fetch_regs.branch_res_pc  <= branch_pc;
        fetch_regs.branch_pred_pc <= branch_pc_predicted;
        fetch_regs.irq_or_miss_pc <= interrupt_entry ? irq_vector_pc : branch_miss_pc;
        fetch_regs.shadow_mtvec   <= shadow_mtvec_next;
        fetch_regs.shadow_mepc    <= shadow_mepc_next;

        // Announce the redirect only when the fetch PC can take its target.
        fetch_redirect_next_reg <= fetch_redirect_next && !(memory_stall || mult_stall);

        if (!(memory_stall || mult_stall) && (!decode_stall || flush_id_stage)) begin
            fetch_regs.valid        <= fetch_valid && !flush_if_stage;
            fetch_regs.fetch_pc     <= fetch_addr_full;
            fetch_regs.instruction  <= instruction_fetch;
            // TODO: fetch_fault will be ignored because of (fetch_regs.valid == '0)
            fetch_regs.access_fault <= fetch_fault;                 // TODO: propagate to trap entry
            fetch_regs.unaligned_pc <= fetch_addr_full[1:0] != '0;  // TODO: next fetch will be invalid

            // fetch_regs.rs1_load_use_conflict <= 
            //         register_writeback_hazard(wb_ctrl, predecode_rs1_reg_select) && 
            //         predecode_op_uses_rs1(predecode_opcode);
            // fetch_regs.rs2_load_use_hazard <= register_writeback_hazard(wb_ctrl, predecode_rs2_reg_select);
            // fetch_regs.op_uses_rs2         <= predecode_op_uses_rs2(predecode_opcode);
        end

        if (!(memory_stall || mult_stall) && (flush_if_stage || (!decode_stall && fetch_valid))) begin
            fetch_regs.main_pc      <= main_pc_next;
            fetch_regs.fetch_source <= fetch_source_next;
        end else begin
            // Keep the outstanding address while the candidate registers refill.
            fetch_regs.main_pc      <= fetch_addr_full;
            fetch_regs.fetch_source <= FETCH_SRC_MAIN_PC;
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
logic              mult_use_stall_1, mult_use_stall_2, mult_wb_stall;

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
    .mem_fault(store_fault),
    .mem_stall(memory_stall),
    .load_fault(load_fault),
    .store_unaligned(store_unaligned),
    .traps_valid(execute_regs.valid),
    .mepc_new(execute_regs.current_pc),
    .trap_entry(trap_entry),
    .interrupt_entry(interrupt_entry),
    .exception_return(exception_return),
    .shadow_mepc_next(shadow_mepc_next),
    .shadow_mtvec_next(shadow_mtvec_next),
    .irq_vector_pc(irq_vector_pc)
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

    mult_wb_stall = 1'b0;

    if (rs1_reg_select == '0) begin
        rs1_reg_mux = '0;
    end else if (register_writeback_hazard(memory_regs.wb_ctrl, rs1_reg_select)) begin
        rs1_reg_mux = memory_regs.writeback_data;
        if (memory_regs.wb_ctrl.wb_mux_ctrl == WB_MUX_MULT) begin
            mult_wb_stall = 1'b1;
        end
    end else begin
        rs1_reg_mux = x_register_file[rs1_reg_select];
    end

    if (rs2_reg_select == '0) begin
        rs2_reg_mux = '0;
    end else if (register_writeback_hazard(memory_regs.wb_ctrl, rs2_reg_select)) begin
        rs2_reg_mux = memory_regs.writeback_data;
        if (memory_regs.wb_ctrl.wb_mux_ctrl == WB_MUX_MULT) begin
            mult_wb_stall = 1'b1;
        end
    end else begin
        rs2_reg_mux = x_register_file[rs2_reg_select];
    end
end

// Operand forwarding and control hazards
always_comb begin
    logic id_uses_rs1;
    logic id_uses_rs2;

    if_id_traps.fetch_access_fault    = fetch_regs.access_fault;
    if_id_traps.fetch_alignment_fault = fetch_regs.access_fault && fetch_regs.unaligned_pc;
    if_id_traps.illegal_instruction   = illegal_instruction;
    if_id_traps.mret_instruction      = mret_instruction;
    if_id_traps.ecall_instruction     = ecall_instruction;

    unique case (decoded_alu_ctrl.alu_left_src)
        ALU_LEFT_SRC_IMM:   id_left_op = immediate_bits;
        ALU_LEFT_SRC_PC:    id_left_op = fetch_regs.fetch_pc;
        ALU_LEFT_SRC_RS1:   id_left_op = rs1_reg_mux;
        ALU_LEFT_SRC_RSVD0: id_left_op = 'x;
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

    // Stall if we need to read the CSR file, but any CSR write is pending
    csr_wb_stall = csr_instruction &&
        (decode_regs.wb_ctrl.csr_writeback_en || execute_regs.wb_ctrl.csr_writeback_en);

    // Stall if the instruction ahead of us will save a CSR read into our rs1 or rs2
    // (this is deliberately coarse, to try and reduce the critical path)
    csr_read_stall = csr_read_hazard(decode_regs.wb_ctrl) || csr_read_hazard(execute_regs.wb_ctrl);

    // Stall if the instruction ahead of us will load into our rs1 or rs2
    id_uses_rs1 = decoded_alu_ctrl.alu_left_src == ALU_LEFT_SRC_RS1;
    id_uses_rs2 = (decoded_alu_ctrl.alu_right_src == ALU_RIGHT_SRC_RS2) || mem_ctrl.write_enable;
    load_use_stall = decode_regs.mem_ctrl.read_enable && (
                     (id_uses_rs1 && register_writeback_hazard(decode_regs.wb_ctrl, rs1_reg_select)) || 
                     (id_uses_rs2 && register_writeback_hazard(decode_regs.wb_ctrl, rs2_reg_select)));

    mult_use_stall_1 = decode_regs.wb_ctrl.writeback_en && (decode_regs.wb_ctrl.wb_mux_ctrl == WB_MUX_MULT) && (
        (id_uses_rs1 && register_writeback_hazard(decode_regs.wb_ctrl, rs1_reg_select)) || 
        (id_uses_rs2 && register_writeback_hazard(decode_regs.wb_ctrl, rs2_reg_select)));

    mult_use_stall_2 = execute_regs.wb_ctrl.writeback_en && (execute_regs.wb_ctrl.wb_mux_ctrl == WB_MUX_MULT) && (
        (id_uses_rs1 && register_writeback_hazard(execute_regs.wb_ctrl, rs1_reg_select)) || 
        (id_uses_rs2 && register_writeback_hazard(execute_regs.wb_ctrl, rs2_reg_select)));

    // id_uses_rs2 = fetch_regs.op_uses_rs2 || mem_ctrl.write_enable;
    // load_use_stall = decode_regs.mem_ctrl.read_enable && (
    //                 fetch_regs.rs1_load_use_conflict ||
    //                 (fetch_regs.rs2_load_use_hazard && id_uses_rs2));
                    //   (id_uses_rs1 && fetch_regs.rs1_load_use_hazard) || 
                    //   (id_uses_rs2 && fetch_regs.rs2_load_use_hazard)); 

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
    decode_stall = load_use_stall || csr_wb_stall || csr_read_stall || csr_stall || mult_use_stall_1 || mult_use_stall_2 || mult_wb_stall;
end

// Static branch predictor:
// - Backwards always predicted as taken
// - Forwards always predicted as not taken
logic predict_taken;
always_comb begin
    logic [31:0] address_sum;
    address_sum               = fetch_regs.fetch_pc + immediate_bits;
    branch_pc_predicted       = {address_sum[31:1], 1'b0};

    predict_taken             = is_branch_instr && fetch_regs.instruction[31];
    branch_redirect_predicted = fetch_regs.valid && predict_taken && !(decode_stall || flush_id_stage);
end

logic id_valid, id_issued;
assign id_valid = fetch_regs.valid && !(decode_stall || flush_id_stage);
assign id_issued = id_valid && !if_id_traps.illegal_instruction;

DecodeStageRegs decode_pipe;
if (USE_BRAM_DECODER) begin : gen_bram_decoder
    DecodeRomWord rom_ctrl;
    rv32_decoder_bram control_rom (
        .clk(clk),
        .enable(!rst_n || !(memory_stall || mult_stall)),
        .issue(rst_n && id_issued),
        .predict_taken(predict_taken),
        .instruction(fetch_regs.instruction),
        .controls(rom_ctrl)
    );

    // Both sources advance on the same edge. Forwarding selects, bit 30
    // (SUB/SRA), operands and writeback qualifications come from ID flops.
    always_comb begin
        decode_regs = decode_pipe;
        decode_regs.alu_ctrl.alu_mux_ctrl = rom_ctrl.alu_mux_ctrl;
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
    end else if (memory_stall || mult_stall) begin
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
        decode_pipe.branch_cmp_type        <= finalize_branch_cmp(branch_cmp_type, id_issued, branch_redirect_predicted);
        decode_pipe.mem_ctrl               <= id_issued ? mem_ctrl : invalidate_memory_ctrl(mem_ctrl);
        decode_pipe.wb_ctrl                <= id_issued ? wb_ctrl  : invalidate_writeback_ctrl(wb_ctrl);
  
        decode_pipe.if_id_traps               <= if_id_traps;
        decode_pipe.branch_redirect_predicted <= branch_redirect_predicted;
    end
end

///////////////////////////////////////////////////////////////////////////////
// Stage 3: Execute
///////////////////////////////////////////////////////////////////////////////
logic [31:0] alu_left, alu_right, rs2_store_value, pc_adder_left;
logic [31:0] logic_result, shifter_result, adder_sum, alu_result;
logic negative_flag;
logic cmp_less_than, cmp_less_than_signed;

logic [31:0] mult_result;
logic mult_in_valid, mult_out_valid;

// Operand muxing
always_comb begin
    unique case (decode_regs.alu_ctrl.alu_left_mux)
        ALU_LEFT_MUX_FWD_EX:    alu_left = execute_regs.exec_result;
        ALU_LEFT_MUX_FWD_MEM:   alu_left = memory_regs.writeback_data;
        ALU_LEFT_MUX_DIRECT:    alu_left = decode_regs.left_op;
        ALU_LEFT_MUX_RSVD0:     alu_left = 'x;
    endcase

    unique case (decode_regs.alu_ctrl.alu_right_mux)
        ALU_RIGHT_MUX_FWD_EX:    alu_right = execute_regs.exec_result;
        ALU_RIGHT_MUX_FWD_MEM:   alu_right = memory_regs.writeback_data;
        ALU_RIGHT_MUX_DIRECT:    alu_right = decode_regs.right_op;
        ALU_RIGHT_MUX_RSVD0:     alu_right = 'x;
    endcase

    // JALR uses rs1 + immediate; all other branching uses PC + immediate
    unique case (decode_regs.alu_ctrl.pc_adder_src)
        PC_ADDER_SRC_CURR_PC:    pc_adder_left = decode_regs.current_pc;
        PC_ADDER_SRC_DIRECT:     pc_adder_left = decode_regs.left_op;
        PC_ADDER_SRC_FWD_EX:     pc_adder_left = execute_regs.exec_result;
        PC_ADDER_SRC_FWD_MEM:    pc_adder_left = memory_regs.writeback_data;
    endcase

    unique case (decode_regs.alu_ctrl.ex_store_mux_ctrl)
        EX_STORE_MUX_DIRECT:     rs2_store_value = decode_regs.rs2_csr_reg;
        EX_STORE_MUX_FWD_EX:     rs2_store_value = execute_regs.exec_result;
        EX_STORE_MUX_FWD_MEM:    rs2_store_value = memory_regs.writeback_data;
        EX_STORE_MUX_RSVD0:      rs2_store_value = 'x;
    endcase
end

// Multiplier (3-cycle pipeline; results available at WB stage)
multiplier_pipeline mult_pipe (
    .clk(clk),
    .rst_n(rst_n),
    .enable(!memory_stall),
    .in_valid(mult_in_valid),
    .out_valid(mult_out_valid),
    .sel_upper_result(decode_regs.alu_ctrl.mul_ctrl.sel_upper_result),
    .left_signed(decode_regs.alu_ctrl.mul_ctrl.rs1_signed),
    .right_signed(decode_regs.alu_ctrl.mul_ctrl.rs2_signed),
    .left(alu_left),
    .right(alu_right),
    .result(mult_result)
);

// Let older products advance while EX holds its instruction for writeback.
assign mult_in_valid = decode_regs.valid && !mult_stall && (decode_regs.wb_ctrl.wb_mux_ctrl == WB_MUX_MULT);

// Shifter and Logic units
always_comb begin
    logic is_arithmetic;
    is_arithmetic = decode_regs.alu_ctrl.shift_sign_ctrl == SHIFTER_CTRL_SRA;

    unique case (alu_logic_e'(decode_regs.alu_ctrl.logic_ctrl))
        LOGIC_CLEAR: logic_result = ~alu_left & alu_right;
        LOGIC_AND:   logic_result =  alu_left & alu_right;
        LOGIC_XOR:   logic_result =  alu_left ^ alu_right;
        LOGIC_OR:    logic_result =  alu_left | alu_right;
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

    // branch_redirect_taken = compare_result;
    branch_redirect_taken = compare_result && !decode_regs.branch_redirect_predicted;

    // Only handles the case where the branch is predicted as taken but it was not taken.
    // This works because ID inverts the comparison polarity when it predicts a branch as taken.
    branch_redirect_mispredicted = compare_result && decode_regs.branch_redirect_predicted;
end

// ALU Result Muxes.
always_comb begin
    logic is_unsigned;
    is_unsigned = decode_regs.funct_3[0]; // SLTU or SLTIU

    unique case (alu_mux_e'(decode_regs.alu_ctrl.alu_mux_ctrl))
        ALU_MUX_COMPARE:   alu_result = {31'b0, is_unsigned ? cmp_less_than : cmp_less_than_signed};
        ALU_MUX_ADDER:     alu_result = adder_sum;
        ALU_MUX_SHIFT:     alu_result = shifter_result;
        ALU_MUX_LOGIC:     alu_result = logic_result;
        ALU_MUX_PC4:       alu_result = decode_regs.current_pc + 32'd4;
        ALU_MUX_RSVD5:     alu_result = 'x;
        ALU_MUX_RSVD6:     alu_result = 'x;
        ALU_MUX_RSVD7:     alu_result = 'x;
    endcase
end

// ALU Mux and Pipeline Registers
always_ff @(posedge clk) begin
    MemoryControls mem_ctrl_final;
    WritebackControls wb_ctrl_final;
    logic is_valid;

    is_valid = decode_regs.valid && !flush_ex_stage;
    mem_ctrl_final = is_valid ? decode_regs.mem_ctrl : invalidate_memory_ctrl(decode_regs.mem_ctrl);
    wb_ctrl_final  = is_valid ? decode_regs.wb_ctrl  : invalidate_writeback_ctrl(decode_regs.wb_ctrl);

    if (!rst_n) begin
        execute_regs.valid                    <= '0;
        execute_regs.mem_ctrl                 <= '0;
        execute_regs.wb_ctrl.writeback_en     <= '0;
        execute_regs.wb_ctrl.csr_writeback_en <= '0;
    end else if (memory_stall || mult_stall) begin
        execute_regs <= execute_regs;
    end else begin
        execute_regs.valid          <= is_valid;
        // Result from ALU or PC+4
        execute_regs.exec_result    <= alu_result;
        // Forward unmodified rs2 for store instructions
        execute_regs.rs2_csr_reg    <= rs2_store_value;
        execute_regs.current_pc     <= decode_regs.current_pc;
        execute_regs.rs2_index      <= decode_regs.rs2_index;
        execute_regs.load_unsigned  <= load_sign_e'(decode_regs.funct_3[2]);
        execute_regs.mem_ctrl       <= mem_ctrl_final;
        execute_regs.wb_ctrl        <= wb_ctrl_final;
        execute_regs.mem_size       <= make_mem_size(decode_regs.funct_3, mem_ctrl_final.rd_or_wr_enabled);

        // TODO: invalidate this too?
        execute_regs.if_id_traps    <= decode_regs.if_id_traps;
    end
end


///////////////////////////////////////////////////////////////////////////////
// Stage 4A: Memory Access
///////////////////////////////////////////////////////////////////////////////
// Combinational logic
logic [31:0] shifted_rd_data, store_value_mux;
logic [3:0]  byte_lanes;
logic mem_stage_is_load;
logic mem_stage_is_store;
logic mem_response_ready;

assign mem_stage_is_store  = execute_regs.mem_ctrl.write_enable;
assign mem_stage_is_load   = execute_regs.mem_ctrl.read_enable;
assign mem_response_ready  = (mem_stage_is_store && wr_ack) || (mem_stage_is_load && rd_valid);

// Registers
logic mem_fault_prev, load_fault_prev, store_fault_prev;
logic mem_response_wait;

// Store logic
always_comb begin
    if (register_writeback_hazard(memory_regs.wb_ctrl, execute_regs.rs2_index)) begin
        store_value_mux = memory_regs.writeback_data;
    end else begin
        store_value_mux = execute_regs.rs2_csr_reg;
    end

    unique case (execute_regs.mem_size)
        MEM_BYTE : begin
            byte_lanes = 1'b0001 << execute_regs.exec_result[1:0];
            wr_data   = store_value_mux << (execute_regs.exec_result[1:0] * 8);
        end
        MEM_HALF : begin
            byte_lanes = (execute_regs.exec_result[1]) ? 4'b1100 : 4'b0011;
            wr_data   = store_value_mux << (execute_regs.exec_result[1] ? 16 : 0);
        end
        MEM_WORD : begin
            byte_lanes = 4'b1111;
            wr_data = store_value_mux;
        end
        MEM_NONE: begin
            byte_lanes = 4'b0000;
            wr_data = store_value_mux;
        end
        // TODO: unaligned access traps
    endcase

    addr  = execute_regs.exec_result[31:2];
    valid = mem_stage_is_store || mem_stage_is_load;

    // TODO: can get rid of this mux after the bus interface is reworked so that write_enable
    // gates writes independent of byte_lanes / wr_strobe (to be renamed)
    wr_strobe = mem_stage_is_store ? byte_lanes : 4'd0;
end

// Load logic
always_comb begin
    logic zero_extend;
    zero_extend = execute_regs.load_unsigned;

    case (byte_lanes)
        4'b0001 : shifted_rd_data = execute_regs.load_unsigned ? {24'd0, rd_data[7:0]}   : {{24{rd_data[15]}}, rd_data[7:0]};
        4'b0010 : shifted_rd_data = execute_regs.load_unsigned ? {24'd0, rd_data[15:8]}  : {{24{rd_data[15]}}, rd_data[15:8]};
        4'b0100 : shifted_rd_data = execute_regs.load_unsigned ? {24'd0, rd_data[23:16]} : {{24{rd_data[23]}}, rd_data[23:16]};
        4'b1000 : shifted_rd_data = execute_regs.load_unsigned ? {24'd0, rd_data[31:24]} : {{24{rd_data[31]}}, rd_data[31:24]};
        4'b0011 : shifted_rd_data = execute_regs.load_unsigned ? {16'd0, rd_data[15:0]}  : {{16{rd_data[15]}}, rd_data[15:0]};
        4'b1100 : shifted_rd_data = execute_regs.load_unsigned ? {16'd0, rd_data[31:16]} : {{16{rd_data[31]}}, rd_data[31:16]};
        4'b1111 : shifted_rd_data = rd_data;
        default : shifted_rd_data = 'x;
    endcase
end

assign memory_stall = execute_regs.mem_ctrl.rd_or_wr_enabled
                      && (!mem_response_wait || !mem_response_ready)
                      && !mem_fault_prev;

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
    is_valid = execute_regs.valid && !(trap_entry || interrupt_entry); // Skip WB for an instruction that caused a trap

    if (!rst_n) begin
        memory_regs.valid <= '0;
        memory_regs.wb_ctrl.writeback_en <= '0;
        memory_regs.wb_ctrl.csr_writeback_en <= '0;
        load_fault_prev  <= '0;
        store_fault_prev <= '0;
        mem_fault_prev   <= '0;
    end else if (memory_stall || mult_stall) begin
        memory_regs <= memory_regs;
    end else begin
        memory_regs.valid          <= is_valid;
        memory_regs.writeback_data <= mem_result_mux;
        memory_regs.wb_ctrl        <= is_valid ? execute_regs.wb_ctrl : invalidate_writeback_ctrl(execute_regs.wb_ctrl);
        load_fault_prev   <= load_fault;
        store_fault_prev  <= store_fault;
        mem_fault_prev    <= (store_fault && mem_stage_is_store) || (load_fault && mem_stage_is_load);
    end
end


///////////////////////////////////////////////////////////////////////////////
// Stage 5  Writeback
///////////////////////////////////////////////////////////////////////////////

// X-Register File
always_ff @(posedge clk) begin
    logic [31:0] wb_data;

    unique case (writeback_mux_e'(memory_regs.wb_ctrl.wb_mux_ctrl))
        WB_MUX_DEFAULT: wb_data = memory_regs.writeback_data;
        WB_MUX_MULT:    wb_data = mult_result;
    endcase

    if (!(memory_stall || mult_stall) && memory_regs.wb_ctrl.writeback_en) begin
        x_register_file[memory_regs.wb_ctrl.rd_reg_select] <= wb_data;
    end
end

assign mult_stall = (memory_regs.wb_ctrl.wb_mux_ctrl == WB_MUX_MULT)
                 && memory_regs.wb_ctrl.writeback_en 
                 && !mult_out_valid;

endmodule
