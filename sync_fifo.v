`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 14.08.2026 12:27:14
// Design Name: 
// Module Name: sync_fifo
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


// ============================================================================
// sync_fifo.v
//
// Synchronous FIFO, single clock domain.
//   WIDTH = 8, DEPTH = 8 (3-bit index)
//
// Full/empty disambiguation: pointers are 1 bit wider than needed to index
// the memory (4 bits for a depth-8 FIFO). The extra MSB acts as a wrap
// counter - each time a pointer wraps past the top of the memory, that bit
// toggles. Lower 3 bits equal + MSBs equal  -> empty (same lap, same slot).
// Lower 3 bits equal + MSBs differ          -> full  (write lapped read).
// This avoids needing a separate up/down counter just to break the
// pointer-equal ambiguity.
// ============================================================================

module sync_fifo #(
    parameter WIDTH = 8,
    parameter DEPTH = 8,                 // must be a power of 2
    parameter PTR_W = 3                  // index bits = log2(DEPTH)
)(
    input  wire             clk,
    input  wire             rst_n,       // async active-low reset
    input  wire             wr_en,
    input  wire [WIDTH-1:0] data_in,
    input  wire             rd_en,
    output reg  [WIDTH-1:0] data_out,
    output wire             full,
    output wire             empty
);

    reg [WIDTH-1:0]  mem [0:DEPTH-1];
    reg [PTR_W:0]    wr_ptr;             // PTR_W+1 bits: index + wrap bit
    reg [PTR_W:0]    rd_ptr;

    wire [PTR_W-1:0] wr_idx = wr_ptr[PTR_W-1:0];
    wire [PTR_W-1:0] rd_idx = rd_ptr[PTR_W-1:0];

    assign empty = (wr_ptr == rd_ptr);
    assign full  = (wr_idx == rd_idx) && (wr_ptr[PTR_W] != rd_ptr[PTR_W]);

    wire do_write = wr_en && !full;
    wire do_read  = rd_en && !empty;

    // ---------------- Write side ----------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= 0;
        end else if (do_write) begin
            mem[wr_idx] <= data_in;
            wr_ptr      <= wr_ptr + 1'b1;   // rolls the wrap (MSB) bit naturally
        end
    end

    // ---------------- Read side ----------------
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_ptr   <= 0;
            data_out <= {WIDTH{1'b0}};
        end else if (do_read) begin
            data_out <= mem[rd_idx];
            rd_ptr   <= rd_ptr + 1'b1;
        end
    end

endmodule
