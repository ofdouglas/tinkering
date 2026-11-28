module rv32_special_regs (
    input   logic clk,
    input   logic rst_n,

    // CSR Read Interface
    input   logic [3:0] rd_class_bits,
    input   logic [7:0] rd_offset_bits,
    input   logic read_enable,
    output  logic [31:0] csr_read_value,
    output  logic response_ready,
    output  logic rd_addr_invalid,

    // CSR Write Interface
    input   logic [3:0] wr_class_bits,
    input   logic [7:0] wr_offset_bits,
    input   logic write_enable,
    input   logic [31:0] csr_write_value,
    output  logic wr_addr_invalid,

    // Exception Interface
    input   logic mti_irq,
    input   logic mei_irq,
    input   logic [15:0] external_irqs,

    input   If_Id_Traps traps,
    input   logic traps_valid,
    input   logic [31:0] mepc,

    input   logic mem_fault,
    input   logic mem_stall,
    input   logic load_fault,
    input   logic store_unaligned,

    output  logic exception_redirect,
    output  logic exception_entry,
    output  logic [31:0] exception_redirect_pc
);

// TODO: fault on invalid CSR access

///////////////////////////////////////////////////////////////////////////////
// Exception Handling
///////////////////////////////////////////////////////////////////////////////

privilege_mode_e   privilege_mode;

// Ext Irq selecter (priority encoder)
logic [4:0] ext_irq_selected_comb;
logic external_interrupt;
logic exception_return;
logic trap_entry;

// Registered IRQ pending signals (TODO: refactor)
logic mti_armed, mei_armed, ext_irqs_armed;

// Take IRQs on a valid MEM-stage instruction, not a bubble (mepc would be 0)
// and not while a memory op is stalled.
assign external_interrupt = machine_special_regs.mstatus.mie && traps_valid && !mem_stall
                            && (mei_armed || mti_armed || ext_irqs_armed);

///////////////////////////////////////////////////////////////////////////////
// CSR Write
///////////////////////////////////////////////////////////////////////////////
logic [31:0] mcause_data;
logic [31:0] mtval_data;
logic [31:0] pending_irq_vector_pc_reg;
logic        mei_entry, mti_entry, ext_irqs_entry;


