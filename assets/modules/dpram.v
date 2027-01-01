// ************************************************************
// Module name      : dpram
// Version          : 1.0
// Abstract         : Simple dual port RAM, 1 write 1 read
// Clock            : clk_a for write, clk_b for read
// Reset            : none, memory content is not reset
// Latency          : registered read, 1 cycle
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module dpram
#(
    parameter       DATA_W                  = 8,                // word width
    parameter       DEPTH_LOG2              = 4                 // depth = 1 << DEPTH_LOG2
)
(
    input   wire                            clk_a,              // 100MHz write clock
    input   wire                            we_a,               // input [0 : 0] write enable
    input   wire    [DEPTH_LOG2 - 1 : 0]    addr_a,             // input [DEPTH_LOG2 - 1 : 0]
    input   wire    [DATA_W - 1 : 0]        din_a,              // input [DATA_W - 1 : 0]
    input   wire                            clk_b,              // 100MHz read clock
    input   wire    [DEPTH_LOG2 - 1 : 0]    addr_b,             // input [DEPTH_LOG2 - 1 : 0]
    output  reg     [DATA_W - 1 : 0]        dout_b              // output [DATA_W - 1 : 0]
);

// ========== INSTANCE EXAMPLE ==========
    /*
    dpram
    #(
        .DATA_W                             (),
        .DEPTH_LOG2                         ()
    )
    dpram_inst
    (
        .clk_a                              (), // 100MHz
        .we_a                               (), // input [0 : 0]
        .addr_a                             (), // input [DEPTH_LOG2 - 1 : 0]
        .din_a                              (), // input [DATA_W - 1 : 0]

        .clk_b                              (), // 100MHz
        .addr_b                             (), // input [DEPTH_LOG2 - 1 : 0]
        .dout_b                             ()  // output [DATA_W - 1 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      DEPTH                   = 1 << DEPTH_LOG2;  // number of words

// ========== DEFINE SIGNALS ==========
    reg     [DATA_W - 1 : 0]                mem [0 : DEPTH - 1];

// ========== MAIN CODE ==========
    /*  Both ports are registered and the array has no reset, which is the
        shape every block RAM primitive expects. Keeping the write and the
        read in separate always blocks makes the two ports obvious; adding
        a reset to the array would force the tool into distributed RAM.
        When both ports use one clock, tie clk_a and clk_b together.
    */
    always @(posedge clk_a)
    begin
        if (we_a == 1'b1)
            mem[addr_a] <= din_a;
    end

    always @(posedge clk_b)
    begin
        dout_b <= mem[addr_b];
    end

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
