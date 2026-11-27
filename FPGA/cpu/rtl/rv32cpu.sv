import RiscV_32_Definitions::*;

module rv32cpu #(
    parameter logic [31:0] RESET_PC = 32'h0001_0000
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
logic [31:0]       x_register_file[31:0];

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
logic exception_entry;  // includes external interrupts
logic exception_return;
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
logic [31:0] next_pc, pc_plus4;

// Address generation
always_comb begin
    fetch_addr = fetch_regs.current_pc[31:2];
    pc_plus4 = fetch_regs.current_pc + 32'd4;

    if (exception_redirect) begin
        next_pc = exception_redirect_pc;
    end else if (branch_redirect_taken) begin
        next_pc = branch_pc;
    // end else if (branch_redirect_mispredicted) begin
    //     next_pc = decode_regs.current_pc + 32'd4;
    // end else if (branch_redirect_predicted && !decode_stall) begin
    //     next_pc = branch_pc_predicted;
    end else begin
        next_pc = pc_plus4;
    end

    next_fetch_addr = next_pc[31:2];
end

always_ff @(posedge clk) begin
    if (!rst_n) begin
        fetch_regs.valid <= '0;
        fetch_regs.current_pc <= RESET_PC;
    end else if (memory_stall || (decode_stall && !flush_if_stage)) begin
        fetch_regs <= fetch_regs;
    end else begin
        fetch_regs.unaligned_pc <= next_pc[1:0] != '0;
        fetch_regs.valid <= 1'b0;
        fetch_regs.access_fault <= fetch_fault; // TODO: this and valid at the same time?
        fetch_regs.instruction  <= instruction_fetch;
        fetch_regs.fetch_pc     <= fetch_regs.current_pc;

        if (flush_if_stage) begin
            fetch_regs.current_pc <= next_pc;
            fetch_regs.valid <= 1'b0;
        end else if (fetch_valid) begin
            fetch_regs.current_pc <= next_pc;
            fetch_regs.valid <= 1'b1;
        end
    end
end


///////////////////////////////////////////////////////////////////////////////
// Stage 2: Decode
///////////////////////////////////////////////////////////////////////////////
// Instruction fields
logic [31:0] instr;
logic [6:0] opcode;
logic [4:0] rs1_reg_select, rs2_reg_select;
logic [6:0] funct_7;
logic [2:0] funct_3;
logic [11:0] csr_address, funct_12;

assign instr   = fetch_regs.instruction;
assign opcode  = fetch_regs.instruction[6:0];
assign rs1_reg_select = instr[19:15];
assign rs2_reg_select = instr[24:20];
assign funct_7 = fetch_regs.instruction[31:25];
assign funct_3 = fetch_regs.instruction[14:12];
assign csr_address = fetch_regs.instruction[31:20];
assign funct_12 = fetch_regs.instruction[31:20];

// Datapath results
logic [31:0] rs1_reg_mux, rs2_reg_mux, id_left_op, id_right_op, immediate_bits;

// Control signals
AluControls        alu_ctrl;
logic              is_branch_instr, is_jump_instr; // Temporary use during decode
branch_cmp_type_e  branch_cmp_type;    // Registered and used by EX
MemoryControls     mem_ctrl;
WritebackControls  wb_ctrl;
If_Id_Traps        if_id_traps;
logic              csr_instruction;
logic              csr_read_stall; // Stall due to dependency on CSR read response
logic              csr_wb_stall; // Stall on repeated access to same CSR
logic              csr_read_addr_invalid;
logic              csr_stall; // Stall on reading CSR reg file
logic              load_use_stall;

logic              id_uses_rs1, id_uses_rs2;

