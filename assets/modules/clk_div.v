// ************************************************************
// Module name      : clk_div
// Version          : 1.0
// Abstract         : Clock divider, 50% duty when DIV_N even
// Clock            : clk_in, free running
// Reset            : rst_n, async assert, sync release
// Latency          : DIV_N clk_in cycles
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module clk_div
#(
    parameter       DIV_N                   = 4,                // divide ratio, >= 2
    parameter       CNT_W                   = 8                 // counter width, 2**CNT_W > DIV_N
)
(
    input   wire                            clk_in,             // 100MHz input clock
    input   wire                            rst_n,              // async reset, active low
    output  wire                            clk_out             // output [0 : 0] divided clock
);

// ========== INSTANCE EXAMPLE ==========
    /*
    clk_div
    #(
        .DIV_N                              (),
        .CNT_W                              ()
    )
    clk_div_inst
    (
        .clk_in                             (), // 100MHz
        .rst_n                              (),
        .clk_out                            ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      HALF_N                  = DIV_N / 2;        // half period, integer division

// ========== DEFINE SIGNALS ==========
    reg     [CNT_W - 1 : 0]                 cnt;                // cycle counter
    reg                                     clk_out_r;          // divided clock register

// ========== MAIN CODE ==========
    /*  Integers only: the output toggles at the half period and at the end
        of the period. For an even DIV_N the two halves are equal, so the
        duty is 50%. For an odd DIV_N one half is one cycle longer and a
        true 50% duty would need both clock edges, which SYN-20 forbids
        inside one module. Prefer ce_gen and a clock enable when the
        divided clock is only used internally.
    */
    assign clk_out = clk_out_r;

    always @(posedge clk_in or negedge rst_n)
    begin
        if (rst_n == 1'b0)
        begin
            cnt <= {CNT_W{1'b0}};
            clk_out_r <= 1'b0;
        end
        else if (cnt == (DIV_N - 1))
        begin
            cnt <= {CNT_W{1'b0}};
            clk_out_r <= ~clk_out_r;
        end
        else
        begin
            cnt <= cnt + {{(CNT_W - 1){1'b0}}, 1'b1};
            if (cnt == (HALF_N - 1))
                clk_out_r <= ~clk_out_r;
        end
    end

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
