package RiscV_32_Definitions;

///////////////////////////////////////////////////////////////////////////////
// Instruction Decode Enums
///////////////////////////////////////////////////////////////////////////////

// Major opcode (2 LSB are always 1, and are ignored)
typedef enum logic [6:2] {
    OPCODE_LUI      = 5'b01101,
    OPCODE_AUIPC    = 5'b00101,
    OPCODE_JAL      = 5'b11011,
    OPCODE_JALR     = 5'b11001,
    OPCODE_BRANCH   = 5'b11000,
    OPCODE_LOAD     = 5'b00000,
    OPCODE_STORE    = 5'b01000,
    OPCODE_IMM_ALU  = 5'b00100,
    OPCODE_REG_ALU  = 5'b01100,
    OPCODE_FENCE    = 5'b00011, // includes PAUSE
    OPCODE_SYSTEM   = 5'b11100  
} opcode_e;

typedef enum logic [2:0] {
    SYS3_OTHER              = 3'b000,
    SYS3_CSRRW              = 3'b001,
    SYS3_CSRRS              = 3'b010,
    SYS3_CSRRC              = 3'b011,
    SYS3_RESERVED4          = 3'b100,
    SYS3_CSRRWI             = 3'b101,
    SYS3_CSRRSI             = 3'b110,
    SYS3_CSRRCI             = 3'b111
} system_funct3_e;

typedef enum logic [11:0] { // instruction[31:20]
    SYS12_MRET             = 12'h302,
    SYS12_WFI              = 12'h105,
    SYS12_ECALL            = 12'h000,
    SYS12_EBREAK           = 12'h001
} system_funct12_e;

typedef enum logic [2:0] { // funct_3[2:0]
    ALU_ADD   = 3'b000,
    ALU_SLL   = 3'b001,
    ALU_SLT   = 3'b010,
    ALU_SLTU  = 3'b011,
    ALU_XOR   = 3'b100,
    ALU_SRL   = 3'b101,
    ALU_OR    = 3'b110,
    ALU_AND   = 3'b111
} alu_register_e;
localparam logic [2:0] ALU_SUB = ALU_ADD; // SUB shares funct3; funct7 differentiates it.
localparam logic [2:0] ALU_SRA = ALU_SRL; // SRA shares funct3; funct7 differentiates it.

typedef enum logic [2:0] { // funct_3[2:0]
    ALU_ADDI   = 3'b000,
    ALU_SLLI   = 3'b001,
    ALU_SLTI   = 3'b010,
    ALU_SLTIU  = 3'b011,
    ALU_XORI   = 3'b100,
    ALU_SRAI   = 3'b101,
    ALU_ORI    = 3'b110,
    ALU_ANDI   = 3'b111
} alu_immediate_e;
localparam logic [2:0] ALU_SRLI = ALU_SRAI; // SRAI shares funct3; imm[11:5] differentiates it.

typedef enum logic [1:0] { // funct_3[1:0]
    LOGIC_XOR   = 2'd0,
    LOGIC_CLEAR = 2'd1,
    LOGIC_OR    = 2'd2,
    LOGIC_AND   = 2'd3
} alu_logic_e;

typedef enum logic [2:0] { // funct_3[2:0]
    MUL_LOW                  = 3'b000,
    MUL_HIGH_SIGNED          = 3'b001,
    MUL_HIGH_SIGNED_UNSIGNED = 3'b010,
    MUL_HIGH_UNSIGNED        = 3'b011
} mul_type_e;

typedef enum logic {
    MUL_RESULT_LOW = 1'b0,
    MUL_RESULT_HIGH = 1'b1
} mul_result_e;

typedef enum logic [0:0] { // funct_3[2]
    SHIFT_LEFT   = 1'b0,
    SHIFT_RIGHT  = 1'b1
} alu_shift_e;

// Controls ID stage mux
typedef enum logic [1:0] {
    ALU_LEFT_SRC_RSVD0     = 2'd0, // reserved
    ALU_LEFT_SRC_IMM       = 2'd1,
    ALU_LEFT_SRC_PC        = 2'd2,
    ALU_LEFT_SRC_RS1       = 2'd3
} alu_left_src_e;
localparam alu_left_src_e ALU_LEFT_SRC_DEFAULT = ALU_LEFT_SRC_RS1;

