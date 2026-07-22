module max_fp16_256(
    output[15:0] float_result,
    output valid_out,
    input[16*256-1:0] float_ina,
    input valid_in,
    input clk,
    input rst_n
);

genvar i;
reg pip1;
reg pip2;
reg pip3;
reg pip4;
assign valid_out = pip3;

wire [16*256/4-1:0] float_ina_s1;
reg  [16*256/4-1:0] float_ina_s1_pip1;

generate
    for (i =0 ;i<256/4 ;i=i+1 ) begin : s1
        compare_4 u_compare_s1(
            .float_in(float_ina[16*4*i +: 16*4]),
            .max_data(float_ina_s1[16*i +: 16])
        );
    end
endgenerate

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        float_ina_s1_pip1 <= 0;
    end
    else if (valid_in) begin
        float_ina_s1_pip1 <= float_ina_s1;
    end
end

wire [16*256/16-1:0] float_ina_s2;
reg  [16*256/16-1:0] float_ina_s2_pip1;

generate
    for (i =0 ;i<256/16 ;i=i+1 ) begin : s2
        compare_4 u_compare_s2(
            .float_in(float_ina_s1_pip1[16*4*i +: 16*4]),
            .max_data(float_ina_s2[16*i +: 16])
        );
    end
endgenerate

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        float_ina_s2_pip1 <= 0;
    end
    else if (pip1) begin
        float_ina_s2_pip1 <= float_ina_s2;
    end
end

wire [16*256/64-1:0] float_ina_s3;
reg  [16*256/64-1:0] float_ina_s3_pip1;

generate
    for (i =0 ;i<256/64 ;i=i+1 ) begin : s3
        compare_4 u_compare_s3(
            .float_in(float_ina_s2_pip1[16*4*i +: 16*4]),
            .max_data(float_ina_s3[16*i +: 16])
        );
    end
endgenerate

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        float_ina_s3_pip1 <= 0;
    end
    else if (pip2) begin
        float_ina_s3_pip1 <= float_ina_s3;
    end
end

wire [16*256/256-1:0] float_ina_s4;
reg  [16*256/256-1:0] float_ina_s4_pip1;

generate
    for (i =0 ;i<256/256 ;i=i+1 ) begin : s4
        compare_4 u_compare_s4(
            .float_in(float_ina_s3_pip1[16*4*i +: 16*4]),
            .max_data(float_ina_s4[16*i +: 16])
        );
    end
endgenerate

assign float_result = float_ina_s4[15:0];

    //流水线控制
    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)
            pip1 <= 0;
        else if(valid_in)
            pip1 <= 1;
        else
            pip1 <= 0;
    end

    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)
            pip2 <= 0;
        else if(pip1)
            pip2 <= 1;
        else
            pip2 <= 0;
    end

    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)
            pip3 <= 0;
        else if(pip2)
            pip3 <= 1;
        else
            pip3 <= 0;
    end

    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)
            pip4 <= 0;
        else if(pip3)
            pip4 <= 1;
        else
            pip4 <= 0;
    end
endmodule