`timescale 1ns / 1ps

module tb_cla_4bit_sync;

    reg        clk;
    reg        rst;
    reg  [3:0] a;
    reg  [3:0] b;
    reg        cin;
    wire [3:0] sum;
    wire       cout;

    cla_4bit uut (
        .clk(clk),
        .rst(rst),
        .a(a),
        .b(b),
        .cin(cin),
        .sum(sum),
        .cout(cout)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("cla_4bit.vcd");
        $dumpvars(0, tb_cla_4bit_sync);

        rst = 1; a = 0; b = 0; cin = 0;
        #1 rst = 0;
        #6 rst = 1;

        // Pre-load Test 1 (3 + 4 + 0 = 7) before 15ns edge
        a = 4'd3; b = 4'd4; cin = 1'b0;

        $display("------------------------------------------------------------------------------------------");
        $display("Edge Time | Test Case           | cout | sum (dec/hex) | Combined {cout,sum}");
        $display("------------------------------------------------------------------------------------------");

        @(posedge clk); // 15ns: Latches Test 1 | Pre-load Test 2 (15 + 0 + 1 = 16)
        a <= 4'd15; b <= 4'd0; cin <= 1'b1;

        @(posedge clk); // 25ns: Test 1 Output Ready | Latches Test 2 | Pre-load Test 3 (7 + 8 + 0 = 15)
        a <= 4'd7;  b <= 4'd8; cin <= 1'b0;
        #1 $display("  %3t ns  | Test 1 ( 3 +  4 + 0) |  %b   |  %2d (0x%h)     | %2d [Expected:  7]", $time-1, cout, sum, sum, {cout, sum});

        @(posedge clk); // 35ns: Test 2 Output Ready | Latches Test 3 | Pre-load Test 4 (9 + 9 + 0 = 18)
        a <= 4'd9;  b <= 4'd9; cin <= 1'b0;
        #1 $display("  %3t ns  | Test 2 (15 +  0 + 1) |  %b   |  %2d (0x%h)     | %2d [Expected: 16]", $time-1, cout, sum, sum, {cout, sum});

        @(posedge clk); // 45ns: Test 3 Output Ready | Latches Test 4 | Pre-load Test 5 (15 + 15 + 1 = 31)
        a <= 4'd15; b <= 4'd15; cin <= 1'b1;
        #1 $display("  %3t ns  | Test 3 ( 7 +  8 + 0) |  %b   |  %2d (0x%h)     | %2d [Expected: 15]", $time-1, cout, sum, sum, {cout, sum});

        @(posedge clk); // 55ns: Test 4 Output Ready | Latches Test 5 | Pre-load Test 6 (0 + 0 + 0 = 0)
        a <= 4'd0;  b <= 4'd0; cin <= 1'b0;
        #1 $display("  %3t ns  | Test 4 ( 9 +  9 + 0) |  %b   |  %2d (0x%h)     | %2d [Expected: 18]", $time-1, cout, sum, sum, {cout, sum});

        @(posedge clk); // 65ns: Test 5 Output Ready | Latches Test 6
        #1 $display("  %3t ns  | Test 5 (15 + 15 + 1) |  %b   |  %2d (0x%h)     | %2d [Expected: 31]", $time-1, cout, sum, sum, {cout, sum});

        @(posedge clk); // 75ns: Test 6 Output Ready
        #1 $display("  %3t ns  | Test 6 ( 0 +  0 + 0) |  %b   |  %2d (0x%h)     | %2d [Expected:  0]", $time-1, cout, sum, sum, {cout, sum});

        $display("------------------------------------------------------------------------------------------");
        #10 $finish;
    end

endmodule