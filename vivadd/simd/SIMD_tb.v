`timescale 1ns / 1ps

module tb_simd_cla_8bit;

    reg        clk;
    reg        rst;
    reg  [7:0] a;
    reg  [7:0] b;
    reg        cin;
    reg        simd_mode;
    wire [7:0] sum;
    wire       cout_low;
    wire       cout;

    // Instantiate the 8-bit SIMD-Reconfigurable CLA
    simd_cla_8bit uut (
        .clk(clk),
        .rst(rst),
        .a(a),
        .b(b),
        .cin(cin),
        .simd_mode(simd_mode),
        .sum(sum),
        .cout_low(cout_low),
        .cout(cout)
    );

    // 10ns Clock Period (Rising edges at 5ns, 15ns, 25ns, 35ns, 45ns, 55ns, 65ns, 75ns...)
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("simd_cla_8bit.vcd");
        $dumpvars(0, tb_simd_cla_8bit);

        // 1. Clean active-low reset pulse
        rst       = 1;
        a         = 8'h00;
        b         = 8'h00;
        cin       = 1'b0;
        simd_mode = 1'b0;

        #1 rst = 0; // Asynchronous reset clears all D-FFs at 1ns
        #6 rst = 1; // Release reset at 7ns

        // Pre-load Test 1 (8-bit Mode, Worst-Case Carry: A=0xFF, B=0x00, Cin=1 -> Sum=0x00, Cout=1)
        a = 8'hFF;
        b = 8'h00;

        $display("-------------------------------------------------------------------------------------------------------------------");
        $display("Edge Time | Mode           | Test Description              | 8-bit Output (cout, sum) | Dual 4-bit View (High | Low)");
        $display("-------------------------------------------------------------------------------------------------------------------");

        // --- EDGE 1 (15 ns): Latches Test 1 (0xFF + 0x00 + 1, Mode=0) | Pre-loads Test 2 (0xFF + 0x00 + 1, Mode=1) ---
        @(posedge clk);
        simd_mode <= 1'b0;
        cin       <= 1'b1;
        a         <= 8'hFF;
        b         <= 8'h00;

        // --- EDGE 2 (25 ns): Test 1 Output Ready | Latches Test 2 (0xFF + 0x00 + 1, Mode=1) | Pre-loads Test 3 ---
        @(posedge clk);
        simd_mode <= 1'b1; // Dual 4-bit mode: Carry from CLA0 (15+0+1=16) is blocked! CLA1 computes 15+0+0=15 (0xF)
        cin       <= 1'b1;
        a         <= 8'h2F; // High: 2, Low: 15
        b         <= 8'h31; // High: 3, Low: 1
        #1 $display("  %3t ns  | 8-Bit (Mode=0) | A=0xFF, B=0x00, Cin=1 (WC)    | cout=%b, sum=0x%2h (%3d)   | N/A [Expected: cout=1, sum=0x00]", 
                    $time-1, cout, sum, sum);

        // --- EDGE 3 (35 ns): Test 2 Output Ready | Latches Test 3 (0x2F + 0x31 + 0, Mode=0) | Pre-loads Test 4 ---
        @(posedge clk);
        simd_mode <= 1'b0; // 8-bit mode: 0x2F (47) + 0x31 (49) = 0x60 (96) (Low carry propagates into High!)
        cin       <= 1'b0;
        a         <= 8'h2F; // Same inputs for Test 4, but we will switch to SIMD_MODE=1
        b         <= 8'h31;
        #1 $display("  %3t ns  | SIMD  (Mode=1) | A=0xFF, B=0x00, Cin=1         | cout=%b, sum=0x%2h         | High:%2d (c=%b) | Low:%2d (c=%b) [Exp: 15 | 0,c=1]", 
                    $time-1, cout, sum, sum[7:4], cout, sum[3:0], cout_low);

        // --- EDGE 4 (45 ns): Test 3 Output Ready | Latches Test 4 (0x2F + 0x31 + 0, Mode=1) | Pre-loads Test 5 ---
        @(posedge clk);
        simd_mode <= 1'b1; // Dual 4-bit mode: High=(2+3=5), Low=(15+1=0, c_low=1). Sum should be 0x50 instead of 0x60!
        cin       <= 1'b0;
        a         <= 8'h99; // High: 9, Low: 9
        b         <= 8'h99; // High: 9, Low: 9
        #1 $display("  %3t ns  | 8-Bit (Mode=0) | A=0x2F, B=0x31, Cin=0         | cout=%b, sum=0x%2h (%3d)   | N/A [Expected: cout=0, sum=0x60 (96)]", 
                    $time-1, cout, sum, sum);

        // --- EDGE 5 (55 ns): Test 4 Output Ready | Latches Test 5 (0x99 + 0x99 + 0, Mode=1) | Pre-loads Test 6 ---
        @(posedge clk);
        simd_mode <= 1'b1; // Dual 4-bit: High=(9+9=18 -> sum=2, c=1), Low=(9+9=18 -> sum=2, c_low=1) -> Sum=0x22
        cin       <= 1'b0;
        a         <= 8'h99;
        b         <= 8'h99;
        #1 $display("  %3t ns  | SIMD  (Mode=1) | A=0x2F, B=0x31, Cin=0         | cout=%b, sum=0x%2h         | High:%2d (c=%b) | Low:%2d (c=%b) [Exp:  5 | 0,c=1]", 
                    $time-1, cout, sum, sum[7:4], cout, sum[3:0], cout_low);

        // --- EDGE 6 (65 ns): Test 5 Output Ready | Latches Test 6 (0x99 + 0x99 + 0, Mode=0) ---
        @(posedge clk);
        simd_mode <= 1'b0; // 8-bit mode: 0x99 (153) + 0x99 (153) = 306 -> cout=1, sum=0x32 (50)
        cin       <= 1'b0;
        #1 $display("  %3t ns  | SIMD  (Mode=1) | A=0x99, B=0x99, Cin=0         | cout=%b, sum=0x%2h         | High:%2d (c=%b) | Low:%2d (c=%b) [Exp:  2,c=1 | 2,c=1]", 
                    $time-1, cout, sum, sum[7:4], cout, sum[3:0], cout_low);

        // --- EDGE 7 (75 ns): Test 6 Output Ready ---
        @(posedge clk);
        #1 $display("  %3t ns  | 8-Bit (Mode=0) | A=0x99, B=0x99, Cin=0         | cout=%b, sum=0x%2h (%3d)   | N/A [Expected: cout=1, sum=0x32 (50)]", 
                    $time-1, cout, sum, sum);

        $display("-------------------------------------------------------------------------------------------------------------------");
        #10 $finish;
    end

endmodule