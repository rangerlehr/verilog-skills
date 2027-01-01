// ************************************************************
// Module name      : pipe_reg
// Version          : 1.0
// Abstract         : N stage register pipeline, ready/valid
// Clock            : clk_sys, free running
// Reset            : rst_sys_n, async assert, sync release
// Latency          : STAGE_N cycles
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module pipe_reg
#(
    parameter       DATA_W                  = 8,                // payload width
    parameter       STAGE_N                 = 2                 // number of stages, >= 1
)
(
    input   wire                            clk_sys,            // 100MHz system clock
    input   wire                            rst_sys_n,          // async reset, active low
    input   wire    [DATA_W - 1 : 0]        din,                // input [DATA_W - 1 : 0]
    input   wire                            din_vld,            // input [0 : 0] input valid
    output  wire                            din_rdy,            // output [0 : 0] input ready
    output  wire    [DATA_W - 1 : 0]        dout,               // output [DATA_W - 1 : 0]
    output  wire                            dout_vld,           // output [0 : 0] output valid
    input   wire                            dout_rdy            // input [0 : 0] output ready
);

// ========== INSTANCE EXAMPLE ==========
    /*
    pipe_reg
    #(
        .DATA_W                             (),
        .STAGE_N                            ()
    )
    pipe_reg_inst
    (
        .clk_sys                            (), // 100MHz
        .rst_sys_n                          (),
        .din                                (), // input [DATA_W - 1 : 0]
        .din_vld                            (), // input [0 : 0]

        .din_rdy                            (), // output [0 : 0]
        .dout                               (), // output [DATA_W - 1 : 0]
        .dout_vld                           (), // output [0 : 0]
        .dout_rdy                           ()  // input [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      LAST                    = STAGE_N - 1;      // index of the last stage

// ========== DEFINE SIGNALS ==========
    reg     [DATA_W - 1 : 0]                data_pipe [0:LAST]; // per stage payload
    reg     [LAST : 0]                      vld_pipe;           // per stage valid
    wire                                    advance;            // all stages move together

// ========== MAIN CODE ==========
    /*  Pure register slices: they cut a long combinational path without
        changing behaviour, at the price of STAGE_N cycles of latency.
        All stages shift on the same edge and only when the last stage can
        move on, so a stalled downstream simply freezes the pipe and no
        buffer bookkeeping is needed. Use pipe_reg to break timing, use
        fifo_sync when the two sides must run independently.
    */
    assign advance = ~dout_vld | dout_rdy;
    assign din_rdy = advance;
    assign dout = data_pipe[LAST];
    assign dout_vld = vld_pipe[LAST];

    genvar gi;
    generate
        for (gi = 0; gi < STAGE_N; gi = gi + 1)
        begin : G_STAGE
            if (gi == 0)
            begin : G_HEAD
                always @(posedge clk_sys or negedge rst_sys_n)
                begin
                    if (rst_sys_n == 1'b0)
                    begin
                        data_pipe[0] <= {DATA_W{1'b0}};
                        vld_pipe[0] <= 1'b0;
                    end
                    else if (advance == 1'b1)
                    begin
                        data_pipe[0] <= din;
                        vld_pipe[0] <= din_vld;
                    end
                end
            end
            else
            begin : G_BODY
                always @(posedge clk_sys or negedge rst_sys_n)
                begin
                    if (rst_sys_n == 1'b0)
                    begin
                        data_pipe[gi] <= {DATA_W{1'b0}};
                        vld_pipe[gi] <= 1'b0;
                    end
                    else if (advance == 1'b1)
                    begin
                        data_pipe[gi] <= data_pipe[gi - 1];
                        vld_pipe[gi] <= vld_pipe[gi - 1];
                    end
                end
            end
        end
    endgenerate

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
