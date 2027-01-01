// ************************************************************
// Module name      : rst_sync
// Version          : 1.0
// Abstract         : Async assert, sync release resets
// Clock            : clk, free running
// Reset            : rst_in_n, async assert
// Latency          : STAGE_N cycles release
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module rst_sync
#(
    parameter       STAGE_N                 = 2                 // release stages, 2 or 3
)
(
    input   wire                            clk,                // 100MHz system clock
    input   wire                            rst_in_n,           // async reset from pad
    output  wire                            rst_out_n           // output [0 : 0] to logic
);

// ========== INSTANCE EXAMPLE ==========
    /*
    rst_sync
    #(
        .STAGE_N                            ()
    )
    rst_sync_inst
    (
        .clk                                (), // 100MHz
        .rst_in_n                           (),
        .rst_out_n                          ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      FF_W                    = STAGE_N;          // width of the release chain

// ========== DEFINE SIGNALS ==========
    reg     [FF_W - 1 : 0]                  sync_ff;            // release chain, MSB drives logic

// ========== MAIN CODE ==========
    /*  Assertion is asynchronous so that the design is held in reset even
        when no clock is running. Release is synchronous: the chain shifts
        ones in, so every flop leaves reset on the same clock edge and the
        whole design starts in the same cycle.
        rst_in_n must be a clean signal (from a pin or a register), never
        the output of combinational logic.
    */
    always @(posedge clk or negedge rst_in_n)
    begin
        if (rst_in_n == 1'b0)
            sync_ff <= {FF_W{1'b0}};
        else
            sync_ff <= {sync_ff[FF_W - 2 : 0], 1'b1};
    end

    assign rst_out_n = sync_ff[FF_W - 1];

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
