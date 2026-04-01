//==============================================================================
// Module  : data_memory.v
// Project : RISC-V 32-bit Single-Cycle Processor (RV32I)
// Author  : [Your Name]
// Date    : 2024
//
// Description:
//   Synchronous-write, asynchronous-read data memory (RAM).
//   - 256 x 32-bit words (1 KB), byte-addressable
//   - Supports byte (8-bit), halfword (16-bit), and word (32-bit) accesses
//   - Write is synchronous (rising clock edge, gated by mem_write)
//   - Read is asynchronous (combinational), controlled by funct3
//
// funct3 Encoding:
//   3'b000 -> LB  / SB   (byte,       sign-extended read)
//   3'b001 -> LH  / SH   (halfword,   sign-extended read)
//   3'b010 -> LW  / SW   (word)
//   3'b100 -> LBU        (byte,       zero-extended read)
//   3'b101 -> LHU        (halfword,   zero-extended read)
//==============================================================================

`timescale 1ns / 1ps

module data_memory #(
    parameter MEM_DEPTH = 256    // Number of 32-bit words
)(
    input  wire        clk,
    input  wire        mem_write, // Write enable
    input  wire [ 2:0] funct3,    // Access size / sign control
    input  wire [31:0] addr,      // Byte address
    input  wire [31:0] write_data,// Data to write
    output reg  [31:0] read_data  // Data read out
);

    // Byte-addressable storage (4 bytes per word)
    reg [7:0] mem [0:(MEM_DEPTH*4)-1];

    integer j;
    initial begin
        for (j = 0; j < MEM_DEPTH*4; j = j + 1)
            mem[j] = 8'b0;
    end

    // -------------------------------------------------------------------------
    // Synchronous Write
    // -------------------------------------------------------------------------
    always @(posedge clk) begin
        if (mem_write) begin
            case (funct3)
                3'b000: begin // SB — store byte
                    mem[addr]     <= write_data[7:0];
                end
                3'b001: begin // SH — store halfword (little-endian)
                    mem[addr]     <= write_data[7:0];
                    mem[addr+1]   <= write_data[15:8];
                end
                3'b010: begin // SW — store word (little-endian)
                    mem[addr]     <= write_data[7:0];
                    mem[addr+1]   <= write_data[15:8];
                    mem[addr+2]   <= write_data[23:16];
                    mem[addr+3]   <= write_data[31:24];
                end
                default: ; // Unsupported size
            endcase
        end
    end

    // -------------------------------------------------------------------------
    // Asynchronous Read
    // -------------------------------------------------------------------------
    always @(*) begin
        case (funct3)
            3'b000: // LB  — sign-extend byte
                read_data = {{24{mem[addr][7]}}, mem[addr]};
            3'b001: // LH  — sign-extend halfword (little-endian)
                read_data = {{16{mem[addr+1][7]}},
                              mem[addr+1], mem[addr]};
            3'b010: // LW  — full word (little-endian)
                read_data = {mem[addr+3], mem[addr+2],
                             mem[addr+1], mem[addr]};
            3'b100: // LBU — zero-extend byte
                read_data = {24'b0, mem[addr]};
            3'b101: // LHU — zero-extend halfword (little-endian)
                read_data = {16'b0, mem[addr+1], mem[addr]};
            default:
                read_data = 32'b0;
        endcase
    end

endmodule
