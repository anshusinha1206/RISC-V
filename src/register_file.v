//==============================================================================
// Module  : register_file.v
// Project : RISC-V 32-bit Single-Cycle Processor (RV32I)
// Author  : [Your Name]
// Date    : 2024
//
// Description:
//   RISC-V RV32I general-purpose register file.
//   - 32 registers, each 32 bits wide (x0..x31)
//   - x0 is hardwired to zero; writes to x0 are silently ignored
//   - Two asynchronous read ports (combinational)
//   - One synchronous write port (rising-edge triggered)
//   - Write occurs only when reg_write is asserted
//==============================================================================

`timescale 1ns / 1ps

module register_file (
    input  wire        clk,         // System clock
    input  wire        reg_write,   // Write enable
    input  wire [ 4:0] rs1_addr,    // Read address 1 (instr[19:15])
    input  wire [ 4:0] rs2_addr,    // Read address 2 (instr[24:20])
    input  wire [ 4:0] rd_addr,     // Write address  (instr[11:7])
    input  wire [31:0] rd_data,     // Write data
    output wire [31:0] rs1_data,    // Read data 1
    output wire [31:0] rs2_data     // Read data 2
);

    // 32 x 32-bit register array
    reg [31:0] registers [31:0];

    // Initialise all registers to zero (simulation / FPGA power-on)
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1)
            registers[i] = 32'b0;
    end

    // Synchronous write; x0 is always zero
    always @(posedge clk) begin
        if (reg_write && (rd_addr != 5'b0))
            registers[rd_addr] <= rd_data;
    end

    // Asynchronous reads; reading x0 always returns zero
    assign rs1_data = (rs1_addr == 5'b0) ? 32'b0 : registers[rs1_addr];
    assign rs2_data = (rs2_addr == 5'b0) ? 32'b0 : registers[rs2_addr];

endmodule
