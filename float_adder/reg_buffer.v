`timescale 1ns / 1ps

/*
    reg_buffer #(.buf_level()) BUF0(
        .buf_out(),
        .buf_in(),
        .clk(),
        .rst()
        );
*/

//1bit的寄存器缓存模块，buf_level为缓存级数，最低设置为1
module reg_buffer #(parameter buf_level = 1,default_value = 0)(
    output buf_out,
    output[buf_level-1:0] buf_all,
    input buf_in,
    input clk,
    input rst
    );
    
    reg[buf_level-1:0] data_buf;
    
    assign buf_out = data_buf[buf_level-1];
    assign buf_all = data_buf;
    
    always@(posedge clk or posedge rst)
    begin
        if(rst)
            data_buf <= {buf_level{default_value}};
        else
            data_buf <= {data_buf,buf_in}; 
    end
    
endmodule
