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

module cla_4bit(
    input  wire       clk,
    input  wire       rst,
    input  wire [3:0] a,
    input  wire [3:0] b,
    input  wire       cin,
    output wire [3:0] sum,
    output wire       cout
);
    wire [3:0] a_q, b_q;
    wire       cin_q;
    wire [3:0] sum_comb;
    wire       cout_comb;

    d_ff ff_a (
        .clk(clk),
        .rst(rst),
        .d(a),
        .q(a_q)
    );

    d_ff ff_b (
        .clk(clk),
        .rst(rst),
        .d(b),
        .q(b_q)
    );

    d_ff_1bit ff_cin (
        .clk(clk),
        .rst(rst),
        .d(cin),
        .q(cin_q)
    );

    cla_4bit_comb u_cla_core (
        .a(a_q),
        .b(b_q),
        .cin(cin_q),
        .sum_out(sum_comb),
        .cout(cout_comb)
    );

    d_ff ff_sum (
        .clk(clk),
        .rst(rst),
        .d(sum_comb),
        .q(sum)
    );

    d_ff_1bit ff_cout (
        .clk(clk),
        .rst(rst),
        .d(cout_comb),
        .q(cout)
    );
endmodule