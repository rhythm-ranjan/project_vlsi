`timescale 1ns / 1ps

module d_ff(
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] d,
    output reg  [3:0] q
);
    always @(posedge clk or negedge rst) begin
        if (!rst)
            q <= 4'b0000;
        else
            q <= d;
    end
endmodule

module d_ff_1bit(
    input  wire clk,
    input  wire rst,
    input  wire d,
    output reg  q
);
    always @(posedge clk or negedge rst) begin
        if (!rst)
            q <= 1'b0;
        else
            q <= d;
    end
endmodule

module pg_block(
    input  wire [3:0] a,
    input  wire [3:0] b,
    output reg  [3:0] p,
    output reg  [3:0] g
);
    always @(*) begin
        p = a ^ b;
        g = a & b;
    end
endmodule

module cla_gen (
    input  wire [3:0] p,
    input  wire [3:0] g,
    input  wire       c0,
    output reg  [3:1] c,
    output reg        cout
);
    always @(*) begin
        c[1] = g[0] | (p[0] & c0);
        c[2] = g[1] | (p[1] & g[0]) | (p[1] & p[0] & c0);
        c[3] = g[2] | (p[2] & g[1]) | (p[2] & p[1] & g[0]) | (p[2] & p[1] & p[0] & c0);
        cout = g[3] | (p[3] & g[2]) | (p[3] & p[2] & g[1]) | (p[3] & p[2] & p[1] & g[0]) | (p[3] & p[2] & p[1] & p[0] & c0);
    end
endmodule

module sum (
    input  wire [3:0] p,
    input  wire [3:0] c_in,
    output reg  [3:0] sum
);
    always @(*) begin
        sum = p ^ c_in;
    end
endmodule

module cla_4bit_comb(
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire       cin,
    output wire [3:0] sum_out,
    output wire       cout
);
    wire [3:0] p, g;
    wire [3:1] c;

    pg_block u_pg (
        .a(a),
        .b(b),
        .p(p),
        .g(g)
    );

    cla_gen u_cla_gen (
        .p(p),
        .g(g),
        .c0(cin),
        .c(c),
        .cout(cout)
    );

    sum u_sum (
        .p(p),
        .c_in({c, cin}),
        .sum(sum_out)
    );
endmodule

module carry_gate_cell(
    input  wire cout_0,
    input  wire simd_mode,
    output reg  cin_1
);
    always @(*) begin
        if (simd_mode)
            cin_1 = 1'b0;
        else
            cin_1 = cout_0;
    end
endmodule

module simd_cla_8bit_comb(
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire       cin,
    input  wire       simd_mode,
    output wire [7:0] sum_out,
    output wire       cout_low,
    output wire       cout
);
    wire c_inter_raw;
    wire c_inter_gated;

    cla_4bit_comb CLA_0 (
        .a(a[3:0]),
        .b(b[3:0]),
        .cin(cin),
        .sum_out(sum_out[3:0]),
        .cout(c_inter_raw)
    );

    carry_gate_cell u_carry_gate (
        .cout_0(c_inter_raw),
        .simd_mode(simd_mode),
        .cin_1(c_inter_gated)
    );

    cla_4bit_comb CLA_1 (
        .a(a[7:4]),
        .b(b[7:4]),
        .cin(c_inter_gated),
        .sum_out(sum_out[7:4]),
        .cout(cout)
    );

    assign cout_low = c_inter_raw;
endmodule

module simd_cla_8bit(
    input  wire       clk,
    input  wire       rst,
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire       cin,
    input  wire       simd_mode,
    output wire [7:0] sum,
    output wire       cout_low,
    output wire       cout 
);
    wire [7:0] a_q, b_q;
    wire [7:0] sum_comb;
    wire       cout_low_comb, cout_comb;

    d_ff ff_a_low  (.clk(clk), .rst(rst), .d(a[3:0]), .q(a_q[3:0]));
    d_ff ff_a_high (.clk(clk), .rst(rst), .d(a[7:4]), .q(a_q[7:4]));

    d_ff ff_b_low  (.clk(clk), .rst(rst), .d(b[3:0]), .q(b_q[3:0]));
    d_ff ff_b_high (.clk(clk), .rst(rst), .d(b[7:4]), .q(b_q[7:4]));

    simd_cla_8bit_comb u_simd_core (
        .a(a_q),
        .b(b_q),
        .cin(cin),
        .simd_mode(simd_mode),
        .sum_out(sum_comb),
        .cout_low(cout_low_comb),
        .cout(cout_comb)
    );

    d_ff      ff_sum_low  (.clk(clk), .rst(rst), .d(sum_comb[3:0]), .q(sum[3:0]));
    d_ff      ff_sum_high (.clk(clk), .rst(rst), .d(sum_comb[7:4]), .q(sum[7:4]));
    d_ff_1bit ff_cout_low (.clk(clk), .rst(rst), .d(cout_low_comb), .q(cout_low));
    d_ff_1bit ff_cout     (.clk(clk), .rst(rst), .d(cout_comb),     .q(cout));

endmodule