// Determine trap type for mcause and trap value for mtval
always_comb begin
    trap_entry         = 1'b0;
    exception_return   = 1'b0; // TODO: handle trap simultaneous to mret
    mei_entry          = 1'b0;
    mti_entry          = 1'b0;
    ext_irqs_entry     = 1'b0;
    mcause_data        = machine_special_regs.mcause;
    mtval_data         = machine_special_regs.mtval;
    // TODO: mtval_data

    // Handle traps in program order (later pipeline stages first)
    // Ex: An instruction fetch trap should be discarded if Decode generated a trap.
    if (mem_fault && traps_valid) begin
        trap_entry  = 1'b1;
        if (load_fault) begin
            // TODO: unaligned trap
            mcause_data = write_mcause(0, TRAP_LOAD_ACCESS_FAULT);
        end else begin /* store_fault */
            mcause_data = write_mcause(0, store_unaligned ? TRAP_STORE_ADDR_MISALIGNED : TRAP_STORE_ACCESS_FAULT);
        end

    end else if (traps.illegal_instruction && traps_valid) begin
        trap_entry  = 1'b1;
        mcause_data = write_mcause(0, TRAP_ILLEGAL_INST);

    end else if (traps.ecall_instruction && traps_valid) begin
        trap_entry  = 1'b1;
        mcause_data = write_mcause(0, TRAP_ECALL_M); // TODO: U-mode and S-mode support

    end else if (traps.mret_instruction && traps_valid) begin
        exception_return = 1'b1;

    end else if (traps.fetch_access_fault && traps_valid) begin
        trap_entry  = 1'b1;
        mcause_data = write_mcause(0, traps.fetch_alignment_fault ? TRAP_INST_ADDR_MISALIGNED : TRAP_INST_ACCESS_FAULT);

    end else if (external_interrupt) begin
        if (mti_armed) begin
            mti_entry        = 1'b1;
            mcause_data = write_mcause(1, IRQ_SRC_MTI);

        end else if (mei_armed) begin
            mei_entry        = 1'b1;
            mcause_data = write_mcause(1, IRQ_SRC_MEI);

        end else if (ext_irqs_armed) begin
            ext_irqs_entry    = 1'b1;
            mcause_data = write_mcause(1, 5'd16 + ext_irq_selected_comb); // TODO: this should be registered
        end
    end

    exception_entry = trap_entry || external_interrupt;
    exception_redirect = exception_entry || exception_return;
    exception_redirect_pc = exception_return ? machine_special_regs.mepc : 
                            (external_interrupt ? pending_irq_vector_pc_reg : {machine_special_regs.mtvec.base, 2'b00});
end


function automatic logic [31:0] make_irq_vector_pc(logic [29:0] base, logic [4:0] vector_table_index);
    return {base, 2'b00} + {25'b0, vector_table_index, 2'b00};
endfunction

always_ff @(posedge clk) begin
    machine_special_regs.mip.mei_pending <= mei_irq;
    machine_special_regs.mip.mti_pending <= mti_irq;
    machine_special_regs.mip.ext_vec_pending <= |external_irqs;
    
    // Interrupt Pending Signals
    ext_irq_selected_comb = '0;
    for (int i = 0; i < 16; i++) begin
        if (external_irqs[i]) begin
            ext_irq_selected_comb = 5'(i);
            break;
        end
    end

    if (mti_entry) begin
        mti_armed <= 1'b0;
    end else if (mti_irq && machine_special_regs.mie.mti_enable) begin
        mti_armed <= 1'b1;
        pending_irq_vector_pc_reg <= make_irq_vector_pc(machine_special_regs.mtvec.base, 5'd7);
    end
    if (mei_entry) begin
        mei_armed <= 1'b0;
    end else if (mei_irq && machine_special_regs.mie.mei_enable) begin
        mei_armed <= 1'b1;
        pending_irq_vector_pc_reg <= make_irq_vector_pc(machine_special_regs.mtvec.base, 5'd11);
    end
    if (ext_irqs_entry) begin
        ext_irqs_armed <= 1'b0;
    end else if (|external_irqs & machine_special_regs.mie.ext_vec_enable) begin
        ext_irqs_armed <= 1'b1;
        pending_irq_vector_pc_reg <= make_irq_vector_pc(machine_special_regs.mtvec.base, 5'd16 + ext_irq_selected_comb);
    end

    if (!rst_n) begin
        mti_armed <= 1'b0;
        mei_armed <= 1'b0;
        ext_irqs_armed <= '0;
        machine_special_regs.mstatus <= '0;
        machine_special_regs.mie     <= '0;
        machine_special_regs.mip     <= '0;
        machine_special_regs.mtvec   <= {30'd0, MTVEC_MODE_VECTORED};
        privilege_mode               <= PRIVILEGE_MODE_MACHINE;

    end else if (mem_stall) begin
        machine_special_regs         <= machine_special_regs;

    end else if (exception_entry) begin
        machine_special_regs.mstatus.mie  <= '0;
        machine_special_regs.mstatus.mpie <= machine_special_regs.mstatus.mie;
        machine_special_regs.mepc         <= mepc;
        machine_special_regs.mcause       <= mcause_data;
        machine_special_regs.mtval        <= mtval_data;

    end else if (exception_return) begin
        machine_special_regs.mstatus.mie  <= machine_special_regs.mstatus.mpie;
        machine_special_regs.mstatus.mpie <= 1'b1;

    end else if (write_enable) begin
        case (csr_class_e'(wr_class_bits))
            CSR_CLASS_MACHINE_RW: begin
                case (csr_machine_rw_offset_e'(wr_offset_bits))
                    CSR_ADDRESS_MIE:     machine_special_regs.mie     <= write_mie(csr_write_value);
                    CSR_ADDRESS_MIP:     machine_special_regs.mip     <= write_mip(csr_write_value);
                    CSR_ADDRESS_MTVEC:   machine_special_regs.mtvec   <= {csr_write_value[31:2], MTVEC_MODE_VECTORED};
                    CSR_ADDRESS_MSTATUS: machine_special_regs.mstatus <= write_mstatus(csr_write_value);
                    CSR_ADDRESS_MEPC:    machine_special_regs.mepc    <= csr_write_value;
                    CSR_ADDRESS_MCAUSE:  machine_special_regs.mcause  <= csr_write_value;
                    CSR_ADDRESS_MTVAL:   machine_special_regs.mtval   <= csr_write_value;
                    default:             wr_addr_invalid <= 1'b1;
                endcase
            end
            CSR_CLASS_MACHINE_AUX_RW: begin
                // Not implemented yet
                wr_addr_invalid <= 1'b1;
            end
            CSR_CLASS_MACHINE_TIME: begin
                // Not implemented yet
                wr_addr_invalid <= 1'b1;
            end
            default:   
                wr_addr_invalid <= 1'b1;
        endcase
    end
end

///////////////////////////////////////////////////////////////////////////////
// CSR Read
///////////////////////////////////////////////////////////////////////////////

typedef enum logic [1:0] {
    FSM_STATE_IDLE     = 2'd0,
    FSM_STATE_READ     = 2'd1,
    FSM_STATE_RESPONSE = 2'd2,
    FSM_STATE_INVALID  = 2'd3
} fsm_state_e;

fsm_state_e fsm_state_reg;

// Pipeline Input Registers
logic [3:0] csr_class_reg;
logic [7:0] csr_offset_reg;

// Combinational Logic
logic [31:0] csr_read_mux;
logic        read_valid;

// Pipeline Output Registers
logic [31:0] csr_read_reg;
logic        read_valid_reg;

MachineSpecialRegs machine_special_regs;

always_comb begin
    read_valid = 1'b1;
    case (csr_class_e'(csr_class_reg))
        CSR_CLASS_MACHINE_RW: begin
            case (csr_machine_rw_offset_e'(csr_offset_reg))
                CSR_ADDRESS_MSTATUS: csr_read_mux = read_mstatus(machine_special_regs.mstatus);
                CSR_ADDRESS_MISA:    csr_read_mux = MISA_VALUE;
                CSR_ADDRESS_MIE:     csr_read_mux = read_mie(machine_special_regs.mie);
                CSR_ADDRESS_MIP:     csr_read_mux = read_mip(machine_special_regs.mip);
                CSR_ADDRESS_MTVEC:   csr_read_mux = machine_special_regs.mtvec;
                CSR_ADDRESS_MEPC:    csr_read_mux = machine_special_regs.mepc;
                CSR_ADDRESS_MCAUSE:  csr_read_mux = machine_special_regs.mcause;
                CSR_ADDRESS_MTVAL:   csr_read_mux = machine_special_regs.mtval;
                default:             read_valid = 1'b0;
            endcase
        end
        CSR_CLASS_MACHINE_AUX_RW: begin
            // Not implemented yet
            read_valid = 1'b0;
        end
        CSR_CLASS_MACHINE_TIME: begin
            // Not implemented yet
            read_valid = 1'b0;
        end
        CSR_CLASS_MACHINE_INFO: begin
            case (csr_machine_info_offset_e'(csr_offset_reg))
                CSR_ADDRESS_MVENDORID:  csr_read_mux = 32'h00000000;
                CSR_ADDRESS_MARCHID:    csr_read_mux = 32'h000000FD;
                CSR_ADDRESS_MIMPID:     csr_read_mux = `RTL_BUILD_ID;
                CSR_ADDRESS_MHARTID:    csr_read_mux = 32'h00000000;
                CSR_ADDRESS_MCONFIGPTR: csr_read_mux = 32'h00000000;
                default:                read_valid = 1'b0;
            endcase
        end
        default: begin
            read_valid = 1'b1;
        end
    endcase
end

assign csr_read_value = csr_read_reg;

always_ff @(posedge clk) begin
    if (!rst_n) begin
        fsm_state_reg <= FSM_STATE_IDLE;
        response_ready   <= 1'b0;
        rd_addr_invalid <= 1'b0;
    end else begin
        response_ready   <= 1'b0;
        rd_addr_invalid <= 1'b0;

        csr_read_reg   <= csr_read_mux;
        read_valid_reg <= read_valid;

        case (fsm_state_reg)
            FSM_STATE_IDLE: begin
                if (read_enable) begin
                    fsm_state_reg  <= FSM_STATE_READ;
                    csr_class_reg  <= rd_class_bits;
                    csr_offset_reg <= rd_offset_bits;
                end
            end
            FSM_STATE_READ: begin
                fsm_state_reg     <= FSM_STATE_RESPONSE;
            end
            FSM_STATE_RESPONSE: begin
                fsm_state_reg     <= FSM_STATE_IDLE;
                response_ready    <= 1'b1;
                rd_addr_invalid   <= !read_valid_reg;
            end
            FSM_STATE_INVALID: begin
                fsm_state_reg     <= FSM_STATE_IDLE;
                rd_addr_invalid   <= 1'b1;
            end
        endcase
    end
end

endmodule