assign csr_instruction = (opcode == OPCODE_SYSTEM && funct_3 != system_funct3_e'(SYS3_OTHER));

logic [31:0]  csr_read_value;
logic         csr_response_ready;
logic         rd_addr_invalid, wr_addr_invalid;

rv32_special_regs csr_file(
    .clk(clk),
    .rst_n(rst_n),
    .rd_class_bits(instr[31:28]),
    .rd_offset_bits(instr[27:20]),
    .csr_read_value(csr_read_value),
    .read_enable(csr_instruction && !csr_response_ready),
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

// Read register file and assemble Immediate value
always_comb begin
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

    case (opcode_e'(opcode))
        OPCODE_LUI:      immediate_bits = {instr[31:12], 12'h000};
        OPCODE_AUIPC:    immediate_bits = {instr[31:12], 12'h000};
        OPCODE_JAL:      immediate_bits = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
        OPCODE_JALR:     immediate_bits = {{20{instr[31]}}, instr[31:20]};
        OPCODE_BRANCH:   immediate_bits = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
        OPCODE_LOAD:     immediate_bits = {{20{instr[31]}}, instr[31:20]};
        OPCODE_STORE:    immediate_bits = {{20{instr[31]}}, instr[31:25], instr[11:7]};
        OPCODE_IMM_ALU:  immediate_bits = {{20{instr[31]}}, instr[31:20]};
        OPCODE_SYSTEM:   immediate_bits = {27'd0, rs1_reg_select[4:0]};
        // TODO: cleanup for immediate shifts: func7 bit shows up in immediate_bits, but is ignored in ALU
        default:         immediate_bits = '0;
    endcase
end

// Decode instruction, set controls/operands
always_comb begin
    if_id_traps.fetch_access_fault    = fetch_regs.access_fault;
    if_id_traps.fetch_alignment_fault = fetch_regs.access_fault && fetch_regs.unaligned_pc;
    if_id_traps.illegal_instruction   = 1'b0;
    if_id_traps.mret_instruction      = 1'b0;
    if_id_traps.ecall_instruction     = 1'b0;

    alu_ctrl               = '0;
    // EX stage outputs
    alu_ctrl.alu_mux_ctrl  = ALU_MUX_DEFAULT;
    alu_ctrl.ex_mux_ctrl   = EX_MUX_DEFAULT;
    alu_ctrl.pc_adder_src  = PC_ADDER_SRC_DEFAULT;
    // EX stage inputs
    alu_ctrl.alu_left_mux  = ALU_LEFT_MUX_DIRECT;
    alu_ctrl.alu_left_src  = ALU_LEFT_SRC_DONT_CARE;
    alu_ctrl.alu_right_mux = ALU_RIGHT_MUX_DIRECT;
    alu_ctrl.alu_right_src = ALU_RIGHT_SRC_DONT_CARE;
    id_left_op        = '0;
    id_right_op       = '0;
    is_branch_instr   = '0;
    is_jump_instr     = '0;
    mem_ctrl          = '0;
    wb_ctrl           = '0;
    wb_ctrl.rd_reg_select = instr[11:7];
    wb_ctrl.csr_address = instr[31:20];

    // Decode Opcode and set controls/operands
    case (opcode_e'(opcode))
        OPCODE_LUI: begin
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_DONT_CARE;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            alu_ctrl.alu_mux_ctrl  = ALU_MUX_LOGIC;
            alu_ctrl.logic_ctrl    = LOGIC_LUI;
            alu_ctrl.ex_mux_ctrl   = EX_MUX_ALU;
            wb_ctrl.writeback_en   = 1'b1;
        end
        OPCODE_AUIPC: begin
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_PC;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            alu_ctrl.alu_mux_ctrl  = ALU_MUX_ADDER;
            alu_ctrl.ex_mux_ctrl  = EX_MUX_ALU;
            wb_ctrl.writeback_en = 1'b1;
        end
        OPCODE_JAL: begin
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_DONT_CARE;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_DONT_CARE;
            alu_ctrl.alu_mux_ctrl  = ALU_MUX_DEFAULT;
            alu_ctrl.ex_mux_ctrl   = EX_MUX_PC4;
            is_jump_instr = 1'b1;
            wb_ctrl.writeback_en = 1'b1;
        end
        OPCODE_JALR: begin
            // JALR uses the PC Adder; re-use left op to save pipeline space
            alu_ctrl.alu_left_src   = ALU_LEFT_SRC_RS1;
            alu_ctrl.alu_right_src  = ALU_RIGHT_SRC_DONT_CARE;
            alu_ctrl.alu_mux_ctrl   = ALU_MUX_DEFAULT;
            alu_ctrl.ex_mux_ctrl    = EX_MUX_PC4;
            alu_ctrl.pc_adder_src   = PC_ADDER_SRC_DIRECT;
            is_jump_instr = 1'b1;
            wb_ctrl.writeback_en = 1'b1;
        end
        OPCODE_BRANCH: begin
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_RS2;
            alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
            alu_ctrl.is_unsigned = (branch_funct_3_e'(funct_3) == BRCH_BLTU) || 
                                   (branch_funct_3_e'(funct_3) == BRCH_BGEU);
            is_branch_instr = 1'b1;
        end
        OPCODE_LOAD: begin
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            alu_ctrl.alu_mux_ctrl = ALU_MUX_ADDER;
            alu_ctrl.ex_mux_ctrl = EX_MUX_ALU;
            wb_ctrl.writeback_en = 1'b1;
            mem_ctrl.read_enable = 1'b1;
        end
        OPCODE_STORE: begin
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            alu_ctrl.alu_mux_ctrl = ALU_MUX_ADDER;
            alu_ctrl.ex_mux_ctrl = EX_MUX_ALU;
            mem_ctrl.write_enable = 1'b1;
        end
        OPCODE_IMM_ALU: begin
            alu_ctrl.ex_mux_ctrl   = EX_MUX_ALU;
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            alu_ctrl.is_unsigned  = alu_immediate_e'(funct_3) == ALU_SLTIU;
            alu_ctrl.shift_sign_ctrl = funct_7[5] ? SHIFTER_CTRL_SRA : SHIFTER_CTRL_SRL;
            wb_ctrl.writeback_en  = 1'b1;
            case (alu_immediate_e'(funct_3))
                ALU_ADDI:  alu_ctrl.alu_mux_ctrl = ALU_MUX_ADDER;
                ALU_SLLI:  alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                ALU_SLTI:  alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                ALU_SLTIU: alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                ALU_XORI:  begin
                    alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;   
                    alu_ctrl.logic_ctrl = LOGIC_XOR;
                end
                ALU_SRAI:  alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                ALU_ORI:   begin
                    alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;   
                    alu_ctrl.logic_ctrl = LOGIC_OR;
                end
                ALU_ANDI:  begin
                    alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;   
                    alu_ctrl.logic_ctrl = LOGIC_AND;
                end
                default:   alu_ctrl.alu_mux_ctrl = ALU_MUX_DEFAULT;
            endcase
        end
        OPCODE_REG_ALU: begin
            alu_ctrl.ex_mux_ctrl   = EX_MUX_ALU;
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_RS2;
            alu_ctrl.is_unsigned = (alu_register_e'(funct_3) == ALU_SLTU);
            alu_ctrl.adder_ctrl = ((alu_register_e'(funct_3) == ALU_ADD) && (funct_7[5] == 1'b0))
                                   ? ADDER_CTRL_ADD : ADDER_CTRL_SUB;
            alu_ctrl.shift_sign_ctrl = funct_7[5] ? SHIFTER_CTRL_SRA : SHIFTER_CTRL_SRL;
            wb_ctrl.writeback_en = 1'b1;
            if (funct_7 == MUL_TYPE_FUNCT7) begin
                alu_ctrl.ex_mux_ctrl = EX_MUX_MUL_HI;
                case (mul_type_e'(funct_3))
                    MUL_LOW: begin
                        alu_ctrl.ex_mux_ctrl = EX_MUX_MUL_LO;
                        alu_ctrl.mul_ctrl.upper_result = '0;
                        alu_ctrl.mul_ctrl.rs1_signed   = '0;
                        alu_ctrl.mul_ctrl.rs2_signed   = '0;
                    end
                    MUL_HIGH_SIGNED: begin
                        alu_ctrl.mul_ctrl.upper_result = '1;
                        alu_ctrl.mul_ctrl.rs1_signed   = '1;
                        alu_ctrl.mul_ctrl.rs2_signed   = '1;
                    end
                    MUL_HIGH_SIGNED_UNSIGNED: begin
                        alu_ctrl.is_unsigned           = '1;
                        alu_ctrl.mul_ctrl.upper_result = '1;
                        alu_ctrl.mul_ctrl.rs1_signed   = '1;
                        alu_ctrl.mul_ctrl.rs2_signed   = '0;
                    end
                    MUL_HIGH_UNSIGNED: begin
                        alu_ctrl.is_unsigned           = '1;
                        alu_ctrl.mul_ctrl.upper_result = '1;
                        alu_ctrl.mul_ctrl.rs1_signed   = '0;
                        alu_ctrl.mul_ctrl.rs2_signed   = '0;
                    end
                    default: begin
                        if_id_traps.illegal_instruction = 1'b1;
                    end
                endcase
            end else begin
                case (alu_register_e'(funct_3))
                    ALU_ADD:  alu_ctrl.alu_mux_ctrl = ALU_MUX_ADDER;
                    ALU_SLL:  alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                    ALU_SLT:  alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                    ALU_SLTU: alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                    ALU_XOR:  begin
                        alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                        alu_ctrl.logic_ctrl = LOGIC_XOR;
                    end
                    ALU_SRL:  alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                    ALU_OR:   begin
                        alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                        alu_ctrl.logic_ctrl = LOGIC_OR;
                    end
                    ALU_AND:  begin
                        alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                        alu_ctrl.logic_ctrl = LOGIC_AND;
                    end
                    default:  alu_ctrl.alu_mux_ctrl = ALU_MUX_DEFAULT;
                endcase
            end
        end
        OPCODE_FENCE: begin
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_DONT_CARE;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_DONT_CARE;
            if_id_traps.illegal_instruction = 1'b1; // Not implemented yet
        end
        OPCODE_SYSTEM: begin
            case (system_funct3_e'(funct_3))
                SYS3_OTHER: begin
                    case (system_funct12_e'(funct_12))
                        SYS12_MRET: begin
                            if_id_traps.mret_instruction = 1'b1;
                        end
                        SYS12_WFI: begin
                            if_id_traps.illegal_instruction = 1'b1;
                        end
                        SYS12_ECALL: begin
                            if_id_traps.ecall_instruction = 1'b1;
                        end
                        SYS12_EBREAK: begin
                            if_id_traps.illegal_instruction = 1'b1;
                        end
                        default: begin
                            if_id_traps.illegal_instruction = 1'b1;
                        end
                    endcase
                end
                SYS3_CSRRW: begin
                    alu_ctrl.alu_left_src    = ALU_LEFT_SRC_RS1;
                    alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_ZERO;
                    alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl      = LOGIC_OR;
                    alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_CSR;
                    wb_ctrl.writeback_en     = 1'b1;
                    wb_ctrl.csr_writeback_en = 1'b1;
                    wb_ctrl.csr_read         = 1'b1;
                end
                SYS3_CSRRC: begin
                    alu_ctrl.alu_left_src    = ALU_LEFT_SRC_RS1;
                    alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_CSR;
                    alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl      = LOGIC_CLEAR;
                    alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_CSR;
                    wb_ctrl.writeback_en     = 1'b1;
                    wb_ctrl.csr_read         = 1'b1;
                    wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                SYS3_CSRRS: begin
                    alu_ctrl.alu_left_src    = ALU_LEFT_SRC_RS1;
                    alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_CSR;
                    alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl      = LOGIC_OR;
                    alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_CSR;
                    wb_ctrl.writeback_en     = 1'b1;
                    wb_ctrl.csr_read         = 1'b1;
                    wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                SYS3_CSRRWI: begin
                    alu_ctrl.alu_left_src    = ALU_LEFT_SRC_IMM;
                    alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_ZERO;
                    alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl      = LOGIC_OR;
                    alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_CSR;
                    wb_ctrl.writeback_en     = 1'b1;
                    wb_ctrl.csr_read         = 1'b1;
                    wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                SYS3_CSRRSI: begin
                    alu_ctrl.alu_left_src    = ALU_LEFT_SRC_IMM;
                    alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_CSR;
                    alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl      = LOGIC_OR;
                    alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_CSR;
                    wb_ctrl.writeback_en     = 1'b1;
                    wb_ctrl.csr_read         = 1'b1;
                    wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                SYS3_CSRRCI: begin
                    alu_ctrl.alu_left_src    = ALU_LEFT_SRC_IMM;
                    alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_CSR;
                    alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl      = LOGIC_CLEAR;
                    alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_CSR;
                    wb_ctrl.writeback_en     = 1'b1;
                    wb_ctrl.csr_read         = 1'b1;
                    wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                default: begin
                    if_id_traps.illegal_instruction = 1'b1;
                end
            endcase
        end
        default: begin
            if_id_traps.illegal_instruction = 1'b1;
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_DONT_CARE;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_DONT_CARE;
            wb_ctrl.writeback_en = 1'b0;
        end
    endcase

    unique case ({is_branch_instr, is_jump_instr})
        2'b00:  branch_cmp_type = BRANCH_CMP_FALSE;
        2'b01:  branch_cmp_type = BRANCH_CMP_TRUE;
        2'b10:  branch_cmp_type = branch_cmp_type_e'({1'b0, funct_3[2], funct_3[0]});
        2'b11:  branch_cmp_type = BRANCH_CMP_FALSE; // error
    endcase

    unique case (alu_ctrl.alu_left_src)
        ALU_LEFT_SRC_ZERO:  id_left_op = '0;
        ALU_LEFT_SRC_IMM:   id_left_op = immediate_bits;
        ALU_LEFT_SRC_PC:    id_left_op = fetch_regs.fetch_pc;
        ALU_LEFT_SRC_RS1:   id_left_op = rs1_reg_mux;
    endcase

    unique case (alu_ctrl.alu_right_src)
        ALU_RIGHT_SRC_ZERO:  id_right_op = '0;
        ALU_RIGHT_SRC_IMM:   id_right_op = immediate_bits;
        ALU_RIGHT_SRC_CSR:   id_right_op = csr_read_value;
        ALU_RIGHT_SRC_RS2:   id_right_op = rs2_reg_mux;
    endcase

    csr_wb_stall = csr_instruction && (
        csr_writeback_hazard(decode_regs.wb_ctrl, csr_address) || 
        csr_writeback_hazard(execute_regs.wb_ctrl, csr_address));

    csr_read_stall = csr_read_hazard(decode_regs.wb_ctrl, rs1_reg_select) || 
                     csr_read_hazard(execute_regs.wb_ctrl, rs1_reg_select);

    id_uses_rs1 = alu_ctrl.alu_left_src  == ALU_LEFT_SRC_RS1;
    id_uses_rs2 = (alu_ctrl.alu_right_src == ALU_RIGHT_SRC_RS2) || (mem_ctrl.write_enable);

    load_use_stall = decode_regs.mem_ctrl.read_enable && (
                     (id_uses_rs1 && register_writeback_hazard(decode_regs.wb_ctrl, rs1_reg_select)) || 
                     (id_uses_rs2 && register_writeback_hazard(decode_regs.wb_ctrl, rs2_reg_select)));

    if (alu_ctrl.alu_left_src  == ALU_LEFT_SRC_RS1) begin
        if (register_writeback_hazard(decode_regs.wb_ctrl, rs1_reg_select)) begin
            alu_ctrl.alu_left_mux = ALU_LEFT_MUX_FWD_EX;
        end else if (register_writeback_hazard(execute_regs.wb_ctrl, rs1_reg_select)) begin
            alu_ctrl.alu_left_mux = ALU_LEFT_MUX_FWD_MEM;
        end
    end

    if (alu_ctrl.alu_right_src == ALU_RIGHT_SRC_RS2) begin
        if (register_writeback_hazard(decode_regs.wb_ctrl, rs2_reg_select)) begin
            alu_ctrl.alu_right_mux     = ALU_RIGHT_MUX_FWD_EX;
        end else if (register_writeback_hazard(execute_regs.wb_ctrl, rs2_reg_select)) begin
            alu_ctrl.alu_right_mux     = ALU_RIGHT_MUX_FWD_MEM;
        end
    end

    if (alu_ctrl.pc_adder_src == PC_ADDER_SRC_DIRECT) begin
        if (register_writeback_hazard(decode_regs.wb_ctrl, rs1_reg_select)) begin
            alu_ctrl.pc_adder_src = PC_ADDER_SRC_FWD_EX;
        end else if (register_writeback_hazard(execute_regs.wb_ctrl, rs1_reg_select)) begin
            alu_ctrl.pc_adder_src = PC_ADDER_SRC_FWD_MEM;
        end
    end

    // Store is a special case: ALU gets RS1 + Immediate, and we forward RS2 to the LSU.
    if (mem_ctrl.write_enable) begin
        if (register_writeback_hazard(decode_regs.wb_ctrl, rs2_reg_select)) begin
            alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_FWD_EX;
        end else if (register_writeback_hazard(execute_regs.wb_ctrl, rs2_reg_select)) begin
            alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_FWD_MEM;
        end
    end

    csr_stall = wb_ctrl.csr_read && !csr_response_ready;
    decode_stall = load_use_stall || csr_wb_stall || csr_read_stall || csr_stall;

    // Simplify forwarding mux logic for later stages
    // TODO: refactor this to use a more elegant solution
    if (wb_ctrl.rd_reg_select == '0) begin
        wb_ctrl.writeback_en = 1'b0;
    end

    if (if_id_traps.illegal_instruction) begin
        wb_ctrl.writeback_en = 1'b0;
    end
end

// Static branch predictor:
// - Backwards always predicted as taken
// - Forwards always predicted as not taken
always_comb begin
    logic [31:0] address_sum;
    logic branch_valid, branch_backwards;
    branch_backwards = instr[31]; // MSB of sign-extended immediate (branch displacement)
    branch_valid     = fetch_regs.valid && is_branch_instr;

    branch_redirect_predicted = '0; //branch_valid && branch_backwards;
    address_sum               = fetch_regs.fetch_pc + immediate_bits;
    branch_pc_predicted       = {address_sum[31:1], 1'b0};
end

always_ff @(posedge clk) begin
    logic is_valid;
    is_valid = fetch_regs.valid && !(decode_stall || flush_id_stage);

    // TODO: handle  if_id_traps.illegal_instruction

    if (!rst_n) begin
        decode_regs.valid <= '0;
        decode_regs.branch_cmp_type <= BRANCH_CMP_FALSE;
        decode_regs.wb_ctrl.writeback_en <= '0;
        decode_regs.wb_ctrl.csr_writeback_en <= '0;
    end else if (memory_stall) begin
        decode_regs <= decode_regs;
    end else begin
        // Data path
        decode_regs.left_op                <= id_left_op;
        decode_regs.right_op               <= id_right_op;
        decode_regs.rs2_csr_reg            <= (alu_ctrl.ex_store_mux_ctrl == EX_STORE_MUX_CSR) ? csr_read_value : rs2_reg_mux;
        decode_regs.current_pc             <= fetch_regs.fetch_pc;
        decode_regs.immediate              <= immediate_bits;
        decode_regs.rs1_index              <= rs1_reg_select;
        decode_regs.rs2_index              <= rs2_reg_select;

        // Control path
        decode_regs.valid                  <= is_valid;
        decode_regs.funct_3                <= funct_3;
        decode_regs.alu_ctrl               <= alu_ctrl;
        decode_regs.branch_cmp_type        <= (is_valid & !if_id_traps.illegal_instruction) ? branch_cmp_type : BRANCH_CMP_FALSE;
        decode_regs.mem_ctrl               <= mem_ctrl;
        decode_regs.wb_ctrl                <= wb_ctrl;
        // TODO: refactor this
        decode_regs.wb_ctrl.writeback_en     <= wb_ctrl.writeback_en && is_valid;
        decode_regs.wb_ctrl.csr_writeback_en <= wb_ctrl.csr_writeback_en && is_valid;

        decode_regs.if_id_traps            <= if_id_traps;
        decode_regs.branch_redirect_predicted <= branch_redirect_predicted;
    end
end


///////////////////////////////////////////////////////////////////////////////
// Stage 3: Execute
///////////////////////////////////////////////////////////////////////////////
logic [63:0] multiplier_full_result;
logic [31:0] mul_result;
logic [31:0] alu_left, alu_right, rs2_store_value, pc_adder_left;
logic [31:0] logic_result, shifter_result, adder_sum, alu_result, ex_result;
logic left_sign, right_sign;
logic negative_flag;
logic cmp_less_than;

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
        EX_STORE_MUX_CSR, EX_STORE_MUX_DIRECT: begin
            rs2_store_value = decode_regs.rs2_csr_reg;
        end
        EX_STORE_MUX_FWD_EX: begin
            rs2_store_value = execute_regs.exec_result;
        end
        EX_STORE_MUX_FWD_MEM: begin
            rs2_store_value = memory_regs.writeback_data;
        end
    endcase

    left_sign  = decode_regs.alu_ctrl.is_unsigned ? 1'b0 : alu_left[31];
    right_sign = decode_regs.alu_ctrl.is_unsigned ? 1'b0 : alu_right[31];
end

// Multiplier
always_comb begin
    logic [32:0] multiplier_left, multiplier_right;
    multiplier_left  = {left_sign ? alu_left[31] : 1'b0, alu_left};
    multiplier_right = {right_sign ? alu_right[31] : 1'b0, alu_right};

    multiplier_full_result = '0; //$signed(multiplier_left) * $signed(multiplier_right);
end

// Shifter and Logic units
always_comb begin
    logic is_arithmetic;
    is_arithmetic = decode_regs.alu_ctrl.shift_sign_ctrl == SHIFTER_CTRL_SRA;

    case (alu_logic_e'(decode_regs.alu_ctrl.logic_ctrl))
        LOGIC_XOR:   logic_result = alu_left ^ alu_right;
        LOGIC_LUI:   logic_result = decode_regs.immediate;
        LOGIC_OR:    logic_result = alu_left | alu_right;
        LOGIC_AND:   logic_result = alu_left & alu_right;
        LOGIC_CLEAR: logic_result = ~alu_left & alu_right;
        default:     logic_result = '0;
    endcase

    case (alu_shift_e'(decode_regs.funct_3[2]))
        SHIFT_LEFT: begin
            shifter_result = alu_left << alu_right[4:0];
        end
        SHIFT_RIGHT: begin
            if (is_arithmetic) begin
                shifter_result = $signed(alu_left) >>> alu_right[4:0];
            end else begin
                shifter_result = alu_left >> alu_right[4:0];
            end
        end
        default: begin
            shifter_result = '0;
        end
    endcase
end

// Datapath Adder 
always_comb begin
    logic is_subtract;
    logic [32:0] adder_left, adder_right, carry_in, adder_result;  // 1 extra bit for carry-out

    is_subtract = decode_regs.alu_ctrl.adder_ctrl == ADDER_CTRL_SUB;

    // Datapath Adder
    adder_left  = {left_sign, alu_left};
    adder_right = {right_sign, alu_right};
    carry_in = {32'b0, is_subtract};
    adder_result = adder_left + (is_subtract ? ~adder_right : adder_right) + carry_in;
    negative_flag = adder_result[32];

    adder_sum = adder_result[31:0];
end

// Comparator and PC Adder / Branch Decision (read by earlier stages)
// Use the comparator for both branches and SLT instructions
// TODO: can we improve timing by using a separate comparator for SLT, SLTU, etc?
always_comb begin
    logic [32:0] cmp_wide_left, cmp_wide_right;
    logic [31:0] base_address, address_sum;
    logic equal_flag;
    logic compare_result;

    equal_flag     = alu_left == alu_right;
    cmp_wide_left  = {left_sign, alu_left};
    cmp_wide_right = {right_sign, alu_right};
    cmp_less_than  = $signed(cmp_wide_left) < $signed(cmp_wide_right);

    unique case (branch_cmp_type_e'(decode_regs.branch_cmp_type))
        BRANCH_CMP_EQ:    compare_result = equal_flag;
        BRANCH_CMP_NE:    compare_result = ~equal_flag;
        BRANCH_CMP_LT:    compare_result = cmp_less_than;
        BRANCH_CMP_GE:    compare_result = ~cmp_less_than;
        BRANCH_CMP_TRUE:  compare_result = 1'b1;
        BRANCH_CMP_FALSE: compare_result = 1'b0;
        BRANCH_CMP_RSVD6: compare_result = 1'b0;
        BRANCH_CMP_RSVD7: compare_result = 1'b0;
    endcase

    address_sum = pc_adder_left[31:0] + decode_regs.immediate[31:0];
    branch_pc = {address_sum[31:1], 1'b0};

    branch_redirect_taken = compare_result && !decode_regs.branch_redirect_predicted;

    // Only handles the case where the branch is predicted as taken but it was not taken.
    // branch_redirect_mispredicted = !branch_taken && decode_regs.branch_redirect_predicted;
    branch_redirect_mispredicted = '0;
end

// ALU Result Muxes. The multiplier is separated from the ALU because it is
// on the critical path.
always_comb begin
    unique case (alu_mux_e'(decode_regs.alu_ctrl.alu_mux_ctrl))
        ALU_MUX_COMPARE:  alu_result = {31'b0, cmp_less_than};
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
    if (!rst_n) begin
        execute_regs.valid <= '0;
        execute_regs.wb_ctrl.writeback_en <= '0;
        execute_regs.wb_ctrl.csr_writeback_en <= '0;
    end else if (memory_stall) begin
        execute_regs <= execute_regs;
    end else begin
        // Result from ALU, MUL, or PC+4
        execute_regs.exec_result      <= ex_result;
        // Forward unmodified rs2 for store instructions
        execute_regs.rs2_csr_reg      <= rs2_store_value;
        execute_regs.current_pc       <= decode_regs.current_pc;
        execute_regs.rs2_index        <= decode_regs.rs2_index;

        execute_regs.valid            <= decode_regs.valid && !flush_ex_stage;
        execute_regs.funct_3          <= decode_regs.funct_3;
        execute_regs.mem_ctrl         <= decode_regs.mem_ctrl;
        execute_regs.mem_ctrl.write_enable <= decode_regs.mem_ctrl.write_enable && !flush_ex_stage;
        execute_regs.mem_ctrl.read_enable <= decode_regs.mem_ctrl.read_enable && !flush_ex_stage;
        execute_regs.wb_ctrl          <= decode_regs.wb_ctrl;
        // TODO: refactor this
        execute_regs.wb_ctrl.writeback_en <= decode_regs.wb_ctrl.writeback_en && !flush_ex_stage;
        execute_regs.wb_ctrl.csr_writeback_en <= decode_regs.wb_ctrl.csr_writeback_en && !flush_ex_stage;

        execute_regs.if_id_traps      <= decode_regs.if_id_traps;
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
assign mem_stage_is_store  = execute_regs.valid && execute_regs.mem_ctrl.write_enable;
assign mem_stage_is_load   = execute_regs.valid && execute_regs.mem_ctrl.read_enable;
assign mem_response_ready  = (mem_stage_is_store && wr_ack) || (mem_stage_is_load && rd_valid);
assign mem_fault           = (mem_stage_is_store && store_fault_prev) || (mem_stage_is_load && load_fault_prev);
assign valid = mem_stage_is_store || mem_stage_is_load;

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
    end else if (!execute_regs.valid || !(execute_regs.mem_ctrl.read_enable || execute_regs.mem_ctrl.write_enable)) begin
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
    if (!rst_n) begin
        memory_regs.valid <= '0;
        memory_regs.wb_ctrl.writeback_en <= '0;
        memory_regs.wb_ctrl.csr_writeback_en <= '0;
        load_fault_prev <= '0;
        store_fault_prev <= '0;
    end else if (memory_stall) begin
        memory_regs <= memory_regs;
    end else if (!memory_stall) begin
        memory_regs.writeback_data  <= mem_result_mux;

        memory_regs.valid            <= execute_regs.valid && !exception_entry; // Skip WB for an instruction that caused a trap
        memory_regs.wb_ctrl          <= execute_regs.wb_ctrl;
        // TODO: refactor this
        memory_regs.wb_ctrl.writeback_en     <= execute_regs.wb_ctrl.writeback_en && !exception_entry;
        memory_regs.wb_ctrl.csr_writeback_en <= execute_regs.wb_ctrl.csr_writeback_en && !exception_entry;

        load_fault_prev <= load_fault;
        store_fault_prev <= store_fault;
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