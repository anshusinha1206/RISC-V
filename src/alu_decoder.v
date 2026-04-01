//==============================================================================
// Module  : alu_decoder.v
// Project : RISC-V 32-bit Single-Cycle Processor (RV32I)
// Author  : [Your Name]
// Date    : 2024
//
// Description:
//   Decodes the ALU operation from:
//     - alu_op   : 2-bit signal from main control unit
//     - funct3   : instruction bits [14:12]
//     - funct7b5 : instruction bit  [30] (distinguishes ADD/SUB, SRL/SRA)
//     - op5      : instruction bit  [5]  (distinguishes I-type immediate shifts)
//
// ALU Op Encoding (from main control):
//   2'b00 -> ADD  (loads, stores, AUIPC, JAL, JALR)
//   2'b01 -> SUB  (branch comparison via SUB/SLT)
//   2'b10 -> decode from funct3 / funct7 (R-type and I-type ALU ops)
//==============================================================================

`timescale 1ns / 1ps

module alu_decoder (
    input  wire [1:0] alu_op,      // From main control unit
    input  wire [2:0] funct3,      // Instruction [14:12]
    input  wire       funct7b5,    // Instruction [30]
    input  wire       op5,         // Instruction [5] (opcode bit 5)
    output reg  [3:0] alu_ctrl     // To ALU
);

    wire r_type_sub;
    // SUB only when R-type (op[5]=1) AND funct7[5]=1; I-type ADDI with imm has funct7b5=1 too
    assign r_type_sub = funct7b5 & op5;

    always @(*) begin
        case (alu_op)
            // Loads, Stores, AUIPC, JAL, JALR — always ADD for address computation
            2'b00: alu_ctrl = 4'b0010; // ADD

            // Branch instructions — subtract for comparison
            2'b01: begin
                case (funct3)
                    3'b000: alu_ctrl = 4'b0110; // BEQ  -> SUB
                    3'b001: alu_ctrl = 4'b0110; // BNE  -> SUB
                    3'b100: alu_ctrl = 4'b1000; // BLT  -> SLT
                    3'b101: alu_ctrl = 4'b1000; // BGE  -> SLT (inverted in branch logic)
                    3'b110: alu_ctrl = 4'b1001; // BLTU -> SLTU
                    3'b111: alu_ctrl = 4'b1001; // BGEU -> SLTU (inverted)
                    default:alu_ctrl = 4'b0110;
                endcase
            end

            // R-type and I-type ALU operations — decode from funct3 (and funct7 for R-type)
            2'b10: begin
                case (funct3)
                    3'b000: alu_ctrl = r_type_sub ? 4'b0110 : 4'b0010; // ADD / SUB
                    3'b001: alu_ctrl = 4'b0100;                          // SLL
                    3'b010: alu_ctrl = 4'b1000;                          // SLT
                    3'b011: alu_ctrl = 4'b1001;                          // SLTU
                    3'b100: alu_ctrl = 4'b0011;                          // XOR
                    3'b101: alu_ctrl = funct7b5 ? 4'b0111 : 4'b0101;    // SRA / SRL
                    3'b110: alu_ctrl = 4'b0001;                          // OR
                    3'b111: alu_ctrl = 4'b0000;                          // AND
                    default:alu_ctrl = 4'b0010;
                endcase
            end

            // LUI: pass immediate through (ADD with zero)
            2'b11: alu_ctrl = 4'b0010; // ADD (used for LUI: 0 + imm)

            default: alu_ctrl = 4'b0010;
        endcase
    end

endmodule
