`timescale 1ns / 1ps

/*
    data_buffer #(.data_width(),.buf_level()) DATA_BUF0(
        .dout(),
        .din(),
        .clk(),
        .rst()
        );
*/

module data_buffer #(parameter data_width = 4,buf_level = 1,default_value = {data_width{1'b0}}) (
    output[data_width-1:0] dout,
    output reg[data_width*buf_level-1:0] buf_all,
    input[data_width-1:0] din,
    input clk,
    input rst
    );
    
    wire[data_width*buf_level-1:0] buf_temp;
    
    integer j,k;
    
    genvar i;
    generate
        for(i = 0;i < data_width;i = i + 1) begin : reg_buf_gen
            reg_buffer #(.buf_level(buf_level),.default_value(default_value[i])) BUF(
                .buf_out(dout[i]),
                .buf_all(buf_temp[i*buf_level+:buf_level]),
                .buf_in(din[i]),
                .clk(clk),
                .rst(rst)
                );
        end
    endgenerate
    
    always@(*) begin
        for(j = 0;j < buf_level;j = j + 1) begin : buf_all_for
            for(k = 0;k < data_width;k = k + 1) begin : buf_data_for
                buf_all[j*data_width+k] = buf_temp[k*buf_level+j];
            end
        end
    end
    
endmodule