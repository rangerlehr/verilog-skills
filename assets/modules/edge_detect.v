// ************************************************************
// Module name      : edge_detect
// Version          : 1.0
// Abstract         : Edge detect, 1 cycle pulse per edge
// Clock            : clk_sys, free running
// Reset            : rst_sys_n, async assert, sync release
// Latency          : 1 cycle pulse
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module edge_detect
#(
    parameter       INIT_VAL                = 1'b0              // level before first sample
)
(
    input   wire                            clk_sys,            // 100MHz system clock
    input   wire                            rst_sys_n,          // async reset, active low
    input   wire                            sig_in,             // input [0 : 0] local signal
    output  wire                            rise_o,             // output [0 : 0] rising edge
    output  wire                            fall_o,             // output [0 : 0] falling edge
    output  wire                            both_o              // output [0 : 0] any edge
);

// ========== INSTANCE EXAMPLE ==========
    /*
    edge_detect
    #(
        .INIT_VAL                           ()
    )
    edge_detect_inst
    (
        .clk_sys                            (), // 100MHz
        .rst_sys_n                          (),

        .sig_in                             (), // input [0 : 0]
        .rise_o                             (), // output [0 : 0]
        .fall_o                             (), // output [0 : 0]
        .both_o                             ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      SMP_W                   = 1;                // sample register width

// ========== DEFINE SIGNALS ==========
    reg                                     sig_d;              // one cycle delayed sample

// ========== MAIN CODE ==========
    /*  Edge detection by comparing the current sample with the previous
        one. sig_in must already belong to clk_sys: if it comes from
        another clock domain, run it through sync_bit first, otherwise
        the detected edge itself is not stable.
    */
    always @(posedge clk_sys or negedge rst_sys_n)
    begin
        if (rst_sys_n == 1'b0)
            sig_d <= INIT_VAL;
        else
            sig_d <= sig_in;
    end

    assign rise_o = sig_in & ~sig_d;
    assign fall_o = ~sig_in & sig_d;
    assign both_o = sig_in ^ sig_d;

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
