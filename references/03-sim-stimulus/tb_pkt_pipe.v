// ************************************************************
// Module name      : tb_pkt_pipe
// Version          : 1.0
// Abstract         : Self-checking testbench for pkt_pipe
// Clock            : clk_sys 100MHz, single domain
// Reset            : rst_sys_n, held for RST_CYCLES then released
// Run              : iverilog -g2005 -o simv tb_pkt_pipe.v ../rtl/pkt_pipe.v
//                    ./simv +seed=1 +vcd=wave.vcd
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// ************************************************************
// NOTE: initial / forever / task / system functions are allowed
//       here (tb/), and forbidden in rtl/ (see STM-10..STM-14).
// ************************************************************
`timescale 1ns / 1ps

module tb_pkt_pipe();

// ========== DEFINE PARAMETERS ==========
    parameter       CLK_PERIOD              = 10;               // ns, 100MHz
    parameter       DATA_W                  = 8;
    parameter       RST_CYCLES              = 8;
    parameter       TIMEOUT_NS              = 100000;

// ========== DEFINE SIGNALS ==========
    reg                                     clk_sys;
    reg                                     rst_sys_n;

    reg     [DATA_W - 1 : 0]                din;
    reg                                     din_vld;
    wire                                    din_rdy;

    wire    [DATA_W - 1 : 0]                dout;
    wire                                    dout_vld;
    reg                                     dout_rdy;

    integer                                 err_cnt;
    integer                                 chk_cnt;
    integer                                 seed;
    reg     [1023 : 0]                      vcd_file;

// ========== MAIN CODE ==========
    // clock
    initial
    begin
        clk_sys = 1'b0;
        forever #(CLK_PERIOD/2) clk_sys = ~clk_sys;
    end

    // reset
    initial
    begin
        rst_sys_n = 1'b0;
        repeat (RST_CYCLES) @(posedge clk_sys);
        rst_sys_n = 1'b1;
    end

    // stimulus
    initial
    begin
        if (!$value$plusargs("seed=%d", seed))
            seed = 1;
        $display("[TB] seed = %0d", seed);

        din      = {DATA_W{1'b0}};
        din_vld  = 1'b0;
        dout_rdy = 1'b0;
        err_cnt  = 0;
        chk_cnt  = 0;

        @(posedge rst_sys_n);
        repeat (2) @(posedge clk_sys);

        // case 1: single beat, downstream always ready
        SEND_WORD(8'hA5);

        // case 2: downstream back pressure for 3 cycles
        dout_rdy = 1'b0;
        SEND_WORD(8'h5A);
        repeat (3) @(posedge clk_sys);
        dout_rdy = 1'b1;

        repeat (10) @(posedge clk_sys);

        if (err_cnt == 0) begin
            $display("[TB] TEST PASSED (checks=%0d)", chk_cnt);
            $finish(0);
        end else begin
            $display("[TB] TEST FAILED (errors=%0d / checks=%0d)", err_cnt, chk_cnt);
            $finish(1);
        end
    end

    // send one word, wait until accepted
    task SEND_WORD;
        input [DATA_W - 1 : 0] w;
        begin
            @(negedge clk_sys);
            din     = w;
            din_vld = 1'b1;
            @(posedge clk_sys);
            while (!din_rdy) @(posedge clk_sys);
            @(negedge clk_sys);
            din_vld = 1'b0;
        end
    endtask

    // checker: no X on valid data
    always @(posedge clk_sys)
    begin
        if (rst_sys_n && dout_vld) begin
            chk_cnt = chk_cnt + 1;
            if (^dout === 1'bx) begin
                $display("[TB][ERROR] %0t: dout has X (dout=%b)", $time, dout);
                err_cnt = err_cnt + 1;
            end
        end
    end

    // timeout guard
    initial
    begin
        #(TIMEOUT_NS);
        $display("[TB][ERROR] timeout at %0t", $time);
        $finish(1);
    end

    // waveform
    initial
    begin
        if (!$value$plusargs("vcd=%s", vcd_file))
            vcd_file = "tb_pkt_pipe.vcd";
        $dumpfile(vcd_file);
        $dumpvars(0, tb_pkt_pipe);
    end

    // transaction log
    always @(posedge clk_sys)
    begin
        if (rst_sys_n && din_vld && din_rdy)
            $display("[TB] %0t  IN  0x%02h", $time, din);
        if (rst_sys_n && dout_vld && dout_rdy)
            $display("[TB] %0t  OUT 0x%02h", $time, dout);
    end

// ========== TEST MODULE ==========
    pkt_pipe
    #(
        .DATA_W                             (DATA_W             ),
        .DEPTH                              (16                 )
    )
    pkt_pipe_inst
    (
        .clk_sys                            (clk_sys            ),
        .rst_sys_n                          (rst_sys_n          ),
        .din                                (din                ),
        .din_vld                            (din_vld            ),
        .din_rdy                            (din_rdy            ),
        .dout                               (dout               ),
        .dout_vld                           (dout_vld           ),
        .dout_rdy                           (dout_rdy           )
    );

endmodule
