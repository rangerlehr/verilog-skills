// ************************************************************
// Module name      : crc_gen
// Version          : 1.0
// Abstract         : Parameterized CRC, DATA_W bits per cycle
// Clock            : clk_sys, free running
// Reset            : rst_sys_n, async assert, sync release
// Latency          : 1 cycle per word
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
`timescale 1ns / 1ps
`default_nettype none

module crc_gen
#(
    parameter       CRC_W                   = 16,               // CRC width in bits
    parameter       DATA_W                  = 8,                // bits per cycle, 1 to 32
    parameter       POLY                    = 16'h1021,         // generator polynomial, MSB first
    parameter       INIT                    = {CRC_W{1'b1}}     // start value
)
(
    input   wire                            clk_sys,            // 100MHz system clock
    input   wire                            rst_sys_n,          // async reset, active low
    input   wire                            crc_clr,            // input [0 : 0] reload INIT
    input   wire    [DATA_W - 1 : 0]        din,                // input [DATA_W - 1 : 0]
    input   wire                            din_vld,            // input [0 : 0] word valid
    output  wire    [CRC_W - 1 : 0]         crc_o,              // output [CRC_W - 1 : 0]
    output  wire                            crc_vld             // output [0 : 0] one cycle
);

// ========== INSTANCE EXAMPLE ==========
    /*
    crc_gen
    #(
        .CRC_W                              (),
        .DATA_W                             (),
        .POLY                               (),
        .INIT                               ()
    )
    crc_gen_inst
    (
        .clk_sys                            (), // 100MHz
        .rst_sys_n                          (),
        .crc_clr                            (), // input [0 : 0]
        .din                                (), // input [DATA_W - 1 : 0]
        .din_vld                            (), // input [0 : 0]
        .crc_o                              (), // output [CRC_W - 1 : 0]
        .crc_vld                            ()  // output [0 : 0]
    );
    */

// ========== DEFINE PARAMETERS ==========
    localparam      SER_W                   = CRC_W - 1;        // index of the top bit

// ========== DEFINE SIGNALS ==========
    reg     [CRC_W - 1 : 0]                 crc_reg;            // running remainder
    reg                                     crc_vld_r;          // output pulse

// ========== MAIN CODE ==========
    /*  CRC is a polynomial division in GF(2): every clock the top bit of
        the remainder is xored with the incoming bit and, when the result
        is 1, the generator polynomial is subtracted, which in GF(2) is
        another xor. Shifting left by one implements the multiply by x.
        The word function applies the bit step DATA_W times, so the same
        code covers 1, 8, 16 or 32 bits per cycle.
        Bit order is fixed to MSB first and no input/output reflection is
        performed: for reflected standards such as CRC-32 reverse the
        bits outside this module, or pick a non reflected variant.
    */
    function [CRC_W - 1 : 0] CRC_BIT;
        input   [CRC_W - 1 : 0]         crc_i;
        input                           bit_i;
        reg                             fb;
        begin
            fb = bit_i ^ crc_i[SER_W];
            CRC_BIT = {crc_i[SER_W - 1 : 0], 1'b0} ^ ({CRC_W{fb}} & POLY);
        end
    endfunction

    function [CRC_W - 1 : 0] CRC_WORD;
        input   [CRC_W - 1 : 0]         crc_i;
        input   [DATA_W - 1 : 0]        data_i;
        integer                         k;
        reg     [CRC_W - 1 : 0]         c;
        begin
            c = crc_i;
            for (k = DATA_W - 1; k >= 0; k = k - 1)
                c = CRC_BIT(c, data_i[k]);
            CRC_WORD = c;
        end
    endfunction

    /*  The register, the pulse and the reload share one clock and one reset,
        so they are described in one block.
    */
    always @(posedge clk_sys or negedge rst_sys_n)
    begin
        if (rst_sys_n == 1'b0)
        begin
            crc_reg <= INIT;
            crc_vld_r <= 1'b0;
        end
        else if (crc_clr == 1'b1)
        begin
            crc_reg <= INIT;
            crc_vld_r <= 1'b0;
        end
        else
        begin
            crc_vld_r <= din_vld;
            if (din_vld == 1'b1)
                crc_reg <= CRC_WORD(crc_reg, din);
        end
    end

    assign crc_o = crc_reg;
    assign crc_vld = crc_vld_r;

// ========== SUB-MODULE & IP ==========

// ========== DEBUG ==========

endmodule

`default_nettype wire
