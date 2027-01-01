// ************************************************************
// Module name      : bus_handshake
// Version          : 1.0
// Abstract         : Multi bit crossing with handshake
// Clock            : clk_src and clk_dst, asynchronous
// Reset            : rst_src_n and rst_dst_n, async assert
// Latency          : SYNC_N + 3 dst cycles
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module bus_handshake
#(
    parameter       DATA_W                  = 8,                // payload width
    parameter       SYNC_STAGE              = 2                 // sync stages, 2 or 3
)
(
    input   wire                            clk_src,            // 100MHz source clock
    input   wire                            rst_src_n,          // async reset, active low
    input   wire    [DATA_W - 1 : 0]        src_data,           // input [DATA_W - 1 : 0]
    input   wire                            src_vld,            // input [0 : 0] load request
    output  wire                            src_rdy,            // output [0 : 0] grant back
    input   wire                            clk_dst,            // 50MHz destination clock
    input   wire                            rst_dst_n,          // async reset, active low
    output  wire    [DATA_W - 1 : 0]        dst_data,           // output [DATA_W - 1 : 0]
    output  wire                            dst_vld             // output [0 : 0] one cycle
);

// ========== INSTANCE EXAMPLE ==========
    /*
    bus_handshake
    #(
        .DATA_W                             (),
        .SYNC_STAGE                         ()
    )
    bus_handshake_inst
    (
        .clk_src                            (), // 100MHz
        .rst_src_n                          (),
        .src_data                           (), // input [DATA_W - 1 : 0]
        .src_vld                            (), // input [0 : 0]
        .src_rdy                            (), // output [0 : 0]

        .clk_dst                            (), // 50MHz
        .rst_dst_n                          (),
        .dst_data                           (), // output [DATA_W - 1 : 0]
        .dst_vld                            ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    // clamp to 2 so that the shift chain is never empty
    localparam      SYNC_N                  = (SYNC_STAGE < 2) ? 2 : SYNC_STAGE;

// ========== DEFINE SIGNALS ==========
    reg     [DATA_W - 1 : 0]                data_hold;          // payload held until ack
    reg                                     req;                // request level, toggles per word
    reg                                     busy;               // source side busy flag
    reg     [SYNC_N - 1 : 0]                ack_chain;          // ack in src domain
    reg     [SYNC_N - 1 : 0]                req_chain;          // req in dst domain
    reg                                     ack;                // ack level, mirrors synced req
    reg                                     dst_vld_r;          // capture pulse
    reg     [DATA_W - 1 : 0]                dst_data_r;         // captured payload
    wire                                    req_new;            // toggle detected in dst domain

// ========== MAIN CODE ==========
    /*  Multi bit buses cannot use a plain two stage synchronizer: each
        bit may settle one destination cycle earlier or later, so the
        captured word can mix old and new bytes. The handshake keeps the
        payload frozen on the source side and only tells the destination
        when the whole word is safe to capture.
        Throughput is one word per round trip; use fifo_async when the
        stream is continuous or bursty.
    */
    assign src_rdy = ~busy;
    assign dst_data = dst_data_r;
    assign dst_vld = dst_vld_r;

    /*  Source side: latch the payload, flip req, and release the source
        only after the ack level has travelled back.
    */
    always @(posedge clk_src or negedge rst_src_n)
    begin
        if (rst_src_n == 1'b0)
        begin
            data_hold <= {DATA_W{1'b0}};
            req <= 1'b0;
            busy <= 1'b0;
        end
        else if (busy == 1'b0)
        begin
            if (src_vld == 1'b1)
            begin
                data_hold <= src_data;
                req <= ~req;
                busy <= 1'b1;
            end
        end
        else if (ack_chain[SYNC_N - 1] == req)
        begin
            data_hold <= data_hold;
            req <= req;
            busy <= 1'b0;
        end
    end

    /*  Destination side: req is synchronized, its toggle marks a new word.
        ack mirrors the synchronized req so the source sees completion.
    */
    always @(posedge clk_dst or negedge rst_dst_n)
    begin
        if (rst_dst_n == 1'b0)
            req_chain <= {SYNC_N{1'b0}};
        else
            req_chain <= {req_chain[SYNC_N - 2 : 0], req};
    end

    assign req_new = req_chain[SYNC_N - 1] ^ ack;

    always @(posedge clk_dst or negedge rst_dst_n)
    begin
        if (rst_dst_n == 1'b0)
        begin
            ack <= 1'b0;
            dst_vld_r <= 1'b0;
            dst_data_r <= {DATA_W{1'b0}};
        end
        else
        begin
            ack <= req_chain[SYNC_N - 1];
            dst_vld_r <= req_new;
            if (req_new == 1'b1)
                dst_data_r <= data_hold;
        end
    end

    /*  The ack must cross back through the same number of stages so that
        both sides agree on the transfer boundary.
    */
    always @(posedge clk_src or negedge rst_src_n)
    begin
        if (rst_src_n == 1'b0)
            ack_chain <= {SYNC_N{1'b0}};
        else
            ack_chain <= {ack_chain[SYNC_N - 2 : 0], ack};
    end

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
