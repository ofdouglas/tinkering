package rv32_decode_pkg;
import RiscV_32_Definitions::*;

typedef struct packed {
    AluControls       alu_ctrl;
    MemoryControls    mem_ctrl;
    WritebackControls wb_ctrl;
    branch_cmp_type_e branch_cmp_type;
    logic             is_branch_instr;
    logic             illegal_instruction;
    logic             ecall_instruction;
    logic             mret_instruction;
} InstructionControls;

// Used combinationally by ID and at elaboration time to build the EX control ROM.
function automatic InstructionControls decode_controls(input logic [31:0] instruction);
    InstructionControls ctrl;
    logic [6:0] funct_7;
    logic [6:2] major_opcode;
    logic [2:0] funct_3;
    logic [11:0] funct_12;
    logic [4:0] rs1_reg_select;
    logic is_jump_instr;

    major_opcode = instruction[6:2];
    funct_3 = instruction[14:12];
    funct_7 = instruction[31:25];
    funct_12 = instruction[31:20];
    rs1_reg_select = instruction[19:15];
    ctrl.alu_ctrl               = '0;
    // EX stage outputs
    ctrl.alu_ctrl.alu_mux_ctrl  = ALU_MUX_DEFAULT;
    ctrl.alu_ctrl.ex_mux_ctrl   = EX_MUX_DEFAULT;
    ctrl.alu_ctrl.pc_adder_src  = PC_ADDER_SRC_DEFAULT;
    // EX stage inputs
    ctrl.alu_ctrl.alu_left_mux  = ALU_LEFT_MUX_DIRECT;
    ctrl.alu_ctrl.alu_left_src  = ALU_LEFT_SRC_DEFAULT;
    ctrl.alu_ctrl.alu_right_mux = ALU_RIGHT_MUX_DIRECT;
    ctrl.alu_ctrl.alu_right_src = ALU_RIGHT_SRC_DEFAULT;
    ctrl.alu_ctrl.ex_store_mux_ctrl = EX_STORE_MUX_DIRECT;
    // Optimization (default to most frequently used)
    ctrl.alu_ctrl.logic_ctrl    = LOGIC_OR;
    ctrl.alu_ctrl.adder_ctrl    = ADDER_CTRL_ADD;
    ctrl.alu_ctrl.pc_adder_src  = PC_ADDER_SRC_CURR_PC;
    // Control defaults
    ctrl.is_branch_instr       = '0;
    is_jump_instr         = '0;
    ctrl.mem_ctrl              = '0;
    ctrl.wb_ctrl               = '0;
    ctrl.wb_ctrl.csr_address   = instruction[31:20];
    ctrl.wb_ctrl.rd_reg_select = instruction[11:7];
    ctrl.illegal_instruction   = '0;
    ctrl.ecall_instruction     = '0;
    ctrl.mret_instruction      = '0;

    // TODO: can we pass funct_7[5] instead of this bit?
    ctrl.alu_ctrl.shift_sign_ctrl = funct_7[5] ? SHIFTER_CTRL_SRA : SHIFTER_CTRL_SRL;

    // Decode Opcode and set controls/operands
    case (opcode_e'(major_opcode))
        OPCODE_LUI: begin
            ctrl.alu_ctrl.alu_left_src  = ALU_LEFT_SRC_IMM;
            ctrl.alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            ctrl.alu_ctrl.alu_mux_ctrl  = ALU_MUX_LOGIC;
            ctrl.alu_ctrl.logic_ctrl    = LOGIC_LUI;
            ctrl.alu_ctrl.ex_mux_ctrl   = EX_MUX_ALU;
            ctrl.wb_ctrl.writeback_en   = 1'b1;
        end
        OPCODE_AUIPC: begin
            ctrl.alu_ctrl.alu_left_src  = ALU_LEFT_SRC_PC;
            ctrl.alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            ctrl.alu_ctrl.alu_mux_ctrl  = ALU_MUX_ADDER;
            ctrl.alu_ctrl.ex_mux_ctrl  = EX_MUX_ALU;
            ctrl.wb_ctrl.writeback_en = 1'b1;
        end
        OPCODE_JAL: begin
            ctrl.alu_ctrl.alu_mux_ctrl  = ALU_MUX_DEFAULT;
            ctrl.alu_ctrl.ex_mux_ctrl   = EX_MUX_PC4;
            is_jump_instr = 1'b1;
            ctrl.wb_ctrl.writeback_en = 1'b1;
        end
        OPCODE_JALR: begin
            // JALR uses the PC Adder; re-use left op to save pipeline space
            ctrl.alu_ctrl.alu_left_src   = ALU_LEFT_SRC_RS1;
            ctrl.alu_ctrl.ex_mux_ctrl    = EX_MUX_PC4;
            ctrl.alu_ctrl.pc_adder_src   = PC_ADDER_SRC_DIRECT;
            is_jump_instr = 1'b1;
            ctrl.wb_ctrl.writeback_en = 1'b1;
        end
        OPCODE_BRANCH: begin
            ctrl.alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            ctrl.alu_ctrl.alu_right_src = ALU_RIGHT_SRC_RS2;
            ctrl.is_branch_instr = 1'b1;
        end
        OPCODE_LOAD: begin
            ctrl.alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            ctrl.alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_ADDER;
            ctrl.alu_ctrl.ex_mux_ctrl = EX_MUX_ALU;
            ctrl.wb_ctrl.writeback_en = 1'b1;
            ctrl.mem_ctrl.read_enable = 1'b1;
            ctrl.mem_ctrl.rd_or_wr_enabled = 1'b1;
        end
        OPCODE_STORE: begin
            ctrl.alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            ctrl.alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_ADDER;
            ctrl.alu_ctrl.ex_mux_ctrl = EX_MUX_ALU;
            ctrl.mem_ctrl.write_enable = 1'b1;
            ctrl.mem_ctrl.rd_or_wr_enabled = 1'b1;
        end
        OPCODE_IMM_ALU: begin
            ctrl.alu_ctrl.ex_mux_ctrl   = EX_MUX_ALU;
            ctrl.alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            ctrl.alu_ctrl.alu_right_src = ALU_RIGHT_SRC_IMM;
            ctrl.wb_ctrl.writeback_en  = 1'b1;
            case (alu_immediate_e'(funct_3))
                ALU_ADDI:  ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_ADDER;
                ALU_SLLI:  ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                ALU_SLTI:  ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                ALU_SLTIU: ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                ALU_XORI:  begin
                    ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                    ctrl.alu_ctrl.logic_ctrl   = LOGIC_XOR;
                end
                ALU_SRAI:  ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                ALU_ORI:   begin
                    ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                    ctrl.alu_ctrl.logic_ctrl   = LOGIC_OR;
                end
                ALU_ANDI:  begin
                    ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                    ctrl.alu_ctrl.logic_ctrl   = LOGIC_AND;
                end
                default:   ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_DEFAULT;
            endcase
        end
        OPCODE_REG_ALU: begin
            ctrl.alu_ctrl.ex_mux_ctrl   = EX_MUX_ALU;
            ctrl.alu_ctrl.alu_left_src  = ALU_LEFT_SRC_RS1;
            ctrl.alu_ctrl.alu_right_src = ALU_RIGHT_SRC_RS2;
            ctrl.alu_ctrl.adder_ctrl = funct_7[5] ? ADDER_CTRL_SUB : ADDER_CTRL_ADD;
            ctrl.wb_ctrl.writeback_en = 1'b1;
            if (funct_7 == MUL_TYPE_FUNCT7) begin
                ctrl.alu_ctrl.ex_mux_ctrl = EX_MUX_MUL_HI;
                case (mul_type_e'(funct_3))
                    MUL_LOW: begin
                        ctrl.alu_ctrl.ex_mux_ctrl = EX_MUX_MUL_LO;
                        ctrl.alu_ctrl.mul_ctrl.upper_result = '0;
                        ctrl.alu_ctrl.mul_ctrl.rs1_signed   = '0;
                        ctrl.alu_ctrl.mul_ctrl.rs2_signed   = '0;
                    end
                    MUL_HIGH_SIGNED: begin
                        ctrl.alu_ctrl.mul_ctrl.upper_result = '1;
                        ctrl.alu_ctrl.mul_ctrl.rs1_signed   = '1;
                        ctrl.alu_ctrl.mul_ctrl.rs2_signed   = '1;
                    end
                    MUL_HIGH_SIGNED_UNSIGNED: begin
                        ctrl.alu_ctrl.mul_ctrl.upper_result = '1;
                        ctrl.alu_ctrl.mul_ctrl.rs1_signed   = '1;
                        ctrl.alu_ctrl.mul_ctrl.rs2_signed   = '0;
                    end
                    MUL_HIGH_UNSIGNED: begin
                        ctrl.alu_ctrl.mul_ctrl.upper_result = '1;
                        ctrl.alu_ctrl.mul_ctrl.rs1_signed   = '0;
                        ctrl.alu_ctrl.mul_ctrl.rs2_signed   = '0;
                    end
                    default: begin
                        ctrl.illegal_instruction = 1'b1;
                    end
                endcase
            end else begin
                case (alu_register_e'(funct_3))
                    ALU_ADD:  ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_ADDER;
                    ALU_SLL:  ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                    ALU_SLT:  ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                    ALU_SLTU: ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_COMPARE;
                    ALU_XOR:  begin
                        ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                        ctrl.alu_ctrl.logic_ctrl   = LOGIC_XOR;
                    end
                    ALU_SRL:  ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_SHIFT;
                    ALU_OR:   begin
                        ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                        ctrl.alu_ctrl.logic_ctrl   = LOGIC_OR;
                    end
                    ALU_AND:  begin
                        ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_LOGIC;
                        ctrl.alu_ctrl.logic_ctrl   = LOGIC_AND;
                    end
                    default:  ctrl.alu_ctrl.alu_mux_ctrl = ALU_MUX_DEFAULT;
                endcase
            end
        end
        OPCODE_FENCE: begin
            ctrl.illegal_instruction = 1'b1; // Not implemented yet
        end
        OPCODE_SYSTEM: begin
            case (system_funct3_e'(funct_3))
                SYS3_OTHER: begin
                    case (system_funct12_e'(funct_12))
                        SYS12_MRET: begin
                            ctrl.mret_instruction = 1'b1;
                        end
                        SYS12_WFI: begin
                            ctrl.illegal_instruction = 1'b1;
                        end
                        SYS12_ECALL: begin
                            ctrl.ecall_instruction = 1'b1;
                        end
                        SYS12_EBREAK: begin
                            ctrl.illegal_instruction = 1'b1;
                        end
                        default: begin
                            ctrl.illegal_instruction = 1'b1;
                        end
                    endcase
                end
                SYS3_CSRRW: begin
                    ctrl.alu_ctrl.alu_left_src    = ALU_LEFT_SRC_RS1;
                    ctrl.alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_ZERO;
                    ctrl.alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    ctrl.alu_ctrl.logic_ctrl      = LOGIC_OR;
                    ctrl.alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    ctrl.wb_ctrl.writeback_en     = 1'b1;
                    ctrl.wb_ctrl.csr_writeback_en = 1'b1;
                    ctrl.wb_ctrl.csr_read         = 1'b1;
                end
                SYS3_CSRRC: begin
                    ctrl.alu_ctrl.alu_left_src    = ALU_LEFT_SRC_RS1;
                    ctrl.alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_CSR;
                    ctrl.alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    ctrl.alu_ctrl.logic_ctrl      = LOGIC_CLEAR;
                    ctrl.alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    ctrl.wb_ctrl.writeback_en     = 1'b1;
                    ctrl.wb_ctrl.csr_read         = 1'b1;
                    ctrl.wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                SYS3_CSRRS: begin
                    ctrl.alu_ctrl.alu_left_src    = ALU_LEFT_SRC_RS1;
                    ctrl.alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_CSR;
                    ctrl.alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    ctrl.alu_ctrl.logic_ctrl      = LOGIC_OR;
                    ctrl.alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    ctrl.wb_ctrl.writeback_en     = 1'b1;
                    ctrl.wb_ctrl.csr_read         = 1'b1;
                    ctrl.wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                SYS3_CSRRWI: begin
                    ctrl.alu_ctrl.alu_left_src    = ALU_LEFT_SRC_IMM;
                    ctrl.alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_ZERO;
                    ctrl.alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    ctrl.alu_ctrl.logic_ctrl      = LOGIC_OR;
                    ctrl.alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    ctrl.wb_ctrl.writeback_en     = 1'b1;
                    ctrl.wb_ctrl.csr_read         = 1'b1;
                    ctrl.wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                SYS3_CSRRSI: begin
                    ctrl.alu_ctrl.alu_left_src    = ALU_LEFT_SRC_IMM;
                    ctrl.alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_CSR;
                    ctrl.alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    ctrl.alu_ctrl.logic_ctrl      = LOGIC_OR;
                    ctrl.alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    ctrl.wb_ctrl.writeback_en     = 1'b1;
                    ctrl.wb_ctrl.csr_read         = 1'b1;
                    ctrl.wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                SYS3_CSRRCI: begin
                    ctrl.alu_ctrl.alu_left_src    = ALU_LEFT_SRC_IMM;
                    ctrl.alu_ctrl.alu_right_src   = ALU_RIGHT_SRC_CSR;
                    ctrl.alu_ctrl.alu_mux_ctrl    = ALU_MUX_LOGIC;
                    ctrl.alu_ctrl.logic_ctrl      = LOGIC_CLEAR;
                    ctrl.alu_ctrl.ex_mux_ctrl     = EX_MUX_ALU;
                    ctrl.wb_ctrl.writeback_en     = 1'b1;
                    ctrl.wb_ctrl.csr_read         = 1'b1;
                    ctrl.wb_ctrl.csr_writeback_en = (rs1_reg_select == '0) ? 1'b0 : 1'b1;
                end
                default: begin
                    ctrl.illegal_instruction = 1'b1;
                end
            endcase
        end
        default: begin
            ctrl.illegal_instruction = 1'b1;
            ctrl.wb_ctrl.writeback_en = 1'b0;
        end
    endcase

    unique case ({ctrl.is_branch_instr, is_jump_instr})
        2'b00:  ctrl.branch_cmp_type = BRANCH_CMP_FALSE;
        2'b01:  ctrl.branch_cmp_type = BRANCH_CMP_TRUE;
        2'b10:  ctrl.branch_cmp_type = branch_cmp_type_e'(funct_3);
        2'b11:  ctrl.branch_cmp_type = BRANCH_CMP_FALSE; // error
    endcase

    // Simplify forwarding mux logic for later stages
    // TODO: refactor this to use a more elegant solution
    if (ctrl.wb_ctrl.rd_reg_select == '0) begin
        ctrl.wb_ctrl.writeback_en = 1'b0;
    end

    if (ctrl.illegal_instruction) begin
        ctrl.wb_ctrl.writeback_en = 1'b0;
    end
    return ctrl;
endfunction

endpackage

module rv32_decoder import RiscV_32_Definitions::*; (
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
logic [6:2] major_opcode;
logic [2:0] funct_3;
logic [4:0] rs1_reg_select;

assign major_opcode    = instruction[6:2];
assign funct_3         = instruction[14:12];
assign rs1_reg_select  = instruction[19:15];
assign csr_instruction = (major_opcode == OPCODE_SYSTEM) && (funct_3 != system_funct3_e'(SYS3_OTHER));

// Construct the immediate value
always_comb begin
    logic [31:0] instr;
    instr = instruction;

    case (opcode_e'(major_opcode))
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

rv32_decode_pkg::InstructionControls controls;
assign controls = rv32_decode_pkg::decode_controls(instruction);
assign csr_address = instruction[31:20];
assign alu_ctrl = controls.alu_ctrl;
assign mem_ctrl = controls.mem_ctrl;
assign wb_ctrl = controls.wb_ctrl;
assign is_branch_instr = controls.is_branch_instr;
assign branch_cmp_type = controls.branch_cmp_type;
assign illegal_instruction = controls.illegal_instruction;
assign ecall_instruction = controls.ecall_instruction;
assign mret_instruction = controls.mret_instruction;

endmodule

// Synchronous control ROM. Its read port is the ID/EX pipeline register.
module rv32_decoder_bram import RiscV_32_Definitions::*; (
    input  logic clk,
    input  logic enable,
    input  logic issue,
    input  logic predict_taken,
    input  logic [31:0] instruction,
    output DecodeRomWord controls
);
    // All implemented major opcodes end in 11. Major opcode 11111 is unused
    // and decodes to no branch or memory access on a bubble or reset.
    typedef struct packed {
        logic [4:0] major_opcode;
        logic [2:0] funct3;
        logic       multiply;
    } DecodeAddress;
    localparam DecodeAddress BUBBLE = '{5'b11111, 3'd0, 1'b0};
    localparam int DEPTH = 1 << $bits(DecodeAddress);
    DecodeAddress address;
    logic [$bits(DecodeRomWord)-1:0] rom_data;

    always_comb begin
        address.major_opcode = instruction[6:2];
        // Conditional branch funct3 pairs differ only in bit 0. Select the
        // opposite comparison in the table when ID predicts the branch taken.
        address.funct3 = {instruction[14:13], instruction[12] ^ predict_taken};
        address.multiply = instruction[31:25] == MUL_TYPE_FUNCT7;
    end

    function automatic DecodeRomWord make_word(input DecodeAddress index);
        rv32_decode_pkg::InstructionControls decoded;
        logic [31:0] instr;
        DecodeRomWord word;
        instr = '0;
        instr[6:0] = {index.major_opcode, 2'b11};
        instr[14:12] = index.funct3;
        instr[31:25] = index.multiply ? MUL_TYPE_FUNCT7 : 7'd0;
        decoded = rv32_decode_pkg::decode_controls(instr);
        word.alu_mux_ctrl = decoded.alu_ctrl.alu_mux_ctrl;
        word.ex_mux_ctrl = decoded.alu_ctrl.ex_mux_ctrl;
        word.logic_ctrl = decoded.alu_ctrl.logic_ctrl;
        word.mul_ctrl = decoded.alu_ctrl.mul_ctrl;
        word.branch_cmp_type = decoded.branch_cmp_type;
        word.mem_ctrl = decoded.mem_ctrl;
        return word;
    endfunction

    (* rom_style = "block" *) logic [$bits(DecodeRomWord)-1:0] rom [0:DEPTH-1];
    initial begin
        for (int i = 0; i < DEPTH; i++)
            rom[i] = make_word(DecodeAddress'(i));
    end

    always_ff @(posedge clk) begin
        if (enable) begin
            if (!issue || instruction[1:0] != 2'b11)
                rom_data <= make_word(BUBBLE);
            else
                rom_data <= rom[address];
        end
    end
    assign controls = DecodeRomWord'(rom_data);
endmodule
