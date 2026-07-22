`timescale 1ns / 1ps

/*
    float_compare #(
        .exponent_width(),
        .mantissa_width()
        ) FLOAT_CMP
        (
        .compare_result(),
        .float_ina(),
        .float_inb()
        );
*/

//compare_result：
//2'b00:float_ina < float_inb
//2'b01:float_ina == float_inb
//2'b10:float_ina > float_inb
//2'b11:无法比较（两者至少包含一个NAN）
module float_compare #(parameter
    exponent_width = 8,
    mantissa_width = 23
    )
    (
    output reg[1:0] compare_result,
    input[exponent_width+mantissa_width:0] float_ina,
    input[exponent_width+mantissa_width:0] float_inb
    );
    
    localparam MANT_OFFSET = 2**(exponent_width-1) - 1;
    
    localparam LESS = 0,
               EQUAL = 1,
               GREATER = 2,
               NAN_FALSE = 3;
    
    wire a_inf;
    wire b_inf;
    wire a_nan;
    wire b_nan;
    wire a_sign;
    wire b_sign;
    wire[exponent_width-1:0] a_exponent;
    wire[exponent_width-1:0] b_exponent;
    wire[mantissa_width-1:0] a_mantissa;
    wire[mantissa_width-1:0] b_mantissa;
    
    assign a_sign = float_ina[exponent_width+mantissa_width];
    assign b_sign = float_inb[exponent_width+mantissa_width];
    assign a_exponent = float_ina[exponent_width+mantissa_width-1-:exponent_width];
    assign b_exponent = float_inb[exponent_width+mantissa_width-1-:exponent_width];
    assign a_mantissa = float_ina[0+:mantissa_width];
    assign b_mantissa = float_inb[0+:mantissa_width];
    
    assign a_inf = a_exponent == {exponent_width{1'b1}};
    assign b_inf = b_exponent == {exponent_width{1'b1}};
    
    assign a_nan = a_inf && a_mantissa != 0;
    assign b_nan = b_inf && b_mantissa != 0;
    
    always@(*) begin
        if(a_nan || b_nan)
            compare_result = NAN_FALSE;
        else begin
            case({a_sign,b_sign})
                2'b00: begin
                    if(a_exponent > b_exponent)
                        compare_result = GREATER;
                    else if(a_exponent < b_exponent)
                        compare_result = LESS;
                    else begin
                        if(a_mantissa > b_mantissa)
                            compare_result = GREATER;
                        else if(a_mantissa < b_mantissa)
                            compare_result = LESS;
                        else
                            compare_result = EQUAL;
                    end
                end
                
                2'b01: begin
                    compare_result = GREATER;
                end
                
                2'b10: begin
                    compare_result = LESS;
                end
                
                2'b11: begin
                    if(a_exponent > b_exponent)
                        compare_result = LESS;
                    else if(a_exponent < b_exponent)
                        compare_result = GREATER;
                    else begin
                        if(a_mantissa > b_mantissa)
                            compare_result = LESS;
                        else if(a_mantissa < b_mantissa)
                            compare_result = GREATER;
                        else
                            compare_result = EQUAL;
                    end
                end
                
                default: compare_result = LESS;
            endcase
        end
    end
    
endmodule
