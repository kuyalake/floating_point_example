`timescale 1ns / 1ps

/*
    float_adder #(.float_type()) FLOAT_ADDER(
        .float_result(),
        .valid_out(),
        .float_ina(),
        .float_inb(),
        .valid_in(),
        .clk(),
        .rst()
        );
*/

//四级流水线浮点数加法器
//float_type可以定义为以下几种类型：
//"float" 单精度浮点数（32位）
//"half_float" 半单精度浮点数（16位）
//"reduced_float" 减小型单精度浮点数（26位）
//"reduced_double" 减小型双精度浮点数（48位）
//"double" 双精度浮点数（64位）
//"long_double" 长双精度浮点数（80位）
//"quadruple" 四倍精度浮点数（128位）
module float_adder #(parameter float_type = "float")(
    output[127:0] float_result,
    output valid_out,
    input[127:0] float_ina,
    input[127:0] float_inb,
    input valid_in,
    input clk,
    input rst
    );
    
    function integer float_param(input integer par_nums);
        case(float_type)
            "float": begin
                case(par_nums)
                    0: float_param = 8;
                    1: float_param = 23;
                    default: float_param = 8;
                endcase
            end
            
            "half_float": begin
                case(par_nums)
                    0: float_param = 5;
                    1: float_param = 10;
                    default: float_param = 5;
                endcase
            end
            
            "reduced_float": begin
                case(par_nums)
                    0: float_param = 8;
                    1: float_param = 17;
                    default: float_param = 8;
                endcase
            end
            
            "reduced_double": begin
                case(par_nums)
                    0: float_param = 11;
                    1: float_param = 36;
                    default: float_param = 11;
                endcase
            end
            
            "double": begin
                case(par_nums)
                    0: float_param = 11;
                    1: float_param = 52;
                    default: float_param = 11;
                endcase
            end
            
            "long_double": begin
                case(par_nums)
                    0: float_param = 15;
                    1: float_param = 64;
                    default: float_param = 15;
                endcase
            end
            
            "quadruple": begin
                case(par_nums)
                    0: float_param = 15;
                    1: float_param = 112;
                    default: float_param = 15;
                endcase
            end
            
            default: begin
                case(par_nums)
                    0: float_param = 8;
                    1: float_param = 23;
                    default: float_param = 8;
                endcase
            end
        endcase
    endfunction
    
    localparam exponent_width = float_param(0),
               mantissa_width = float_param(1);
    
    wire[exponent_width+mantissa_width:0] float_data;
    
    assign float_result = {{(128-exponent_width+mantissa_width){1'b0}},float_data};
    
    float_adder_driver #(
        .exponent_width(exponent_width),
        .mantissa_width(mantissa_width)
        ) FLOAT_ADDER_DRI
        (
        .float_result(float_data),
        .valid_out(valid_out),
        .float_ina(float_ina[exponent_width+mantissa_width:0]),
        .float_inb(float_inb[exponent_width+mantissa_width:0]),
        .valid_in(valid_in),
        .clk(clk),
        .rst(rst)
        );
    
endmodule
