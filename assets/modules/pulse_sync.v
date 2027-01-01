// ************************************************************
// Module name      : pulse_sync
// Version          : 1.0
// Abstract         : Pulse from src clock to dst clock
// Clock            : clk_src and clk_dst, asynchronous
// Reset            : rst_src_n and rst_dst_n, async assert
// Latency          : SYNC_N + 2 dst cycles
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module pulse_sync
#(
    parameter       SYNC_STAGE              = 2                 // sync stages, 2 or 3
)
(
    input   wire                            clk_src,            // 100MHz source clock
    input   wire                            rst_src_n,          // async reset, active low
    input   wire                            pulse_in,           // input [0 : 0] src pulse
    input   wire                            clk_dst,            // 50MHz destination clock
    input   wire                            rst_dst_n,          // async reset, active low
    output  wire                            pulse_out           // output [0 : 0] dst pulse
);

// ========== INSTANCE EXAMPLE ==========
    /*
    pulse_sync
    #(
        .SYNC_STAGE                         ()
    )
    pulse_sync_inst
    (
        .clk_src                            (), // 100MHz
        .rst_src_n                          (),
        .pulse_in                           (), // input [0 : 0]

        .clk_dst                            (), // 50MHz
        .rst_dst_n                          (),
        .pulse_out                          ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    // clamp to 2 so that the shift chain is never empty
    localparam      SYNC_N                  = (SYNC_STAGE < 2) ? 2 : SYNC_STAGE;

// ========== DEFINE SIGNALS ==========
    reg                                     tog;                // level toggled by each input pulse
    reg     [SYNC_N - 1 : 0]                sync_chain;         // toggle chain in dst domain
    reg                                     tog_d;              // delayed synchronized toggle

// ========== MAIN CODE ==========
    /*  A single cycle pulse can never be sampled directly by a slower
        clock, so the pulse is converted into a level toggle that the
        destination domain can observe at leisure. The destination then
        detects the toggle edge and rebuilds a one cycle pulse.
        Back to back pulses must be at least SYNC_N + 2 destination
        cycles apart, otherwise two pulses merge into one.
    */
    always @(posedge clk_src or negedge rst_src_n)
    begin
        if (rst_src_n == 1'b0)
            tog <= 1'b0;
        else if (pulse_in == 1'b1)
            tog <= ~tog;
    end

    /*  Two stages hide the metastability of the first one; the extra
        register only serves as the edge detection reference.
    */
    always @(posedge clk_dst or negedge rst_dst_n)
    begin
        if (rst_dst_n == 1'b0)
        begin
            sync_chain <= {SYNC_N{1'b0}};
            tog_d <= 1'b0;
        end
        else
        begin
            sync_chain <= {sync_chain[SYNC_N - 2 : 0], tog};
            tog_d <= sync_chain[SYNC_N - 1];
        end
    end

    assign pulse_out = sync_chain[SYNC_N - 1] ^ tog_d;

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