// Controls ID stage mux
typedef enum logic [1:0] {
    ALU_RIGHT_SRC_ZERO      = 2'd0,
    ALU_RIGHT_SRC_IMM       = 2'd1,
    ALU_RIGHT_SRC_CSR       = 2'd2,
    ALU_RIGHT_SRC_RS2       = 2'd3
} alu_right_src_e;
localparam alu_right_src_e ALU_RIGHT_SRC_DEFAULT = ALU_RIGHT_SRC_IMM;

// Controls EX stage mux
typedef enum logic [1:0] {
    ALU_LEFT_MUX_RSVD0       = 2'd0, // reserved
    ALU_LEFT_MUX_DIRECT      = 2'd1,
    ALU_LEFT_MUX_FWD_EX      = 2'd2,
    ALU_LEFT_MUX_FWD_MEM     = 2'd3
} alu_left_mux_e;

// Controls EX stage mux
typedef enum logic [1:0] {
    ALU_RIGHT_MUX_RSVD0      = 2'd0,
    ALU_RIGHT_MUX_DIRECT     = 2'd1,
    ALU_RIGHT_MUX_FWD_EX     = 2'd2,
    ALU_RIGHT_MUX_FWD_MEM    = 2'd3
} alu_right_mux_e;

// Controls EX stage mux
typedef enum logic [1:0] {
    EX_STORE_MUX_RSVD0      = 2'd0,
    EX_STORE_MUX_DIRECT     = 2'd1,
    EX_STORE_MUX_FWD_EX     = 2'd2,
    EX_STORE_MUX_FWD_MEM    = 2'd3
} ex_store_mux_e;

// Controls EX stage mux
typedef enum logic [1:0] {
    PC_ADDER_SRC_CURR_PC    = 2'd0, // Everything but JALR uses this
    PC_ADDER_SRC_DIRECT     = 2'd1,
    PC_ADDER_SRC_FWD_EX     = 2'd2,
    PC_ADDER_SRC_FWD_MEM    = 2'd3
} pc_adder_src_e;
localparam pc_adder_src_e PC_ADDER_SRC_DEFAULT = PC_ADDER_SRC_CURR_PC;

// Bit [2]: < or ==
// Bit [1]: Type (sign, or ==/!= vs 1/0)
// Bit [0]: Polarity
typedef enum logic [2:0] { 
    BRANCH_CMP_EQ       = 3'd0, // beq
    BRANCH_CMP_NE       = 3'd1, // bne
    BRANCH_CMP_TRUE     = 3'd2, // Always branch (Jump instruction)
    BRANCH_CMP_FALSE    = 3'd3, // Never branch (Neither a Jump nor a Branch instruction)
    BRANCH_CMP_LT_S     = 3'd4, // blt
    BRANCH_CMP_GE_S     = 3'd5, // bge
    BRANCH_CMP_LTU      = 3'd6, // bltu
    BRANCH_CMP_GEU      = 3'd7  // bgeu
} branch_cmp_type_e;

typedef enum logic [0:0] { // funct_7[5]
   ADDER_CTRL_ADD  = 1'b0,
   ADDER_CTRL_SUB  = 1'b1
} adder_ctrl_e;

typedef enum logic [0:0] { // funct_7[5]
   SHIFTER_CTRL_SRL  = 1'b0,
   SHIFTER_CTRL_SRA  = 1'b1
} shift_sign_e;

typedef enum logic [2:0] {
    ALU_MUX_COMPARE  = 3'd0,
    ALU_MUX_ADDER    = 3'd1,
    ALU_MUX_SHIFT    = 3'd2, 
    ALU_MUX_LOGIC    = 3'd3,
    ALU_MUX_PC4      = 3'd4,
    ALU_MUX_RSVD5    = 3'd5,
    ALU_MUX_RSVD6    = 3'd6,
    ALU_MUX_RSVD7    = 3'd7
} alu_mux_e;
localparam alu_mux_e ALU_MUX_DEFAULT = ALU_MUX_LOGIC;

typedef enum logic [1:0] {
    MEM_BYTE     = 2'b00,
    MEM_HALF     = 2'b01,
    MEM_WORD     = 2'b10,
    MEM_NONE     = 2'b11
} mem_size_e;

typedef enum logic { // funct_3[2]
    LOAD_SIGNED   = 1'b0,
    LOAD_UNSIGNED = 1'b1
} load_sign_e;

localparam logic [6:0] MUL_TYPE_FUNCT7 = 7'b0000001;

