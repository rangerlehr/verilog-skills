// ************************************************************
// Module name      : prbs_gen
// Version          : 1.0
// Abstract         : Maximal length LFSR pseudo random source
// Clock            : clk_sys, free running
// Reset            : rst_sys_n, async assert, sync release
// Latency          : 1 cycle when ce is high
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module prbs_gen
#(
    parameter       WIDTH                   = 16,               // LFSR width
    parameter       TAPS                    = 16'hB400,         // feedback taps, width = WIDTH
    parameter       SEED                    = 16'h0001          // start state, never all zero
)
(
    input   wire                            clk_sys,            // 100MHz system clock
    input   wire                            rst_sys_n,          // async reset, active low
    input   wire                            ce,                 // input [0 : 0] step enable
    output  wire    [WIDTH - 1 : 0]         prbs_o,             // output [WIDTH - 1 : 0]
    output  wire                            prbs_vld            // output [0 : 0] new value
);

// ========== INSTANCE EXAMPLE ==========
    /*
    prbs_gen
    #(
        .WIDTH                              (),
        .TAPS                               (),
        .SEED                               ()
    )
    prbs_gen_inst
    (
        .clk_sys                            (), // 100MHz
        .rst_sys_n                          (),
        .ce                                 (), // input [0 : 0]
        .prbs_o                             (), // output [WIDTH - 1 : 0]
        .prbs_vld                           ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========

// ========== DEFINE SIGNALS ==========
    reg     [WIDTH - 1 : 0]                 lfsr;               // current state, also the output
    wire                                    fb;                 // feedback bit, the shifted out lsb

// ========== MAIN CODE ==========
    /*  Fibonacci LFSR: the lsb is shifted out and fed back into the taps.
        With a primitive polynomial the period is 2**WIDTH - 1 and every
        non zero state appears exactly once, which makes it a cheap source
        of random stimulus. TAPS must be the bit mask of a primitive
        polynomial of this width and SEED must never be all zero,
        otherwise the register locks up at zero.
        Default 16 bit value 0xB400 gives the maximal period 65535.
    */
    assign fb = lfsr[0];

    always @(posedge clk_sys or negedge rst_sys_n)
    begin
        if (rst_sys_n == 1'b0)
            lfsr <= SEED;
        else if (ce == 1'b1) begin
            if (fb == 1'b1)
                lfsr <= (lfsr >> 1) ^ TAPS;
            else
                lfsr <= lfsr >> 1;
        end
    end

    assign prbs_o   = lfsr;
    assign prbs_vld = ce;

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
