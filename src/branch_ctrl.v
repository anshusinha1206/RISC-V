//==============================================================================
// Module  : branch_ctrl.v
// Project : RISC-V 32-bit Single-Cycle Processor (RV32I)
// Author  : [Your Name]
// Date    : 2024
//
// Description:
//   Determines whether a conditional branch is taken based on the ALU result
//   and funct3 encoding.  Works alongside the ALU which performs the
//   comparison (SUB, SLT, SLTU) needed for each branch type.
//
// Branch Decision Table:
//   funct3   Condition       ALU op   Take-if
//   3'b000   BEQ             SUB      alu_result == 0  (zero_flag)
//   3'b001   BNE             SUB      alu_result != 0  (!zero_flag)
//   3'b100   BLT             SLT      alu_result == 1
//   3'b101   BGE             SLT      alu_result == 0
//   3'b110   BLTU            SLTU     alu_result == 1
//   3'b111   BGEU            SLTU     alu_result == 0
//==============================================================================

`timescale 1ns / 1ps

module branch_ctrl (
    input  wire        branch,       // Branch signal from control unit
    input  wire [ 2:0] funct3,       // Instruction [14:12]
    input  wire [31:0] alu_result,   // ALU output
    input  wire        zero_flag,    // High when alu_result == 0
    output reg         pc_branch     // 1 = take branch
);

    always @(*) begin
        pc_branch = 1'b0;
        if (branch) begin
            case (funct3)
                3'b000: pc_branch =  zero_flag;              // BEQ
                3'b001: pc_branch = ~zero_flag;              // BNE
                3'b100: pc_branch = alu_result[0];           // BLT  (SLT  bit 0)
                3'b101: pc_branch = ~alu_result[0];          // BGE
                3'b110: pc_branch = alu_result[0];           // BLTU (SLTU bit 0)
                3'b111: pc_branch = ~alu_result[0];          // BGEU
                default:pc_branch = 1'b0;
            endcase
        end
    end

endmodule