typedef struct packed {
    logic           sel_upper_result;
    logic           rs1_signed;
    logic           rs2_signed;
} mult_ctrl_t;

// This reverses the polarity of the branch comparison (e.g. bne -> beq, bltu -> bgeu)
function automatic branch_cmp_type_e invert_branch_polarity(branch_cmp_type_e cmp_type);
    logic [2:0] bits;
    bits = cmp_type;
    return branch_cmp_type_e'({bits[2:1], ~bits[0]});
endfunction

function automatic branch_cmp_type_e finalize_branch_cmp(branch_cmp_type_e cmp_type, logic id_issued, logic branch_pred);
    if (!id_issued) begin
        return BRANCH_CMP_FALSE;
    end else if (branch_pred) begin
        return invert_branch_polarity(cmp_type);
    end
    return cmp_type;
endfunction

typedef enum logic {
    WB_MUX_DEFAULT = 1'd0,
    WB_MUX_MULT    = 1'd1
} writeback_mux_e;

///////////////////////////////////////////////////////////////////////////////
// mcause codes (RISC-V privileged ISA, bits 4:0; bit 31 = interrupt)
///////////////////////////////////////////////////////////////////////////////

typedef enum logic [4:0] {
    IRQ_SRC_RESERVED0     = 5'd0,
    IRQ_SRC_SSI           = 5'd1,  // Supervisor-level Software Interrupt
    IRQ_SRC_RESERVED2     = 5'd2,
    IRQ_SRC_MSI           = 5'd3,  // Machine-level Software Interrupt
    IRQ_SRC_RESERVED4     = 5'd4,
    IRQ_SRC_STI           = 5'd5,  // Supervisor-level Timer Interrupt
    IRQ_SRC_RESERVED6     = 5'd6,
    IRQ_SRC_MTI           = 5'd7,  // Machine-level Timer Interrupt
    IRQ_SRC_RESERVED8     = 5'd8,
    IRQ_SRC_SEI           = 5'd9,  // Supervisor-level External Interrupt
    IRQ_SRC_RESERVED10    = 5'd10,
    IRQ_SRC_MEI           = 5'd11, // Machine-level External Interrupt
    IRQ_SRC_RESERVED12    = 5'd12,
    IRQ_SRC_LCOFI         = 5'd13,
    IRQ_SRC_RESERVED14    = 5'd14,
    IRQ_SRC_RESERVED15    = 5'd15,
    IRQ_SRC_EXT_VECTOR    = 5'd16, // External vectored interrupt controller
    IRQ_SRC_RESERVED17    = 5'd17,
    IRQ_SRC_RESERVED18    = 5'd18,
    IRQ_SRC_RESERVED19    = 5'd19,
    IRQ_SRC_RESERVED20    = 5'd20,
    IRQ_SRC_RESERVED21    = 5'd21,
    IRQ_SRC_RESERVED22    = 5'd22,
    IRQ_SRC_RESERVED23    = 5'd23,
    IRQ_SRC_RESERVED24    = 5'd24,
    IRQ_SRC_RESERVED25    = 5'd25,
    IRQ_SRC_RESERVED26    = 5'd26,
    IRQ_SRC_RESERVED27    = 5'd27,
    IRQ_SRC_RESERVED28    = 5'd28,
    IRQ_SRC_RESERVED29    = 5'd29,
    IRQ_SRC_RESERVED30    = 5'd30,
    IRQ_SRC_RESERVED31    = 5'd31
} irq_source_e;
localparam irq_source_e IRQ_SRC_DONT_CARE = IRQ_SRC_RESERVED0;

