module rv32_decoder(
    input   logic [31:0] instruction,

    output  logic [31:0]      immediate_bits,
    output  logic [11:0]      csr_address,
    output  AluControls       alu_ctrl,
    output  MemoryControls    mem_ctrl,
    output  WritebackControls wb_ctrl,
    output  branch_cmp_type_e branch_cmp_type,
    output  logic             is_branch_instr,
    output  logic             csr_instruction,
    output  logic             illegal_instruction,
    output  logic             ecall_instruction,
    output  logic             mret_instruction
);

// Instruction fields
logic [6:0] opcode;
logic [2:0] funct_3;
logic [6:0] funct_7;
logic [11:0] funct_12;
logic [4:0] rs1_reg_select, rs2_reg_select;
logic is_jump_instr; // Temporary use during decode

assign opcode          = instruction[6:0];
assign funct_3         = instruction[14:12];
assign funct_7         = instruction[31:25];
assign funct_12        = instruction[31:20];
assign rs1_reg_select  = instruction[19:15];
assign rs2_reg_select  = instruction[24:20];
assign csr_instruction = (opcode == OPCODE_SYSTEM && funct_3 != system_funct3_e'(SYS3_OTHER));

// Construct the immediate value
always_comb begin
    logic [31:0] instr;
    instr = instruction;

    case (opcode_e'(opcode))
        default:         immediate_bits = {instr[31:12], 12'h000};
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
    endcase
end

// Decode instruction, set controls
always_comb begin
    alu_ctrl               = '0;
    // EX stage outputs
    alu_ctrl.alu_mux_ctrl  = ALU_MUX_DEFAULT;
    alu_ctrl.ex_mux_ctrl   = EX_MUX_DEFAULT;
    alu_ctrl.pc_adder_src  = PC_ADDER_SRC_DEFAULT;
    // EX stage inputs
    alu_ctrl.alu_left_mux  = ALU_LEFT_MUX_DIRECT;
    alu_ctrl.alu_left_src  = ALU_LEFT_SRC_DEFAULT;
    alu_ctrl.alu_right_mux = ALU_RIGHT_MUX_DIRECT;
    alu_ctrl.alu_right_src = ALU_RIGHT_SRC_DEFAULT;
    alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_DIRECT;
    // Optimization (default to most frequently used)
    alu_ctrl.logic_ctrl    = LOGIC_OR;
    alu_ctrl.adder_ctrl    = ADDER_CTRL_ADD;
    alu_ctrl.pc_adder_src  = PC_ADDER_SRC_CURR_PC;
    // Control defaults
    is_branch_instr       = '0;
    is_jump_instr         = '0;
    mem_ctrl              = '0;
    wb_ctrl               = '0;
    csr_address           = instruction[31:20];
    wb_ctrl.csr_address   = csr_address;
    wb_ctrl.rd_reg_select = instruction[11:7];
    illegal_instruction   = '0;
    ecall_instruction     = '0;
    mret_instruction      = '0;

    // TODO: can we pass funct_7[5] instead of this bit?
    alu_ctrl.shift_sign_ctrl = funct_7[5] ? SHIFTER_CTRL_SRA : SHIFTER_CTRL_SRL;

    // Decode Opcode and set controls/operands
    case (opcode_e'(opcode))
        OPCODE_LUI: begin
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_IMM;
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
            alu_ctrl.alu_mux_ctrl  = ALU_MUX_DEFAULT;
            alu_ctrl.ex_mux_ctrl   = EX_MUX_PC4;
            is_jump_instr = 1'b1;
            wb_ctrl.writeback_en = 1'b1;
        end
        OPCODE_JALR: begin
            // JALR uses the PC Adder; re-use left op to save pipeline space
            alu_ctrl.alu_left_src   = ALU_LEFT_SRC_RS1;
            alu_ctrl.ex_mux_ctrl    = EX_MUX_PC4;
            alu_ctrl.pc_adder_src   = PC_ADDER_SRC_DIRECT;
            is_jump_instr = 1'b1;
            wb_ctrl.writeback_en = 1'b1;
        end
        OPCODE_BRANCH: begin
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_RS2;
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
            wb_ctrl.writeback_en  = 1'b1;
            case (alu_immediate_e'(funct_3))
                ALU_ADDI:  alu_ctrl.alu_mux_ctrl = ALU_MUX_ADDER;
                ALU_SLLI:  alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                ALU_SLTI:  alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                ALU_SLTIU: alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                ALU_XORI:  begin
                    alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl   = LOGIC_XOR;
                end
                ALU_SRAI:  alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                ALU_ORI:   begin
                    alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl   = LOGIC_OR;
                end
                ALU_ANDI:  begin
                    alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl   = LOGIC_AND;
                end
                default:   alu_ctrl.alu_mux_ctrl = ALU_MUX_DEFAULT;
            endcase
        end
        OPCODE_REG_ALU: begin
            alu_ctrl.ex_mux_ctrl   = EX_MUX_ALU;
            alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            alu_ctrl.alu_right_src = ALU_RIGHT_SRC_RS2;
            alu_ctrl.adder_ctrl = funct_7[5] ? ADDER_CTRL_SUB : ADDER_CTRL_ADD;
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
                        alu_ctrl.mul_ctrl.upper_result = '1;
                        alu_ctrl.mul_ctrl.rs1_signed   = '1;
                        alu_ctrl.mul_ctrl.rs2_signed   = '0;
                    end
                    MUL_HIGH_UNSIGNED: begin
                        alu_ctrl.mul_ctrl.upper_result = '1;
                        alu_ctrl.mul_ctrl.rs1_signed   = '0;
                        alu_ctrl.mul_ctrl.rs2_signed   = '0;
                    end
                    default: begin
                        illegal_instruction = 1'b1;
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
                        alu_ctrl.logic_ctrl   = LOGIC_XOR;
                    end
                    ALU_SRL:  alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                    ALU_OR:   begin
                        alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                        alu_ctrl.logic_ctrl   = LOGIC_OR;
                    end
                    ALU_AND:  begin
                        alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                        alu_ctrl.logic_ctrl   = LOGIC_AND;
                    end
                    default:  alu_ctrl.alu_mux_ctrl = ALU_MUX_DEFAULT;
                endcase
            end
        end
        OPCODE_FENCE: begin
            illegal_instruction = 1'b1; // Not implemented yet
        end
        OPCODE_SYSTEM: begin
            case (system_funct3_e'(funct_3))
                SYS3_OTHER: begin
                    case (system_funct12_e'(funct_12))
                        SYS12_MRET: begin
                            mret_instruction = 1'b1;
                        end
                        SYS12_WFI: begin
                            illegal_instruction = 1'b1;
                        end
                        SYS12_ECALL: begin
                            ecall_instruction = 1'b1;
                        end
                        SYS12_EBREAK: begin
                            illegal_instruction = 1'b1;
                        end
                        default: begin
                            illegal_instruction = 1'b1;
                        end
                    endcase
                end
                SYS3_CSRRW: begin
                    alu_ctrl.alu_left_src    = ALU_LEFT_SRC_RS1;
                    alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_ZERO;
                    alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    alu_ctrl.logic_ctrl      = LOGIC_OR;
                    alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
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
                    wb_ctrl.writeback_en     = 1'b1;
                    wb_ctrl.csr_read         = 1'b1;
                    wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                default: begin
                    illegal_instruction = 1'b1;
                end
            endcase
        end
        default: begin
            illegal_instruction = 1'b1;
            wb_ctrl.writeback_en = 1'b0;
        end
    endcase

    unique case ({is_branch_instr, is_jump_instr})
        2'b00:  branch_cmp_type = BRANCH_CMP_FALSE;
        2'b01:  branch_cmp_type = BRANCH_CMP_TRUE;
        2'b10:  branch_cmp_type = branch_cmp_type_e'(funct_3);
        2'b11:  branch_cmp_type = BRANCH_CMP_FALSE; // error
    endcase

    // Simplify forwarding mux logic for later stages
    // TODO: refactor this to use a more elegant solution
    if (wb_ctrl.rd_reg_select == '0) begin
        wb_ctrl.writeback_en = 1'b0;
    end

    if (illegal_instruction) begin
        wb_ctrl.writeback_en = 1'b0;
    end
end

endmodule
