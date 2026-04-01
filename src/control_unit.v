//==============================================================================
// Module  : control_unit.v
// Project : RISC-V 32-bit Single-Cycle Processor (RV32I)
// Author  : [Your Name]
// Date    : 2024
//
// Description:
//   Main control unit. Decodes the 7-bit opcode field of the instruction
//   and generates all datapath control signals for a single-cycle processor.
//
// Supported Opcodes:
//   7'b0110011 -> R-type  (ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU)
//   7'b0010011 -> I-type  (ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI)
//   7'b0000011 -> Load    (LB, LH, LW, LBU, LHU)
//   7'b0100011 -> Store   (SB, SH, SW)
//   7'b1100011 -> Branch  (BEQ, BNE, BLT, BGE, BLTU, BGEU)
//   7'b1101111 -> JAL
//   7'b1100111 -> JALR
//   7'b0110111 -> LUI
//   7'b0010111 -> AUIPC
//==============================================================================

`timescale 1ns / 1ps

module control_unit (
    input  wire [6:0] opcode,         // Instruction [6:0]

    // Register file controls
    output reg        reg_write,      // Enable write to register file
    
    // Immediate source
    output reg  [2:0] imm_src,        // Immediate type: 000=I, 001=S, 010=B, 011=J, 100=U

    // ALU controls
    output reg        alu_src,        // 0=reg(rs2), 1=immediate
    output reg  [1:0] alu_op,         // To ALU decoder

    // Memory controls
    output reg        mem_write,      // Enable data memory write

    // Writeback controls
    output reg  [1:0] result_src,     // 00=ALU result, 01=memory data, 10=PC+4

    // Branch / Jump controls
    output reg        branch,         // Conditional branch instruction
    output reg        jump            // Unconditional jump (JAL / JALR)
);

    always @(*) begin
        // Safe defaults (NOP-like)
        reg_write  = 1'b0;
        imm_src    = 3'b000;
        alu_src    = 1'b0;
        mem_write  = 1'b0;
        result_src = 2'b00;
        branch     = 1'b0;
        jump       = 1'b0;
        alu_op     = 2'b00;

        case (opcode)
            //------------------------------------------------------------------
            // R-type: ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU
            //------------------------------------------------------------------
            7'b0110011: begin
                reg_write  = 1'b1;
                alu_src    = 1'b0;   // Use rs2
                alu_op     = 2'b10;  // Decode from funct3/funct7
            end

            //------------------------------------------------------------------
            // I-type ALU: ADDI, ANDI, ORI, XORI, SLTI, SLTIU, SLLI, SRLI, SRAI
            //------------------------------------------------------------------
            7'b0010011: begin
                reg_write  = 1'b1;
                imm_src    = 3'b000; // I-type immediate
                alu_src    = 1'b1;   // Use immediate
                alu_op     = 2'b10;  // Decode from funct3/funct7
            end

            //------------------------------------------------------------------
            // Load: LB, LH, LW, LBU, LHU
            //------------------------------------------------------------------
            7'b0000011: begin
                reg_write  = 1'b1;
                imm_src    = 3'b000; // I-type immediate
                alu_src    = 1'b1;   // Address = rs1 + imm
                alu_op     = 2'b00;  // ADD
                result_src = 2'b01;  // Write memory data to rd
            end

            //------------------------------------------------------------------
            // Store: SB, SH, SW
            //------------------------------------------------------------------
            7'b0100011: begin
                imm_src    = 3'b001; // S-type immediate
                alu_src    = 1'b1;   // Address = rs1 + imm
                alu_op     = 2'b00;  // ADD
                mem_write  = 1'b1;
            end

            //------------------------------------------------------------------
            // Branch: BEQ, BNE, BLT, BGE, BLTU, BGEU
            //------------------------------------------------------------------
            7'b1100011: begin
                imm_src    = 3'b010; // B-type immediate
                alu_src    = 1'b0;   // Compare rs1 and rs2
                alu_op     = 2'b01;  // Branch comparison
                branch     = 1'b1;
            end

            //------------------------------------------------------------------
            // JAL: rd = PC+4; PC = PC + J-imm
            //------------------------------------------------------------------
            7'b1101111: begin
                reg_write  = 1'b1;
                imm_src    = 3'b011; // J-type immediate
                result_src = 2'b10;  // rd = PC+4
                jump       = 1'b1;
            end

            //------------------------------------------------------------------
            // JALR: rd = PC+4; PC = rs1 + I-imm
            //------------------------------------------------------------------
            7'b1100111: begin
                reg_write  = 1'b1;
                imm_src    = 3'b000; // I-type immediate
                alu_src    = 1'b1;   // PC target = rs1 + imm
                alu_op     = 2'b00;  // ADD
                result_src = 2'b10;  // rd = PC+4
                jump       = 1'b1;
            end

            //------------------------------------------------------------------
            // LUI: rd = {imm, 12'b0}
            //------------------------------------------------------------------
            7'b0110111: begin
                reg_write  = 1'b1;
                imm_src    = 3'b100; // U-type immediate
                alu_src    = 1'b1;   // imm passed through ALU
                alu_op     = 2'b11;  // ALU decoder will output ADD (0 + imm)
            end

            //------------------------------------------------------------------
            // AUIPC: rd = PC + {imm, 12'b0}
            //------------------------------------------------------------------
            7'b0010111: begin
                reg_write  = 1'b1;
                imm_src    = 3'b100; // U-type immediate
                alu_src    = 1'b1;
                alu_op     = 2'b00;  // ADD (PC + imm)
            end

            default: begin
                // No operation
            end
        endcase
    end

endmodule
