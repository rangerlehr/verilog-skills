// ************************************************************
// Module name      : fifo_async
// Version          : 1.0
// Abstract         : Asynchronous FIFO, gray code pointers
// Clock            : wr_clk and rd_clk, asynchronous
// Reset            : wr_rst_n and rd_rst_n, async assert
// Latency          : registered read, 1 cycle
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module fifo_async
#(
    parameter       DATA_W                  = 8,                // word width
    parameter       DEPTH_LOG2              = 4,                // depth = 1 << DEPTH_LOG2, >= 2
    parameter       SYNC_STAGE              = 2                 // pointer sync stages
)
(
    input   wire                            wr_clk,             // 100MHz write clock
    input   wire                            wr_rst_n,           // async reset, active low
    input   wire                            wr_en,              // input [0 : 0] write enable
    input   wire    [DATA_W - 1 : 0]        wr_data,            // input [DATA_W - 1 : 0]
    output  reg                             wr_full,            // output [0 : 0] no room
    input   wire                            rd_clk,             // 50MHz read clock
    input   wire                            rd_rst_n,           // async reset, active low
    input   wire                            rd_en,              // input [0 : 0] read enable
    output  reg     [DATA_W - 1 : 0]        rd_data,            // output [DATA_W - 1 : 0]
    output  reg                             rd_vld,             // output [0 : 0] data valid
    output  reg                             rd_empty            // output [0 : 0] no data
);

