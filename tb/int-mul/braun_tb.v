/*
Description: Exhaustive testbench for the unsigned Braun array multiplier.

Run (from the repo root):
    iverilog -g2005 -Wall -s braun_tb -o braun_tb.vvp \
        tb/int-mul/braun_tb.v rtl/int-mul/braun.v rtl/util/ha.v rtl/util/fa.v
    vvp braun_tb.vvp
*/
module braun_tb;
    localparam Na = 4;
    localparam Nb = 4;

    reg  [Na-1:0]    a;
    reg  [Nb-1:0]    b;
    wire [Na+Nb-1:0] p_out;
    reg  [Na+Nb-1:0] p_exp;
    reg              err;
    integer          err_cnt;
    integer          ia, ib;

    braun #(
        .Na(Na),
        .Nb(Nb)
    ) uut (
        .a(a),
        .b(b),
        .p(p_out)
    );

    initial begin
        err_cnt = 0;
        $display("%8s %8s %8s %8s %4s %8s", "a", "b", "p_exp", "p_out", "err", "err_cnt");

        for (ia = 0; ia < (1 << Na); ia = ia + 1) begin
            for (ib = 0; ib < (1 << Nb); ib = ib + 1) begin
                a = ia;
                b = ib;
                #1;                     // let the combinational logic settle
                p_exp   = a * b;
                err     = (p_out !== p_exp);   // !== also flags X/Z outputs
                err_cnt = err_cnt + err;
                $display("%8d %8d %8d %8d %4b %8d", a, b, p_exp, p_out, err, err_cnt);
            end
        end

        if (err_cnt == 0)
            $display("PASS: all %0d vectors matched", (1 << (Na + Nb)));
        else
            $display("FAIL: %0d of %0d vectors mismatched", err_cnt, (1 << (Na + Nb)));
        $finish;
    end
endmodule