typedef enum logic [4:0] {
    TRAP_INST_ADDR_MISALIGNED  = 5'd0,
    TRAP_INST_ACCESS_FAULT     = 5'd1,
    TRAP_ILLEGAL_INST          = 5'd2,
    TRAP_BREAKPOINT            = 5'd3,
    TRAP_LOAD_ADDR_MISALIGNED  = 5'd4,
    TRAP_LOAD_ACCESS_FAULT     = 5'd5,
    TRAP_STORE_ADDR_MISALIGNED = 5'd6,
    TRAP_STORE_ACCESS_FAULT    = 5'd7,
    TRAP_ECALL_U               = 5'd8,  // Environment call from U-mode
    TRAP_ECALL_S               = 5'd9,  // Environment call from S-mode
    TRAP_RESERVED10            = 5'd10,
    TRAP_ECALL_M               = 5'd11, // Environment call from M-mode
    TRAP_INST_PAGE_FAULT       = 5'd12,
    TRAP_LOAD_PAGE_FAULT       = 5'd13,
    TRAP_RESERVED14            = 5'd14,
    TRAP_STORE_PAGE_FAULT      = 5'd15,
    TRAP_RESERVED16            = 5'd16,
    TRAP_RESERVED17            = 5'd17,
    TRAP_SOFTWARE_CHECK        = 5'd18,
    TRAP_HARDWARE_ERROR        = 5'd19,
    TRAP_RESERVED20            = 5'd20,
    TRAP_RESERVED21            = 5'd21,
    TRAP_RESERVED22            = 5'd22,
    TRAP_RESERVED23            = 5'd23,
    TRAP_CUSTOM24              = 5'd24, // Designated for custom use
    TRAP_CUSTOM25              = 5'd25,
    TRAP_CUSTOM26              = 5'd26,
    TRAP_CUSTOM27              = 5'd27,
    TRAP_CUSTOM28              = 5'd28,
    TRAP_CUSTOM29              = 5'd29,
    TRAP_CUSTOM30              = 5'd30,
    TRAP_CUSTOM31              = 5'd31
} trap_type_e;


