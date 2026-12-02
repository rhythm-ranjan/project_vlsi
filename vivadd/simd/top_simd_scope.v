`timescale 1ns / 1ps
// =============================================================================
// Boolean board wrapper + scope demo for the 8-bit SIMD-reconfigurable CLA (simd_cla_8bit in SIMD.v)
//
// INPUTS
//   SW[7:0]   = a[7:0]
//   SW[15:8]  = b[7:0]
//   BTN[0]    = reset (press = reset; clears the toggles below too)
//   BTN[1]    = cin        (press to toggle 0/1, shown on LED[10])
//   BTN[2]    = simd_mode  (press to toggle 0=8-bit, 1=dual 4-bit, shown on LED[11])
//   BTN[3]    = HOLD       (press to toggle: 0 = scope mode, 1 = static inputs, shown on LED[12])
//   (set TOGGLE = 0 below if you want cin/mode to be "1 only while the button is held")
//
// LEDs: LED[7:0]=sum, LED[8]=cout_low, LED[9]=cout, LED[10]=cin, LED[11]=mode, LED[12]=hold
//
// SCOPE MODE (HOLD = 0): every 2^HOLD_BITS clocks (0.655 ms) the design alternates between
//   your switch vector and 0+0+0. pb1 (sync) is HIGH while your vector is applied.
//
// PmodB (8 signal pins)                 PmodA
//   pb1  = sync  (scope CH1 trigger)      pa1 = sum[7]
//   pb2  = sum[0]                         pa2 = cout_low
//   pb3  = sum[1]                         pa3 = cout
//   pb4  = sum[2]                         pa4 = a[0]  (latency measurement only, vs sum[0])
//   pb7  = sum[3]
//   pb8  = sum[4]
//   pb9  = sum[5]
//   pb10 = sum[6]
// =============================================================================

// Debounced pushbutton -> toggling (or momentary) state
module btn_toggle #(
    parameter DEB_BITS = 20,     // 2^20 clocks = 10.5 ms debounce at 100 MHz
    parameter TOGGLE   = 1
)(
    input      clk,
    input      rst,              // active high
    input      btn,
    output reg state = 1'b0
);
    reg [1:0]          s = 2'b00;
    reg                stable = 1'b0, stable_d = 1'b0;
    reg [DEB_BITS-1:0] c = 0;
    always @(posedge clk) begin
        s <= {s[0], btn};
        if (s[1] == stable) c <= 0;
        else begin
            c <= c + 1'b1;
            if (&c) stable <= s[1];
        end
        stable_d <= stable;
        if (rst)         state <= 1'b0;
        else if (TOGGLE) begin if (stable & ~stable_d) state <= ~state; end
        else             state <= stable;
    end
endmodule

module top_simd_scope #(
    parameter HOLD_BITS = 16,
    parameter TOGGLE    = 1
)(
    input         clk,
    input  [15:0] sw,
    input  [3:0]  btn,
    output [15:0] led,
    // PmodB
    output        pb1, pb2, pb3, pb4, pb7, pb8, pb9, pb10,
    // PmodA
    output        pa1, pa2, pa3, pa4
);
    // reset: btn[0] pressed (high) -> rst_n low
    wire rst_n = ~btn[0];

    reg [1:0] rst_s = 2'b00;
    always @(posedge clk) rst_s <= {rst_s[0], btn[0]};

    wire cin_s, mode_s, hold_s;
    btn_toggle #(.TOGGLE(TOGGLE)) u_cin  (.clk(clk), .rst(rst_s[1]), .btn(btn[1]), .state(cin_s));
    btn_toggle #(.TOGGLE(TOGGLE)) u_mode (.clk(clk), .rst(rst_s[1]), .btn(btn[2]), .state(mode_s));
    btn_toggle #(.TOGGLE(1))      u_hold (.clk(clk), .rst(rst_s[1]), .btn(btn[3]), .state(hold_s));

    // alternating phase for scope mode
    reg [HOLD_BITS-1:0] cnt = 0;
    reg                 phase = 1'b0;     // 0 = user vector, 1 = zeros
    always @(posedge clk) begin
        cnt <= cnt + 1'b1;
        if (&cnt) phase <= ~phase;
    end
    wire use_user = hold_s | ~phase;

    wire [7:0] a   = use_user ? sw[7:0]  : 8'd0;
    wire [7:0] b   = use_user ? sw[15:8] : 8'd0;
    wire       cin = use_user ? cin_s    : 1'b0;

    wire [7:0] sum;
    wire       cout_low, cout;

    simd_cla_8bit u_simd (
        .clk      (clk),
        .rst      (rst_n),
        .a        (a),
        .b        (b),
        .cin      (cin),
        .simd_mode(mode_s),
        .sum      (sum),
        .cout_low (cout_low),
        .cout     (cout)
    );

    // PmodB
    assign pb1  = use_user;   // sync
    assign pb2  = sum[0];
    assign pb3  = sum[1];
    assign pb4  = sum[2];
    assign pb7  = sum[3];
    assign pb8  = sum[4];
    assign pb9  = sum[5];
    assign pb10 = sum[6];
    // PmodA
    assign pa1  = sum[7];
    assign pa2  = cout_low;
    assign pa3  = cout;
    assign pa4  = a[0];

    assign led = {3'b0, hold_s, mode_s, cin_s, cout, cout_low, sum};
endmodule
