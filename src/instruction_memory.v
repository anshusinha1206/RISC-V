//==============================================================================
// Module  : instruction_memory.v
// Project : RISC-V 32-bit Single-Cycle Processor (RV32I)
// Author  : [Your Name]
// Date    : 2024
//
// Description:
//   Synchronous-read, read-only instruction memory (ROM).
//   - Word-addressable: address bits [9:2] index 256 x 32-bit words (1 KB)
//   - Instructions are loaded from a $readmemh file at simulation time
//   - In synthesis the memory infers a Block RAM or distributed RAM
//
// Usage:
//   Populate "program.mem" with hex instruction words (one per line).
//   Example (ADDI x1, x0, 5):  00500093
//==============================================================================

`timescale 1ns / 1ps

module instruction_memory #(
    parameter MEM_DEPTH = 256,             // Number of 32-bit words
    parameter MEM_FILE  = "program.mem"    // Hex initialisation file
)(
    input  wire [31:0] addr,    // Byte address from PC
    output wire [31:0] instr    // 32-bit instruction word
);

    reg [31:0] mem [0:MEM_DEPTH-1];

    // Load program at elaboration time
    initial begin
        $readmemh(MEM_FILE, mem);
    end

    // Word-aligned access: drop the 2 LSBs (byte → word index)
    assign instr = mem[addr[9:2]];

endmodule