function automatic logic [31:0] write_mcause(logic is_interrupt, logic [4:0] code);
    return {is_interrupt, 26'd0, code};
endfunction

///////////////////////////////////////////////////////////////////////////////
// Privileged ISA Enums
///////////////////////////////////////////////////////////////////////////////

typedef enum logic [1:0] {
    PRIVILEGE_MODE_USER        = 2'b00,
    PRIVILEGE_MODE_SUPERVISOR  = 2'b01,
    PRIVILEGE_MODE_RESERVED    = 2'b10,
    PRIVILEGE_MODE_MACHINE     = 2'b11
} privilege_mode_e;

typedef enum logic [1:0] {
    // RW* = read/write (all 3 values are equivalent)
    CSR_ACCESS_RW0        = 2'b00,
    CSR_ACCESS_RW1        = 2'b01,
    CSR_ACCESS_RW2        = 2'b10,
    // Read-only CSR
    CSR_ACCESS_READ_ONLY = 2'b11
} csr_access_type_e;

typedef enum logic [3:0] { // Upper 4 bits of CSR address
    CSR_CLASS_MACHINE_RW       = 4'h3,
    CSR_CLASS_MACHINE_AUX_RW   = 4'h7, // NMI and Debug CSRs
    CSR_CLASS_MACHINE_TIME     = 4'hB, // Cycle / perf counters
    CSR_CLASS_MACHINE_INFO     = 4'hF  // Machine information (Read-only)
} csr_class_e;

typedef enum logic [7:0] { // Lower 8 bits of CSR address
    // Machine trap setup (0x00–0x06, 0x10, 0x12)
    CSR_ADDRESS_MSTATUS        = 8'h00,
    CSR_ADDRESS_MISA           = 8'h01,
    CSR_ADDRESS_MEDELEG        = 8'h02,
    CSR_ADDRESS_MIDELEG        = 8'h03,
    CSR_ADDRESS_MIE            = 8'h04,
    CSR_ADDRESS_MTVEC          = 8'h05,
    CSR_ADDRESS_MCOUNTEREN     = 8'h06,
    CSR_ADDRESS_MSTATUSH       = 8'h10,
    CSR_ADDRESS_MDELEGH        = 8'h12,

    // Machine trap handling (0x40–0x44, 0x4A–0x4B)
    CSR_ADDRESS_MSCRATCH       = 8'h40,
    CSR_ADDRESS_MEPC           = 8'h41,
    CSR_ADDRESS_MCAUSE         = 8'h42,
    CSR_ADDRESS_MTVAL          = 8'h43,
    CSR_ADDRESS_MIP            = 8'h44,
    CSR_ADDRESS_MTINST         = 8'h4A,
    CSR_ADDRESS_MTVAL2         = 8'h4B
} csr_machine_rw_offset_e;

typedef enum logic [7:0] { // Lower 8 bits of CSR address
    // Machine information registers (0x11–0x15)
    CSR_ADDRESS_MVENDORID      = 8'h11,
    CSR_ADDRESS_MARCHID        = 8'h12, // full address 0xF12
    CSR_ADDRESS_MIMPID         = 8'h13,
    CSR_ADDRESS_MHARTID        = 8'h14,
    CSR_ADDRESS_MCONFIGPTR     = 8'h15
} csr_machine_info_offset_e;

typedef enum logic [7:0] { // Lower 8 bits of CSR address
    // Machine aux registers (0x41–0x45)
    CSR_ADDRESS_NMI              = 8'h41,
    CSR_ADDRESS_DEBUG_BASE       = 8'h42,
    CSR_ADDRESS_DEBUG_END        = 8'h43
} csr_machine_aux_offset_e;

typedef enum logic [1:0] { // Trap vector base address mode
    MTVEC_MODE_DIRECT =   2'd0,
    MTVEC_MODE_VECTORED = 2'd1,
    MTVEC_MODE_RESERVED = 2'd2
} mtvec_mode_e;


typedef struct packed {
    csr_access_type_e  access_type;
    privilege_mode_e   min_priviledge;
    logic [7:0]        address;
} CsrAddressFields;


///////////////////////////////////////////////////////////////////////////////
// Control Path Structs
///////////////////////////////////////////////////////////////////////////////

typedef struct packed {
    // Overall control
    alu_left_src_e  alu_left_src;   // TODO: can be removed; not used after ID
    alu_left_mux_e  alu_left_mux;
    alu_right_src_e alu_right_src;   // TODO: can be removed; not used after ID
    alu_right_mux_e alu_right_mux;
    pc_adder_src_e  pc_adder_src;
    alu_mux_e       alu_mux_ctrl;
    logic           mux_sel_pc4;
    ex_store_mux_e  ex_store_mux_ctrl;

    // Special functions
    adder_ctrl_e    adder_ctrl;
    shift_sign_e    shift_sign_ctrl;
    alu_logic_e     logic_ctrl;
    mult_ctrl_t     mul_ctrl;
} AluControls;

typedef struct packed {
    // TODO: rename?
    logic        is_jump_instr;
    logic        is_branch_instr;
} JumpBranchControls;

typedef struct packed {
    logic read_enable;
    logic write_enable;
    logic rd_or_wr_enabled;
    logic zero_extend;
} MemoryControls;

typedef struct packed {
    alu_mux_e         alu_mux_ctrl;
    alu_logic_e       logic_ctrl;
    mult_ctrl_t       mul_ctrl;
    branch_cmp_type_e branch_cmp_type;
    MemoryControls    mem_ctrl;
} DecodeRomWord;

// The `writeback_en` signals are the source of truth for WB. Decode clears them
// in case of a bubble / flush / exception, or if rd == 0.
typedef struct packed {
    logic        writeback_en;
    writeback_mux_e wb_mux_ctrl;
    logic [4:0]  rd_reg_select;
    logic        csr_read;
    logic        csr_writeback_en;
    logic [11:0] csr_address;
} WritebackControls;

typedef struct packed {
    logic       fetch_access_fault;
    logic       fetch_alignment_fault;
    logic       illegal_instruction;
    logic       mret_instruction;
    logic       ecall_instruction;
    // logic    breakpoint_instruction
} If_Id_Traps;

function automatic mem_size_e make_mem_size(logic [2:0] funct_3, logic mem_access);
    return mem_access ? mem_size_e'(funct_3[1:0]) : MEM_NONE;
endfunction

function automatic WritebackControls invalidate_writeback_ctrl(WritebackControls ctrl);
    ctrl.writeback_en = '0;
    ctrl.csr_writeback_en = '0;
    return ctrl;
endfunction

function automatic MemoryControls invalidate_memory_ctrl(MemoryControls ctrl);
    ctrl.read_enable = '0;
    ctrl.write_enable = '0;
    ctrl.rd_or_wr_enabled = '0;
    return ctrl;
endfunction

function automatic logic register_writeback_hazard(WritebackControls wb_ctrl, logic [4:0] reg_select);
    return wb_ctrl.writeback_en && (wb_ctrl.rd_reg_select == reg_select);
endfunction

function automatic logic csr_writeback_hazard(WritebackControls wb_ctrl, logic [11:0] csr_addr);
    return wb_ctrl.csr_writeback_en && (wb_ctrl.csr_address == csr_addr);
endfunction

// function automatic logic csr_read_hazard(WritebackControls wb_ctrl, logic [4:0] reg_select);
//     return wb_ctrl.writeback_en && (wb_ctrl.rd_reg_select == reg_select) && wb_ctrl.csr_read;
// endfunction

function automatic logic csr_read_hazard(WritebackControls wb_ctrl);
    return wb_ctrl.writeback_en && wb_ctrl.csr_read;
endfunction

// Not all SYSTEM instructions use rs1. This check is intentionally coarse,
// because it is done in predecode (during IF stage).
function automatic logic predecode_op_uses_rs1(opcode_e op);
    return (op != OPCODE_AUIPC) && (op != OPCODE_LUI) && (op != OPCODE_SYSTEM);
endfunction

// This function has full coverage for use of rs2 (assuming the instruction isn't invalidated).
function automatic logic predecode_op_uses_rs2(opcode_e op);
    return (op == OPCODE_BRANCH) || (op == OPCODE_REG_ALU);
endfunction

///////////////////////////////////////////////////////////////////////////////
// Pipeline Registers
///////////////////////////////////////////////////////////////////////////////

typedef enum logic [1:0] {
    FETCH_SRC_MAIN_PC     = 2'd0,   // Current PC, trap entry PC, or exception return PC
    FETCH_SRC_BRANCH_PRED = 2'd1,   // PC from ID stage branch predictor  (branch taken in ID)
    FETCH_SRC_BRANCH_RES  = 2'd2,   // PC from EX stage branch resolution (branch taken in EX, normally)
    FETCH_SRC_IRQ_OR_MISS = 2'd3    // PC from EX stage branch resolution (branch taken in EX, mispredicted)
                                    // or an external interrupt vector
} fetch_source_e;

typedef enum logic [1:0] {
    MAIN_PC_MUX_PC_PLUS4    = 2'd0,
    MAIN_PC_MUX_RSVD1       = 2'd1,
    MAIN_PC_MUX_TRAP_ENTRY  = 2'd2,
    MAIN_PC_MUX_EXC_RETURN  = 2'd3
} main_pc_source_e;

typedef struct packed {
    // Fetch address registers
    logic [31:0]       main_pc;
    logic [31:0]       branch_res_pc;
    logic [31:0]       branch_pred_pc;
    logic [31:0]       irq_or_miss_pc;

    // Shadow registers (inputs to main_pc)
    logic [31:0]       shadow_mtvec;
    logic [31:0]       shadow_mepc;

    // Fetched instruction and its address
    logic [31:0]       fetch_pc;
    logic [31:0]       instruction;

    // Control path
    fetch_source_e     fetch_source;
    logic              valid;
    logic              access_fault;
    logic              unaligned_pc;

    // Predecode of control signals
    // logic              rs1_load_use_conflict; // Definite conflict on rs1
    // logic              rs2_load_use_hazard;   // Potential rs2 conflict; resolved in ID
    // logic              op_uses_rs2;
} FetchStageRegs;

typedef struct packed {
    // Datapath
    logic [31:0]       left_op;     // rs1, imm, or pc
    logic [31:0]       right_op;    // rs2, imm, or csr
    logic [31:0]       rs2_csr_reg; // rs2 value to store, or CSR read value
    logic [31:0]       current_pc;
    logic [31:0]       immediate;
    logic  [4:0]       rs1_index;
    logic  [4:0]       rs2_index;

    // Control path
    logic              valid;
    logic [2:0]        funct_3;
    AluControls        alu_ctrl;
    JumpBranchControls jump_branch_ctrl;
    branch_cmp_type_e  branch_cmp_type;
    MemoryControls     mem_ctrl;
    WritebackControls  wb_ctrl;
    If_Id_Traps        if_id_traps;
    logic              branch_redirect_predicted;
} DecodeStageRegs;

typedef struct packed {
    // Datapath
    logic [31:0]       exec_result; // Address, or WB data for main datapath or CSRs
    logic [31:0]       rs2_csr_reg; // Memory store data, or CSR read -> x-registers
    logic [31:0]       current_pc;
    logic  [4:0]       rs2_index;

    // Control path
    logic              valid;
    mem_size_e         mem_size;
    load_sign_e        load_unsigned;
    MemoryControls     mem_ctrl;
    WritebackControls  wb_ctrl;
    If_Id_Traps        if_id_traps;
} ExecuteStageRegs;

typedef struct packed {
    // Datapath
    logic [31:0]       writeback_data;

    // Control path
    logic              valid;
    WritebackControls  wb_ctrl;
} MemoryStageRegs;


///////////////////////////////////////////////////////////////////////////////
// Machine Trap Control and Status Registers
///////////////////////////////////////////////////////////////////////////////

typedef struct packed {
    logic [1:0]      mxl;         // Machine X-Len (Word size of the processor)
    logic [25:0]     extensions;  // ISA Extensions supported
} misa_csr_t;
localparam logic [31:0] MISA_VALUE = {2'b01, 22'd0, 1'b1, 7'd0};  // RV32I (bit 8)

typedef struct packed {
    logic [29:0]   base; // Machine Trap Vector Base Address
    mtvec_mode_e   mode;
} mtvec_csr_t;

typedef struct packed {
    logic            mie;  // Bit 3: Global Machine Interrupt Enable
    logic            mpie; // Bit 7: Machine Previous Interrupt Enable
    privilege_mode_e mpp;  // Bits 12:11: Machine Previous Privilege
} mstatus_csr_t;

typedef struct packed {
    logic        msi_enable;      // IRQ source 3
    logic        mti_enable;      // IRQ source 7
    logic        mei_enable;      // IRQ source 11
    logic        ext_vec_enable;  // IRQ source 16
} mie_csr_t;

typedef struct packed {
    logic        msi_pending;       // IRQ source 3
    logic        mti_pending;       // IRQ source 7
    logic        mei_pending;       // IRQ source 11
    logic        ext_vec_pending;   // IRQ source 16
} mip_csr_t;

typedef struct packed {
    mstatus_csr_t    mstatus;
    mtvec_csr_t      mtvec;
    mie_csr_t        mie;
    mip_csr_t        mip;
    logic [31:0]     mepc;    // bit[31:0] exception_pc
    logic [31:0]     mcause;  // bit[31] is_interrupt, bit[30:0] exception_code
    logic [31:0]     mtval;   // bit[31:0] trap_value
} MachineSpecialRegs;

function automatic logic is_msi_enabled(MachineSpecialRegs msr_regs);
    return msr_regs.mie.msi_enable && msr_regs.mstatus.mie;
endfunction

function automatic logic is_mti_enabled(MachineSpecialRegs msr_regs);
    return msr_regs.mie.mti_enable && msr_regs.mstatus.mie;
endfunction

function automatic logic is_mei_enabled(MachineSpecialRegs msr_regs);
    return msr_regs.mie.mei_enable && msr_regs.mstatus.mie;
endfunction

function automatic logic is_ext_vec_enabled(MachineSpecialRegs msr_regs);
    return msr_regs.mie.ext_vec_enable && msr_regs.mstatus.mie;
endfunction

///////////////////////////////////////////////////////////////////////////////
// CSR Access Functions
///////////////////////////////////////////////////////////////////////////////

function automatic logic [31:0] read_mstatus(mstatus_csr_t mstatus);
    return {
        19'd0,
        mstatus.mpp,
        3'd0,
        mstatus.mpie,
        3'd0,
        mstatus.mie,
        3'd0
    };
endfunction

function automatic mstatus_csr_t write_mstatus(logic [31:0] data);
    mstatus_csr_t mstatus;
    mstatus.mpp  = privilege_mode_e'(data[12:11]);
    mstatus.mpie = data[7];
    mstatus.mie  = data[3];
    return mstatus;
endfunction

function automatic logic [31:0] read_mip(mip_csr_t mip);
    return {
        15'd0,
        mip.ext_vec_pending,
        4'd0,
        mip.mei_pending,
        3'd0,
        mip.mti_pending,
        3'd0,
        mip.msi_pending,
        3'd0
    };
endfunction

function automatic mip_csr_t write_mip(logic [31:0] data);
    mip_csr_t mip;
    mip.ext_vec_pending = data[16];
    mip.mei_pending = data[11];
    mip.mti_pending = data[7];
    mip.msi_pending = data[3];
    return mip;
endfunction

function automatic logic [31:0] read_mie(mie_csr_t mie);
    return {
        15'd0,
        mie.ext_vec_enable,
        4'd0,
        mie.mei_enable,
        3'd0,
        mie.mti_enable,
        3'd0,
        mie.msi_enable,
        3'd0
    };
endfunction

function automatic mie_csr_t write_mie(logic [31:0] data);
    mie_csr_t mie;
    mie.ext_vec_enable = data[16];
    mie.mei_enable = data[11];
    mie.mti_enable = data[7];
    mie.msi_enable = data[3];
    return mie;
endfunction


endpackage