// ************************************************************
// Module name      : pkt_pipe
// Version          : 1.0
// Abstract         : Two stage pipeline with valid/ready handshake
// Clock            : clk_sys 100MHz, single domain
// Reset            : rst_sys_n, async assert, sync release
// Latency          : 2 cycles from din_vld to dout_vld
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
// Template notes (delete this block after copying):
//   1. Rename the file (e.g. my_mod.v) and the module (my_mod),
//      both must match and be all lowercase (MOD-01).
//   2. Keep the six sections in fixed order:
//      instance -> parameters -> signals -> main code -> debug.
//   3. Align columns as LEX-19. No begin/end for single-statement
//      if; add it for multi-statement and keep begin on the if line.
//   4. Put begin of always on its own line, aligned with always.
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module pkt_pipe
#(
    parameter       DATA_W                  = 8,
    parameter       DEPTH                   = 16
)
(
    // ---- clock & reset ----
    input   wire                            clk_sys,            // 100MHz system clock
    input   wire                            rst_sys_n,          // async reset, active low
    // ---- input bus ----
    input   wire    [DATA_W - 1 : 0]        din,                // input data
    input   wire                            din_vld,            // input valid
    output  wire                            din_rdy,            // input ready
    // ---- output bus ----
    output  reg     [DATA_W - 1 : 0]        dout,               // output data
    output  reg                             dout_vld,           // output valid
    input   wire                            dout_rdy            // output ready
);

// ========== INSTANCE EXAMPLE ==========
    /*
    pkt_pipe
    #(
        .DATA_W                             (),
        .DEPTH                              ()
    )
    pkt_pipe_inst
    (
        .clk_sys                            (), // 100MHz
        .rst_sys_n                          (),

        .din                                (), // input [DATA_W - 1 : 0]
        .din_vld                            (), // input [0 : 0]
        .din_rdy                            (), // input [0 : 0]

        .dout                               (), // output [DATA_W - 1 : 0]
        .dout_vld                           (), // output [0 : 0]
        .dout_rdy                           ()  // input [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      CNT_W                   = 8;

// ========== DEFINE SIGNALS ==========
    reg     [DATA_W - 1 : 0]                stage_d;            // stage 1 data
    reg                                     stage_vld;          // stage 1 valid
    wire                                    stage_ce;           // stage 1 advance
    reg     [CNT_W - 1 : 0]                 pkt_cnt;            // packet counter

// ========== MAIN CODE ==========
    // stage 1 can advance when downstream accepts or stage 1 is empty
    assign stage_ce = dout_rdy | ~stage_vld;
    assign din_rdy  = stage_ce;

    // two stage pipeline, single clock, full reset coverage
    always @(posedge clk_sys or negedge rst_sys_n)
    begin
        if (rst_sys_n == 1'b0)
        begin
            stage_d <= {DATA_W{1'b0}};
            stage_vld <= 1'b0;
            dout <= {DATA_W{1'b0}};
            dout_vld <= 1'b0;
            pkt_cnt <= {CNT_W{1'b0}};
        end
        else
        begin
            if (stage_ce)
            begin
                stage_d <= din;
                stage_vld <= din_vld & din_rdy;
            end

            if (dout_rdy | ~dout_vld)
            begin
                dout <= stage_d;
                dout_vld <= stage_vld;
            end

            if (din_vld & din_rdy)
                pkt_cnt <= pkt_cnt + {{(CNT_W-1){1'b0}}, 1'b1};
        end
    end

// ========== SUB-MODULE & IP ==========
    /*  Fill this section when the module has sub-modules. Connect by name,
        one port per line, instance name = <module>_inst (LEX-07).
        NOTE: with `default_nettype none some tools require signals to be
        declared before use; if you get "undeclared", move this
        section below DEFINE SIGNALS.
    */

    fifo_sync
    #(
        .DATA_W                             (DATA_W             ),
        .DEPTH                              (DEPTH              )
    )
    fifo_sync_inst0
    (
        .clk_sys                            (clk_sys            ), // 100MHz
        .rst_sys_n                          (rst_sys_n          ),
    
        .din                                (din                ), // input [DATA_W - 1 : 0]
        .din_vld                            (din_vld            ), // input [0 : 0]
        .dout                               (stage_d            ), // output [DATA_W - 1 : 0]
        .dout_vld                           (stage_vld          )  // output [0 : 0]
    );

// ========== DEBUG ==========

endmodule

`default_nettype wire