// ========== INSTANCE EXAMPLE ==========
    /*
    fifo_async
    #(
        .DATA_W                             (),
        .DEPTH_LOG2                         (),
        .SYNC_STAGE                         ()
    )
    fifo_async_inst
    (
        .wr_clk                             (), // 100MHz
        .wr_rst_n                           (),
        .wr_en                              (), // input [0 : 0]
        .wr_data                            (), // input [DATA_W - 1 : 0]
        .wr_full                            (), // output [0 : 0]

        .rd_clk                             (), // 50MHz
        .rd_rst_n                           (),
        .rd_en                              (), // input [0 : 0]
        .rd_data                            (), // output [DATA_W - 1 : 0]
        .rd_vld                             (), // output [0 : 0]
        .rd_empty                           ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      PTR_W                   = DEPTH_LOG2 + 1;   // pointer width, one wrap bit
    localparam      DEPTH                   = 1 << DEPTH_LOG2;  // number of words
    // clamp to 2 so that the pointer chain is never empty
    localparam      SYNC_N                  = (SYNC_STAGE < 2) ? 2 : SYNC_STAGE;

// ========== DEFINE SIGNALS ==========
    reg     [DATA_W - 1 : 0]                mem [0 : DEPTH - 1];
    reg     [PTR_W - 1 : 0]                 wr_bin;             // write pointer, binary
    reg     [PTR_W - 1 : 0]                 wr_gray;            // write pointer, gray
    reg     [PTR_W - 1 : 0]                 rd_bin;             // read pointer, binary
    reg     [PTR_W - 1 : 0]                 rd_gray;            // read pointer, gray
    reg     [SYNC_N*PTR_W - 1 : 0]          rd_gray_chain;      // read gray in wr domain
    reg     [SYNC_N*PTR_W - 1 : 0]          wr_gray_chain;      // write gray in rd domain
    wire    [PTR_W - 1 : 0]                 rd_gray_sync;       // settled read gray
    wire    [PTR_W - 1 : 0]                 wr_gray_sync;       // settled write gray
    wire    [PTR_W - 1 : 0]                 full_cmp;           // gray value one word ahead
    wire    [PTR_W - 1 : 0]                 wr_bin_nxt;         // next write pointer
    wire    [PTR_W - 1 : 0]                 wr_gray_nxt;        // next write gray
    wire    [PTR_W - 1 : 0]                 rd_bin_nxt;         // next read pointer
    wire    [PTR_W - 1 : 0]                 rd_gray_nxt;        // next read gray
    wire                                    wr_ok;              // write accepted
    wire                                    rd_ok;              // read accepted
    wire                                    wr_full_nxt;        // next full flag
    wire                                    rd_empty_nxt;       // next empty flag

// ========== MAIN CODE ==========
    /*  Both sides run on unrelated clocks, so the pointer of one side is
        sampled by the other. Binary counters can change several bits at
        the same time and such a sample is meaningless, while a gray code
        changes only one bit per step, so the sampled value is always
        either the old or the new pointer.
        DEPTH_LOG2 must be >= 2: the full compare needs the two extra
        bits produced by the wrap bit.
    */
    assign wr_ok = wr_en & ~wr_full;
    assign rd_ok = rd_en & ~rd_empty;

    assign wr_bin_nxt = wr_bin + {{(PTR_W - 1){1'b0}}, wr_ok};
    assign wr_gray_nxt = wr_bin_nxt ^ (wr_bin_nxt >> 1);
    assign rd_bin_nxt = rd_bin + {{(PTR_W - 1){1'b0}}, rd_ok};
    assign rd_gray_nxt = rd_bin_nxt ^ (rd_bin_nxt >> 1);

    assign rd_gray_sync = rd_gray_chain[SYNC_N*PTR_W - 1 -: PTR_W];
    assign wr_gray_sync = wr_gray_chain[SYNC_N*PTR_W - 1 -: PTR_W];

    /*  Full is one word away from the sampled read pointer: same gray code
        with the two top bits inverted. Comparing gray keeps the flag free
        of the intermediate values a binary compare would hit.
    */
    assign full_cmp = {~rd_gray_sync[PTR_W - 1], ~rd_gray_sync[PTR_W - 2],
                       rd_gray_sync[PTR_W - 3 : 0]};

    assign wr_full_nxt = (wr_gray_nxt == full_cmp);
    assign rd_empty_nxt = (rd_gray_nxt == wr_gray_sync);

    /*  Write side: pointer, gray code and full flag advance together, and
        the read pointer is sampled into the write domain.
    */
    always @(posedge wr_clk or negedge wr_rst_n)
    begin
        if (wr_rst_n == 1'b0)
        begin
            wr_bin <= {PTR_W{1'b0}};
            wr_gray <= {PTR_W{1'b0}};
            wr_full <= 1'b0;
            rd_gray_chain <= {(SYNC_N*PTR_W){1'b0}};
        end
        else
        begin
            wr_bin <= wr_bin_nxt;
            wr_gray <= wr_gray_nxt;
            wr_full <= wr_full_nxt;
            rd_gray_chain <= {rd_gray_chain[SYNC_N*PTR_W - PTR_W - 1 : 0], rd_gray};
        end
    end

    /*  The array itself is not reset: resetting a RAM adds a mux on every
        bit and blocks block RAM inference. Read data is only meaningful
        after a write, which the empty flag already guarantees.
    */
    always @(posedge wr_clk)
    begin
        if (wr_ok == 1'b1)
            mem[wr_bin[PTR_W - 2 : 0]] <= wr_data;
    end

    /*  Read side: same structure, write pointer sampled into read domain.
        Data appears one cycle after the accepted read, so rd_vld is
        registered together with rd_data.
    */
    always @(posedge rd_clk or negedge rd_rst_n)
    begin
        if (rd_rst_n == 1'b0)
        begin
            rd_bin <= {PTR_W{1'b0}};
            rd_gray <= {PTR_W{1'b0}};
            rd_empty <= 1'b1;
            rd_data <= {DATA_W{1'b0}};
            rd_vld <= 1'b0;
            wr_gray_chain <= {(SYNC_N*PTR_W){1'b0}};
        end
        else
        begin
            rd_bin <= rd_bin_nxt;
            rd_gray <= rd_gray_nxt;
            rd_empty <= rd_empty_nxt;
            rd_vld <= rd_ok;
            wr_gray_chain <= {wr_gray_chain[SYNC_N*PTR_W - PTR_W - 1 : 0], wr_gray};
            if (rd_ok == 1'b1)
                rd_data <= mem[rd_bin[PTR_W - 2 : 0]];
        end
    end

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
