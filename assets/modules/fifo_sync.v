// ************************************************************
// Module name      : fifo_sync
// Version          : 1.0
// Abstract         : Synchronous FIFO with occupancy output
// Clock            : clk_sys, free running
// Reset            : rst_sys_n, async assert, sync release
// Latency          : registered read, 1 cycle
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module fifo_sync
#(
    parameter       DATA_W                  = 8,                // word width
    parameter       DEPTH_LOG2              = 4                 // depth = 1 << DEPTH_LOG2, >= 2
)
(
    input   wire                            clk_sys,            // 100MHz system clock
    input   wire                            rst_sys_n,          // async reset, active low
    input   wire                            wr_en,              // input [0 : 0] write enable
    input   wire    [DATA_W - 1 : 0]        wr_data,            // input [DATA_W - 1 : 0]
    output  wire                            wr_full,            // output [0 : 0] no room
    input   wire                            rd_en,              // input [0 : 0] read enable
    output  reg     [DATA_W - 1 : 0]        rd_data,            // output [DATA_W - 1 : 0]
    output  reg                             rd_vld,             // output [0 : 0] data valid
    output  wire                            rd_empty,           // output [0 : 0] no data
    output  wire    [DEPTH_LOG2 : 0]        level_o             // output [DEPTH_LOG2 : 0]
);

// ========== INSTANCE EXAMPLE ==========
    /*
    fifo_sync
    #(
        .DATA_W                             (),
        .DEPTH_LOG2                         ()
    )
    fifo_sync_inst
    (
        .clk_sys                            (), // 100MHz
        .rst_sys_n                          (),
        .wr_en                              (), // input [0 : 0]
        .wr_data                            (), // input [DATA_W - 1 : 0]
        .wr_full                            (), // output [0 : 0]

        .rd_en                              (), // input [0 : 0]
        .rd_data                            (), // output [DATA_W - 1 : 0]
        .rd_vld                             (), // output [0 : 0]
        .rd_empty                           (), // output [0 : 0]
        .level_o                            ()  // output [DEPTH_LOG2 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      PTR_W                   = DEPTH_LOG2;       // pointer width
    localparam      LEVEL_W                 = DEPTH_LOG2 + 1;   // occupancy width
    localparam      DEPTH                   = 1 << DEPTH_LOG2;  // number of words

// ========== DEFINE SIGNALS ==========
    reg     [DATA_W - 1 : 0]                mem [0 : DEPTH - 1];
    reg     [PTR_W - 1 : 0]                 wr_ptr;             // write address
    reg     [PTR_W - 1 : 0]                 rd_ptr;             // read address
    reg     [LEVEL_W - 1 : 0]               level;              // occupancy
    wire                                    wr_ok;              // write accepted
    wire                                    rd_ok;              // read accepted
    wire    [LEVEL_W - 1 : 0]               level_nxt;          // next occupancy

// ========== MAIN CODE ==========
    /*  One clock, so a plain counter is enough: full and empty are just
        the two ends of the occupancy range and no pointer comparison is
        needed. level_o is exported because it is the cheapest way to see
        how deep the queue runs in a captured waveform.
    */
    assign wr_ok = wr_en & ~wr_full;
    assign rd_ok = rd_en & ~rd_empty;

    assign wr_full = (level == DEPTH);
    assign rd_empty = (level == {LEVEL_W{1'b0}});
    assign level_o = level;

    assign level_nxt = level + {{(LEVEL_W - 1){1'b0}}, wr_ok}
                             - {{(LEVEL_W - 1){1'b0}}, rd_ok};

    /*  Pointers, occupancy and flags move on the same clock edge and share
        the same reset, so they are kept in one block on purpose. The read
        data register is written here as well: both the address and the
        data capture are one and the same event.
    */
    always @(posedge clk_sys or negedge rst_sys_n)
    begin
        if (rst_sys_n == 1'b0)
        begin
            wr_ptr <= {PTR_W{1'b0}};
            rd_ptr <= {PTR_W{1'b0}};
            level <= {LEVEL_W{1'b0}};
            rd_data <= {DATA_W{1'b0}};
            rd_vld <= 1'b0;
        end
        else
        begin
            level <= level_nxt;
            rd_vld <= rd_ok;
            if (wr_ok == 1'b1)
                wr_ptr <= wr_ptr + {{(PTR_W - 1){1'b0}}, 1'b1};
            if (rd_ok == 1'b1)
            begin
                rd_ptr <= rd_ptr + {{(PTR_W - 1){1'b0}}, 1'b1};
                rd_data <= mem[rd_ptr];
            end
        end
    end

    /*  Write port of the memory, no reset for the same reason as fifo_async. */
    always @(posedge clk_sys)
    begin
        if (wr_ok == 1'b1)
            mem[wr_ptr] <= wr_data;
    end

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
