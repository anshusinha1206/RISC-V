//==============================================================================
// Module  : imm_gen.v
// Project : RISC-V 32-bit Single-Cycle Processor (RV32I)
// Author  : [Your Name]
// Date    : 2024
//
// Description:
//   Extracts and sign-extends the immediate value from a 32-bit instruction.
//   Supports all RV32I immediate encodings.
//
// imm_src Encoding:
//   3'b000 -> I-type  : instr[31:20]
//   3'b001 -> S-type  : {instr[31:25], instr[11:7]}
//   3'b010 -> B-type  : {instr[31], instr[7], instr[30:25], instr[11:8], 1'b0}
//   3'b011 -> J-type  : {instr[31], instr[19:12], instr[20], instr[30:21], 1'b0}
//   3'b100 -> U-type  : {instr[31:12], 12'b0}
//==============================================================================

`timescale 1ns / 1ps

module imm_gen (
    input  wire [31:0] instruction, // Full 32-bit instruction word
    input  wire [ 2:0] imm_src,     // Immediate type select from control unit
    output reg  [31:0] imm_ext      // Sign-extended 32-bit immediate
);

    always @(*) begin
        case (imm_src)
            //------------------------------------------------------------------
            // I-type: sign-extend instruction[31:20]
            // Used by: ADDI, ANDI, ORI, XORI, SLTI, SLTIU, LW, LH, LB, JALR
            //------------------------------------------------------------------
            3'b000: imm_ext = {{20{instruction[31]}}, instruction[31:20]};

            //------------------------------------------------------------------
            // S-type: sign-extend {instr[31:25], instr[11:7]}
            // Used by: SW, SH, SB
            //------------------------------------------------------------------
            3'b001: imm_ext = {{20{instruction[31]}},
                                instruction[31:25],
                                instruction[11:7]};

            //------------------------------------------------------------------
            // B-type: sign-extend branch offset (LSB is always 0 — 2-byte align)
            // Used by: BEQ, BNE, BLT, BGE, BLTU, BGEU
            //------------------------------------------------------------------
            3'b010: imm_ext = {{20{instruction[31]}},
                                instruction[7],
                                instruction[30:25],
                                instruction[11:8],
                                1'b0};

            //------------------------------------------------------------------
            // J-type: sign-extend jump offset (LSB is always 0 — 2-byte align)
            // Used by: JAL
            //------------------------------------------------------------------
            3'b011: imm_ext = {{12{instruction[31]}},
                                instruction[19:12],
                                instruction[20],
                                instruction[30:21],
                                1'b0};

            //------------------------------------------------------------------
            // U-type: upper 20 bits, lower 12 bits zeroed
            // Used by: LUI, AUIPC
            //------------------------------------------------------------------
            3'b100: imm_ext = {instruction[31:12], 12'b0};

            default: imm_ext = 32'b0;
        endcase
    end

endmodule
