//==============================================================================
// Module  : alu.v
// Project : RISC-V 32-bit Single-Cycle Processor (RV32I)
// Author  : [Your Name]
// Date    : 2024
//
// Description:
//   32-bit Arithmetic Logic Unit supporting all RV32I ALU operations.
//   Operations are selected by a 4-bit ALU control signal.
//
// ALU Control Encoding:
//   4'b0000 -> AND
//   4'b0001 -> OR
//   4'b0010 -> ADD
//   4'b0011 -> XOR
//   4'b0100 -> SLL  (Shift Left Logical)
//   4'b0101 -> SRL  (Shift Right Logical)
//   4'b0110 -> SUB
//   4'b0111 -> SRA  (Shift Right Arithmetic)
//   4'b1000 -> SLT  (Set Less Than, signed)
//   4'b1001 -> SLTU (Set Less Than, unsigned)
//==============================================================================

`timescale 1ns / 1ps

module alu (
    input  wire [31:0] operand_a,    // First operand (rs1 or PC)
    input  wire [31:0] operand_b,    // Second operand (rs2 or immediate)
    input  wire [ 3:0] alu_ctrl,     // ALU operation select
    output reg  [31:0] alu_result,   // ALU computation result
    output wire        zero_flag     // High when result == 0 (used for branches)
);

    // Zero flag: asserted when result is all-zero
    assign zero_flag = (alu_result == 32'b0);

    always @(*) begin
        case (alu_ctrl)
            4'b0000: alu_result = operand_a & operand_b;                        // AND
            4'b0001: alu_result = operand_a | operand_b;                        // OR
            4'b0010: alu_result = operand_a + operand_b;                        // ADD
            4'b0011: alu_result = operand_a ^ operand_b;                        // XOR
            4'b0100: alu_result = operand_a << operand_b[4:0];                  // SLL
            4'b0101: alu_result = operand_a >> operand_b[4:0];                  // SRL
            4'b0110: alu_result = operand_a - operand_b;                        // SUB
            4'b0111: alu_result = $signed(operand_a) >>> operand_b[4:0];        // SRA
            4'b1000: alu_result = ($signed(operand_a) < $signed(operand_b))     // SLT
                                   ? 32'b1 : 32'b0;
            4'b1001: alu_result = (operand_a < operand_b)                       // SLTU
                                   ? 32'b1 : 32'b0;
            default: alu_result = 32'b0;
        endcase
    end

endmodule
