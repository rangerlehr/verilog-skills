// ************************************************************
// Module name      : sync_bit
// Version          : 1.0
// Abstract         : One bit level synchronizer, N stages
// Clock            : clk_dst, free running
// Reset            : rst_dst_n, async assert, sync release
// Latency          : STAGE_N cycles
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module sync_bit
#(
    parameter       STAGE_N                 = 2,                // sync stages, 2 or 3
    parameter       INIT_VAL                = 1'b0              // value before first sample
)
(
    input   wire                            clk_dst,            // 100MHz destination clock
    input   wire                            rst_dst_n,          // async reset, active low
    input   wire                            din_async,          // input [0 : 0] from src domain
    output  wire                            dout_sync           // output [0 : 0] dst domain
);

// ========== INSTANCE EXAMPLE ==========
    /*
    sync_bit
    #(
        .STAGE_N                            (),
        .INIT_VAL                           ()
    )
    sync_bit_inst
    (
        .clk_dst                            (), // 100MHz
        .rst_dst_n                          (),

        .din_async                          (), // input [0 : 0]
        .dout_sync                          ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      FF_W                    = STAGE_N;          // width of the shift chain

// ========== DEFINE SIGNALS ==========
    reg     [FF_W - 1 : 0]                  sync_ff;            // chain, MSB is the settled value

// ========== MAIN CODE ==========
    /*  The first flip flop may go metastable when the input changes
        close to the clock edge. Every further stage gives the previous
        one a full clock period to resolve, so the MSB is stable.
        Use STAGE_N = 2 for normal cases, 3 when the destination clock
        is much faster than the source or the device margin is low.
    */
    always @(posedge clk_dst or negedge rst_dst_n)
    begin
        if (rst_dst_n == 1'b0)
            sync_ff <= {FF_W{INIT_VAL}};
        else
            sync_ff <= {sync_ff[FF_W - 2 : 0], din_async};
    end

    assign dout_sync = sync_ff[FF_W - 1];

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
