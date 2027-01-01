// ************************************************************
// Module name      : tb_fifo_async
// Version          : 1.0
// Abstract         : Self checking tb for fifo_async, two clocks
// Clock            : clk_a 100MHz, clk_b about 36MHz
// Reset            : one source, released on the same edge for both
// Run              : iverilog -g2005 -o simv tb_fifo_async.v fifo_async.v
//                    ./simv +vcd=wave.vcd
// Revision history :
// ------------------------------------------------------------
// 1.0              : initial release
//
// NOTE: initial / task / forever are allowed in tb, forbidden in rtl.
// ************************************************************
`timescale 1ns / 1ps

module tb_fifo_async();

// ========== DEFINE PARAMETERS ==========
    parameter       DATA_W                  = 8;
    parameter       DEPTH_LOG2              = 4;                // depth = 16
    parameter       CLK_A_PERIOD            = 10;               // ns, 100MHz
    parameter       CLK_B_PERIOD            = 27.5;             // ns, 36.4MHz
    parameter       RST_CYCLES              = 8;
    parameter       FILL_NUM                = 16;               // one full fifo
    parameter       LOOP_NUM                = 24;               // interleaved loop
    parameter       TIMEOUT_NS              = 200000;

// ========== DEFINE SIGNALS ==========
    reg                                     clk_a;              // 100MHz write clock
    reg                                     clk_b;              // 36.4MHz read clock
    reg                                     rst_a_n;            // write side reset
    reg                                     rst_b_n;            // read side reset

    reg                                     wr_en;              // write enable
    reg     [DATA_W - 1 : 0]                wr_data;            // write data
    wire                                    wr_full;            // fifo full flag

    reg                                     rd_en;              // read enable
    wire    [DATA_W - 1 : 0]                rd_data;            // read data
    wire                                    rd_vld;             // read data valid
    wire                                    rd_empty;           // fifo empty flag

    reg     [DATA_W - 1 : 0]                model [0 : 1023];   // expected fifo content
    reg     [DATA_W - 1 : 0]                payload;            // next data to write
    integer                                 wr_tail;            // model write index
    integer                                 rd_head;            // model read index
    integer                                 chk_cnt;            // checked words
    integer                                 err_cnt;            // mismatches
    reg     [1023 : 0]                      vcd_file;           // wave file name

// ========== MAIN CODE ==========
    /*  clock a: 100MHz. */
    initial
    begin
        clk_a = 1'b0;
        forever #(CLK_A_PERIOD / 2) clk_a = ~clk_a;
    end

    /*  clock b: odd period with an offset so that its edges never land on
        a rising edge of clock a. Two independent clocks are the point of
        this testbench, a common edge would hide a real race.
    */
    initial
    begin
        clk_b = 1'b0;
        #(CLK_B_PERIOD / 3);
        forever #(CLK_B_PERIOD / 2) clk_b = ~clk_b;
    end

    /*  One reset source for both domains, released on the same edge, which
        is what the fifo requires (see 03-cdc.md CDC-09).
    */
    initial
    begin
        rst_a_n = 1'b0;
        rst_b_n = 1'b0;
        repeat (RST_CYCLES) @(posedge clk_a);
        rst_a_n = 1'b1;
        rst_b_n = 1'b1;
    end

    /*  Stimulus: fill, drain, then interleave one write with one read.
        The controller is a single process, so the model queue is never
        touched by two processes at the same time.
    */
    initial
    begin
        wr_en   = 1'b0;
        wr_data = {DATA_W{1'b0}};
        rd_en   = 1'b0;
        wr_tail = 0;
        rd_head = 0;
        chk_cnt = 0;
        err_cnt = 0;
        payload = {DATA_W{1'b0}};

        wait (rst_a_n == 1'b1);
        repeat (4) @(posedge clk_a);

        // phase 1: fill the fifo completely
        repeat (FILL_NUM) begin
            WRITE_ONE(payload);
            payload = payload + {{(DATA_W - 1){1'b0}}, 1'b1};
        end

        repeat (4) @(posedge clk_a);
        if (wr_full !== 1'b1) begin
            $display("[TB][ERROR] %0t : full not asserted after %0d writes", $time, FILL_NUM);
            err_cnt = err_cnt + 1;
        end

        // phase 2: drain everything, order and content are checked
        repeat (FILL_NUM) READ_ONE;

        repeat (6) @(posedge clk_b);
        if (rd_empty !== 1'b1) begin
            $display("[TB][ERROR] %0t : empty not asserted after draining", $time);
            err_cnt = err_cnt + 1;
        end

        // phase 3: write and read alternately, the fifo never overflows
        repeat (LOOP_NUM) begin
            WRITE_ONE(payload);
            payload = payload + {{(DATA_W - 1){1'b0}}, 1'b1};
            READ_ONE;
        end

        repeat (20) @(posedge clk_b);

        if ((err_cnt == 0) && (chk_cnt == (FILL_NUM + LOOP_NUM))) begin
            $display("[TB] TEST PASSED (checks=%0d)", chk_cnt);
            $finish(0);
        end else begin
            $display("[TB] TEST FAILED (errors=%0d / checks=%0d)", err_cnt, chk_cnt);
            $finish(1);
        end
    end

    // write one word, wait until the fifo has room
    task WRITE_ONE;
        input [DATA_W - 1 : 0] d;
        begin
            @(negedge clk_a);
            while (wr_full === 1'b1) @(negedge clk_a);
            wr_en      = 1'b1;
            wr_data    = d;
            model[wr_tail] = d;
            wr_tail    = wr_tail + 1;
            @(negedge clk_a);
            wr_en      = 1'b0;
        end
    endtask

    // read one word, wait until the fifo has data
    task READ_ONE;
        begin
            @(negedge clk_b);
            while (rd_empty === 1'b1) @(negedge clk_b);
            rd_en = 1'b1;
            @(negedge clk_b);
            rd_en = 1'b0;
        end
    endtask

    /*  Checker: rd_vld and rd_data are registered together, so the word
        that appears now is the one requested in the previous cycle and
        must equal the head of the model queue.
    */
    always @(posedge clk_b)
    begin
        if (rst_b_n == 1'b1) begin
            if (rd_vld === 1'b1) begin
                chk_cnt = chk_cnt + 1;
                if (rd_data !== model[rd_head]) begin
                    $display("[TB][ERROR] %0t : rd_data=%0h expect=%0h",
                             $time, rd_data, model[rd_head]);
                    err_cnt = err_cnt + 1;
                end
                rd_head = rd_head + 1;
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
            vcd_file = "tb_fifo_async.vcd";
        $dumpfile(vcd_file);
        $dumpvars(0, tb_fifo_async);
    end

    // transaction log
    always @(posedge clk_a)
    begin
        if ((rst_a_n == 1'b1) && (wr_en === 1'b1) && (wr_full === 1'b0))
            $display("[TB] %0t  WR 0x%02h", $time, wr_data);
    end

    always @(posedge clk_b)
    begin
        if ((rst_b_n == 1'b1) && (rd_vld === 1'b1))
            $display("[TB] %0t  RD 0x%02h", $time, rd_data);
    end

// ========== TEST MODULE ==========
    fifo_async
    #(
        .DATA_W                             (DATA_W             ),
        .DEPTH_LOG2                         (DEPTH_LOG2         ),
        .SYNC_STAGE                         (2                  )
    )
    fifo_async_inst
    (
        .wr_clk                             (clk_a              ), // 100MHz
        .wr_rst_n                           (rst_a_n            ),
        .wr_en                              (wr_en              ), // input [0 : 0]
        .wr_data                            (wr_data            ), // input [DATA_W - 1 : 0]
        .wr_full                            (wr_full            ), // output [0 : 0]
        .rd_clk                             (clk_b              ), // 36.4MHz
        .rd_rst_n                           (rst_b_n            ),
        .rd_en                              (rd_en              ), // input [0 : 0]
        .rd_data                            (rd_data            ), // output [DATA_W - 1 : 0]
        .rd_vld                             (rd_vld             ), // output [0 : 0]
        .rd_empty                           (rd_empty           )  // output [0 : 0]
    );

endmodule
