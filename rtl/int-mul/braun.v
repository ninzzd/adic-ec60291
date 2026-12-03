/*
Description: Unsigned Braun's array multiplier for Na-bit and Nb-bit input operands 
*/
module braun #(
    parameter Na = 4, Nb = 4
)(
    input [Na-1:0] a,
    input [Nb-1:0] b,
    output [Na+Nb-1:0] p 
);
    genvar i;
    genvar j;
    wire [Na-1:0] pp [0:Nb-1]; // partial products
    wire [Na-2:0] c [0:Nb-1]; // carry-out bits
    wire [Na-2:0] s [0:Nb-1]; // sum bits
    
    generate // partial product generation
        for(i = 0;i < Nb;i = i+1)
        begin: pp_gen_outer
            for(j = 0;j < Na;j = j+1)
            begin: pp_gen_inner
                assign pp[i][j] = a[j] & b[i];
            end
        end
    endgenerate

    generate // 2D adder generation with deterministic connections 
        for(i = 0;i < Nb;i = i+1)
        begin: adder_row_gen
            for(j = 0;j < Na-1;j = j+1)
            begin: adder_col_gen
                if(i == 0)
                begin
                    ha ha_u(
                        .a(pp[i][j+1]),
                        .b(pp[i+1][j]),
                        .s(s[i][j]),
                        .cout(c[i][j])
                    );
                end
                else if(i == Nb-1)
                begin
                    if(j == 0)
                    begin
                        ha ha_u(
                            .a(c[i-1][j]),
                            .b(s[i-1][j+1]),
                            .s(s[i][j]),
                            .cout(c[i][j])
                        );
                    end
                    else if(j == Na-2)
                    begin
                        fa fa_u(
                            .a(pp[i][j+1]),
                            .b(c[i-1][j]),
                            .cin(c[i][j-1]),
                            .s(s[i][j]),
                            .cout(c[i][j])
                        );
                    end
                    else
                    begin
                        fa fa_u(
                            .a(c[i-1][j]),
                            .b(s[i-1][j+1]),
                            .cin(c[i][j-1]),
                            .s(s[i][j]),
                            .cout(c[i][j])
                        );
                    end
                end
                else
                begin
                    if(j == Na-2)
                    begin
                        fa fa_u(
                            .a(pp[i+1][j]),
                            .b(pp[i][j+1]),
                            .cin(c[i-1][j]),
                            .s(s[i][j]),
                            .cout(c[i][j])
                        );
                    end
                    else
                    begin
                        fa fa_u(
                            .a(pp[i+1][j]),
                            .b(s[i-1][j+1]),
                            .cin(c[i-1][j]),
                            .s(s[i][j]),
                            .cout(c[i][j])
                        );
                    end
                end
            end
        end
    endgenerate

    assign p[0] = pp[0][0];

    generate
        for(i = 1;i < Na + Nb-1;i = i+1)
        begin: output_select_gen
            if(i < Nb)
                assign p[i] = s[i-1][0];
            else
                assign p[i] = s[Nb-1][i-Nb];
        end
    endgenerate

    assign p[Na+Nb-1] = c[Nb-1][Na-2];
    
endmodule