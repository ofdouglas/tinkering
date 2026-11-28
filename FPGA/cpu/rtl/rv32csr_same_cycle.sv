// Combinational CSR read port. ID can sample value on the address cycle.
module rv32csr_same_cycle import RiscV_32_Definitions::*; #(
    parameter logic [31:0] BUILD_ID = 32'd0
) (
    input  MachineSpecialRegs regs,
    input  logic [3:0] rd_class,
    input  logic [7:0] rd_offset,
    output logic [31:0] value,
    output logic addr_invalid
);
    always_comb begin
        value = '0;
        addr_invalid = 1'b0;
        case (csr_class_e'(rd_class))
            CSR_CLASS_MACHINE_RW: begin
                case (csr_machine_rw_offset_e'(rd_offset))
                    CSR_ADDRESS_MSTATUS: value = read_mstatus(regs.mstatus);
                    CSR_ADDRESS_MISA:    value = MISA_VALUE;
                    CSR_ADDRESS_MIE:     value = read_mie(regs.mie);
                    CSR_ADDRESS_MIP:     value = read_mip(regs.mip);
                    CSR_ADDRESS_MTVEC:   value = regs.mtvec;
                    CSR_ADDRESS_MEPC:    value = regs.mepc;
                    CSR_ADDRESS_MCAUSE:  value = regs.mcause;
                    CSR_ADDRESS_MTVAL:   value = regs.mtval;
                    default:             addr_invalid = 1'b1;
                endcase
            end
            CSR_CLASS_MACHINE_INFO: begin
                case (csr_machine_info_offset_e'(rd_offset))
                    CSR_ADDRESS_MVENDORID:  value = 32'd0;
                    CSR_ADDRESS_MARCHID:    value = 32'hfd;
                    CSR_ADDRESS_MIMPID:     value = BUILD_ID;
                    CSR_ADDRESS_MHARTID:    value = 32'd0;
                    CSR_ADDRESS_MCONFIGPTR: value = 32'd0;
                    default:                addr_invalid = 1'b1;
                endcase
            end
            default: addr_invalid = 1'b1;
        endcase
    end
endmodule
