`timescale 1ns / 1ps
// Switch-driven scope demo for the 4-bit CLA on the Boolean board, PmodB outputs, no select switches.
//
// INPUTS:  SW[3:0] = a,  SW[7:4] = b,  SW[8] = cin
//          SW[15]  = HOLD: 1 = inputs held static (read LEDs), 0 = scope mode
//          BTN[0]  = reset (press = reset)
//
// SCOPE MODE (SW[15]=0): every 2^HOLD_BITS clocks (0.655 ms) the design alternates between
//   your switch vector and 0+0+0. p1 (sync) is HIGH while your vector is applied.
//
// PmodB outputs (pin number -> signal):
//   p1  = sync   (scope CH1, trigger on rising edge)
//   p2  = sum[0]
//   p3  = sum[1]
//   p4  = sum[2]
//   p7  = sum[3]
//   p8  = cout
//   p9  = a[0]   (only needed for the latency measurement, vs sum[0])
// LEDs: LED[3:0] = sum, LED[4] = cout.
module top_cla4_scope_direct #(
    parameter HOLD_BITS = 16
)(
    input         clk,
    input  [15:0] sw,
    input  [3:0]  btn,
    output [15:0] led,
    output        p1,
    output        p2,
    output        p3,
    output        p4,
    output        p7,
    output        p8,
    output        p9
);
    wire [3:0] sw_a   = sw[3:0];
    wire [3:0] sw_b   = sw[7:4];
    wire       sw_cin = sw[8];
    wire       hold   = sw[15];

    reg [HOLD_BITS-1:0] cnt = 0;
    reg                 phase = 1'b0;   // 0 = user vector, 1 = zeros
    always @(posedge clk) begin
        cnt <= cnt + 1'b1;
        if (&cnt) phase <= ~phase;
    end

    wire use_user = hold | ~phase;

    wire [3:0] a   = use_user ? sw_a   : 4'd0;
    wire [3:0] b   = use_user ? sw_b   : 4'd0;
    wire       cin = use_user ? sw_cin : 1'b0;

    wire [3:0] sum;
    wire       cout;

    cla_4bit u_cla (
        .clk (clk),
        .rst (~btn[0]),
        .a   (a),
        .b   (b),
        .cin (cin),
        .sum (sum),
        .cout(cout)
    );

    assign p1 = use_user;   // sync
    assign p2 = sum[0];
    assign p3 = sum[1];
    assign p4 = sum[2];
    assign p7 = sum[3];
    assign p8 = cout;
    assign p9 = a[0];

    assign led = {11'b0, cout, sum};
endmodule
