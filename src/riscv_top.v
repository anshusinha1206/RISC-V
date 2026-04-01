//==============================================================================
// Module  : riscv_top.v
// Project : RISC-V 32-bit Single-Cycle Processor (RV32I)
// Author  : [Your Name]
// Date    : 2024
//
// Description:
//   Top-level integration of all datapath and control components for a
//   fully functional RV32I single-cycle processor.
//
// Datapath overview:
//
//   ┌──────────┐    ┌──────────┐    ┌─────────────┐
//   │    PC    │───►│ Inst Mem │───►│ Control Unit│
//   └────┬─────┘    └──────────┘    └──────┬──────┘
//        │                                 │
//        │         ┌───────────────────────▼──────────────────┐
//        │         │              DATAPATH                     │
//        │         │  Reg File ─► ALU ─► Data Mem ─► Writeback│
//        │         └──────────────────────────────────────────┘
//        │
//   ┌────▼─────────────────────────────────────────────────┐
//   │  PC Next Logic:                                       │
//   │    PC+4  (sequential)                                 │
//   │    PC+imm (branch taken / JAL)                       │
//   │    rs1+imm (JALR)                                     │
//   └──────────────────────────────────────────────────────┘
//
// Supported instructions: All RV32I (R / I / S / B / U / J types)
//==============================================================================

`timescale 1ns / 1ps

module riscv_top (
    input  wire        clk,
    input  wire        rst_n        // Active-low synchronous reset
);

    //==========================================================================
    // Wire declarations
    //==========================================================================

    // PC signals
    wire [31:0] pc_current, pc_next, pc_plus4, pc_branch_target, pc_jump_target;

    // Instruction decode
    wire [31:0] instruction;
    wire [ 6:0] opcode;
    wire [ 4:0] rs1_addr, rs2_addr, rd_addr;
    wire [ 2:0] funct3;
    wire [ 6:0] funct7;

    // Control signals
    wire        reg_write, alu_src, mem_write, branch, jump;
    wire [ 1:0] alu_op, result_src;
    wire [ 2:0] imm_src;

    // Immediate
    wire [31:0] imm_ext;

    // Register file
    wire [31:0] rs1_data, rs2_data;

    // ALU
    wire [31:0] alu_operand_b;
    wire [31:0] alu_result;
    wire        zero_flag;
    wire [ 3:0] alu_ctrl;

    // Memory
    wire [31:0] mem_read_data;

    // Writeback
    wire [31:0] rd_write_data;

    // Branch / Jump
    wire        pc_branch;
    wire        pc_sel;      // 0 = PC+4, 1 = branch/jump target

    // For AUIPC and LUI: first ALU operand mux (PC or rs1)
    wire [31:0] alu_operand_a;

    //==========================================================================
    // Instruction field extraction
    //==========================================================================
    assign opcode   = instruction[ 6: 0];
    assign rd_addr  = instruction[11: 7];
    assign funct3   = instruction[14:12];
    assign rs1_addr = instruction[19:15];
    assign rs2_addr = instruction[24:20];
    assign funct7   = instruction[31:25];

    //==========================================================================
    // Program Counter (PC)
    //==========================================================================
    // pc_next selection:
    //   JALR  : alu_result (rs1 + imm, LSB cleared per spec)
    //   JAL   : pc_branch_target (PC + J-imm)
    //   Branch: pc_branch_target (PC + B-imm) when taken, else PC+4
    //   Others: PC + 4

    assign pc_plus4         = pc_current + 32'd4;
    assign pc_branch_target = pc_current + imm_ext;                       // JAL / Branch

    // JALR uses ALU result (rs1 + I-imm); clear LSB per RISC-V spec
    assign pc_jump_target   = (opcode == 7'b1100111)
                               ? {alu_result[31:1], 1'b0}                  // JALR
                               : pc_branch_target;                         // JAL

    assign pc_sel  = jump | pc_branch;
    assign pc_next = pc_sel ? pc_jump_target : pc_plus4;

    reg [31:0] pc_reg;
    always @(posedge clk) begin
        if (!rst_n)
            pc_reg <= 32'b0;
        else
            pc_reg <= pc_next;
    end
    assign pc_current = pc_reg;

    //==========================================================================
    // Instruction Memory
    //==========================================================================
    instruction_memory imem (
        .addr  (pc_current),
        .instr (instruction)
    );

    //==========================================================================
    // Control Unit
    //==========================================================================
    control_unit ctrl (
        .opcode    (opcode),
        .reg_write (reg_write),
        .imm_src   (imm_src),
        .alu_src   (alu_src),
        .alu_op    (alu_op),
        .mem_write (mem_write),
        .result_src(result_src),
        .branch    (branch),
        .jump      (jump)
    );

    //==========================================================================
    // Immediate Generator
    //==========================================================================
    imm_gen ig (
        .instruction (instruction),
        .imm_src     (imm_src),
        .imm_ext     (imm_ext)
    );

    //==========================================================================
    // Register File
    //==========================================================================
    register_file rf (
        .clk       (clk),
        .reg_write (reg_write),
        .rs1_addr  (rs1_addr),
        .rs2_addr  (rs2_addr),
        .rd_addr   (rd_addr),
        .rd_data   (rd_write_data),
        .rs1_data  (rs1_data),
        .rs2_data  (rs2_data)
    );

    //==========================================================================
    // ALU Decoder
    //==========================================================================
    alu_decoder adec (
        .alu_op   (alu_op),
        .funct3   (funct3),
        .funct7b5 (funct7[5]),
        .op5      (opcode[5]),
        .alu_ctrl (alu_ctrl)
    );

    //==========================================================================
    // ALU Operand Muxes
    //   Operand A: PC (AUIPC) or rs1 (all others)
    //   Operand B: imm (alu_src=1) or rs2 (alu_src=0)
    //==========================================================================
    assign alu_operand_a = (opcode == 7'b0010111) ? pc_current : rs1_data; // AUIPC / others
    assign alu_operand_b = alu_src ? imm_ext : rs2_data;

    // LUI: ALU computes 0 + imm, so force operand_a to 0 for LUI
    wire [31:0] alu_in_a;
    assign alu_in_a = (opcode == 7'b0110111) ? 32'b0 : alu_operand_a;     // LUI: 0 + imm

    //==========================================================================
    // ALU
    //==========================================================================
    alu alu_inst (
        .operand_a  (alu_in_a),
        .operand_b  (alu_operand_b),
        .alu_ctrl   (alu_ctrl),
        .alu_result (alu_result),
        .zero_flag  (zero_flag)
    );

    //==========================================================================
    // Branch Controller
    //==========================================================================
    branch_ctrl bctrl (
        .branch    (branch),
        .funct3    (funct3),
        .alu_result(alu_result),
        .zero_flag (zero_flag),
        .pc_branch (pc_branch)
    );

    //==========================================================================
    // Data Memory
    //==========================================================================
    data_memory dmem (
        .clk        (clk),
        .mem_write  (mem_write),
        .funct3     (funct3),
        .addr       (alu_result),
        .write_data (rs2_data),
        .read_data  (mem_read_data)
    );

    //==========================================================================
    // Writeback Mux
    //   result_src: 00 = ALU result
    //               01 = Memory data (load)
    //               10 = PC + 4  (JAL / JALR link)
    //==========================================================================
    assign rd_write_data = (result_src == 2'b00) ? alu_result    :
                           (result_src == 2'b01) ? mem_read_data :
                                                   pc_plus4;

endmodule
