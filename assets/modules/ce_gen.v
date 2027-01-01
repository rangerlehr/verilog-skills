// ************************************************************
// Module name      : ce_gen
// Version          : 1.0
// Abstract         : Clock enable, one pulse per DIV_N cycles
// Clock            : clk_in, free running
// Reset            : rst_n, async assert, sync release
// Latency          : 1 clk_in cycle pulse
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module ce_gen
#(
    parameter       DIV_N                   = 4,                // divide ratio, >= 2
    parameter       CNT_W                   = 8                 // counter width, 2**CNT_W > DIV_N
)
(
    input   wire                            clk_in,             // 100MHz input clock
    input   wire                            rst_n,              // async reset, active low
    output  wire                            ce                  // output [0 : 0] enable pulse
);

// ========== INSTANCE EXAMPLE ==========
    /*
    ce_gen
    #(
        .DIV_N                              (),
        .CNT_W                              ()
    )
    ce_gen_inst
    (
        .clk_in                             (), // 100MHz
        .rst_n                              (),
        .ce                                 ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      CNT_MAX                 = DIV_N - 1;        // last count value

// ========== DEFINE SIGNALS ==========
    reg     [CNT_W - 1 : 0]                 cnt;                // cycle counter

// ========== MAIN CODE ==========
    /*  A divided clock is not a clock: it has no dedicated buffer, no
        global routing and its delay differs from flop to flop. Enabling
        a flop for one cycle in DIV_N does the same job inside the original
        clock domain, keeps one clock and one edge, and stays visible to
        static timing analysis. Use clk_div only when a real clock must
        leave the device or feed a hard block.
    */
    always @(posedge clk_in or negedge rst_n)
    begin
        if (rst_n == 1'b0)
            cnt <= {CNT_W{1'b0}};
        else if (cnt == CNT_MAX)
            cnt <= {CNT_W{1'b0}};
        else
            cnt <= cnt + {{(CNT_W - 1){1'b0}}, 1'b1};
    end

    assign ce = (cnt == CNT_MAX);

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
