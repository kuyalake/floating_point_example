module add_fp16_256 (
    input clk,
    input rst_n,
    input valid_in,
    input [16*256-1:0]data_in,
    output valid_out,
    output reg[16-1:0]float_result
);

localparam      COMMON_DATA     = 0,
                POS_INF_DATA    = 1,
                NEG_INF_DATA    = 2,
                NAN_DATA        = 3;
genvar i;
reg[16-1:0]float_result_o;
reg pip1;
reg pip2;
reg pip3;
reg pip4;
reg pip5;
reg pip6;
reg pip7;
reg pip8;
wire            d_sign      [256 -1:0];
wire [5-1:0]    d_exp       [256 -1:0];
wire [12-1:0]   d_man       [256 -1:0];
wire [256 -1:0]  d_inf_1     ;
wire [256 -1:0]  d_inf_0     ;
wire [256 -1:0]  d_nan       ;

reg                r_d_sign      [256 -1:0];
reg  [5-1:0]       r_d_exp       [256 -1:0];
reg  signed[12-1:0]r_d_man       [256 -1:0];
reg  [256 -1:0]  r_d_inf_1     ;
reg  [256 -1:0]  r_d_inf_0     ;
reg  [256 -1:0]  r_d_nan       ;

reg  [5-1:0]       pip1_r_d_exp       [256 -1:0];
reg  signed[12-1:0]pip1_r_d_man       [256 -1:0];
reg  [5-1:0]       pip2_r_d_exp       [256 -1:0];
reg  signed[12-1:0]pip2_r_d_man       [256 -1:0];

wire signed[12-1:0]   d_man_inv   [256 -1:0];

reg [1:0]result_state;
reg [1:0]result_state_pip1;
reg [1:0]result_state_pip2;
reg [1:0]result_state_pip3;
reg [1:0]result_state_pip4;
reg [1:0]result_state_pip5;
reg [1:0]result_state_pip6;
assign valid_out = pip8;
//接受数据，解包
generate
    for (i = 0;i<256 ;i=i+1 ) begin :decode
        //无穷
        assign d_inf_1[i]= data_in[i*16 + 15 +: 1] && (data_in[i*16+10 +: 5] == {{5'b11111}});
        assign d_inf_0[i]= (!data_in[i*16 + 15 +: 1]) && (data_in[i*16+10 +: 5] == {{5'b11111}});
        //NAN
        assign d_nan[i] = (d_inf_1[i] | d_inf_0[i]) && (data_in[i*16    +: 10] != 0);

        //NAN变成0
        //符号位
        assign d_sign[i] = d_nan[i] ? 1'b0 : data_in[i*16 + 15 +: 1];
        //指数位
        assign d_exp[i]  = d_nan[i] ? 5'b0 : data_in[i*16+10 +: 5];
        //尾数位
        assign d_man[i]  = d_nan[i] ? 12'b0:(data_in[i*16+10 +: 5]==0 ? {2'b0,data_in[i*16    +: 10]} : {2'b01,data_in[i*16    +: 10]});

        assign d_man_inv[i] = data_in[i*16 + 15 +: 1]? (-d_man[i]) : d_man[i] ;
        
    end
endgenerate

//输出状态编码
/*正常逻辑
always@(posedge clk or negedge rst_n) begin
    if(!rst_n)
        result_state <= COMMON_DATA;
    else if (valid_in) begin
        if((d_nan != 0) | ((d_inf_1!=0) & (d_inf_0!=0)))
            result_state <= NAN_DATA;
        else if(d_inf_1!=0)
            result_state <= NEG_INF_DATA;
        else if(d_inf_0!=0)
            result_state <= POS_INF_DATA;
        else
            result_state <= COMMON_DATA;
    end  
end
*/
//NAN变成0的逻辑
always@(posedge clk or negedge rst_n) begin
    if(!rst_n)
        result_state <= COMMON_DATA;
    else if (valid_in) begin
        if(((d_inf_1!=0) & (d_inf_0!=0)))
            result_state <= NAN_DATA;
        else if(d_inf_1!=0)
            result_state <= NEG_INF_DATA;
        else if(d_inf_0!=0)
            result_state <= POS_INF_DATA;
        else
            result_state <= COMMON_DATA;
    end  
end
//数据打拍
wire [256*5-1:0]all_exp;
generate
    for (i = 0;i<256 ;i=i+1 ) begin :pip_s1
        assign all_exp[i*5 +:5] = r_d_exp [i];
        always@(posedge clk or negedge rst_n) begin
            if(!rst_n) begin 
                r_d_exp [i]  <= 0; 
                r_d_man [i]  <= 0;
            end
            else if (valid_in) begin
                r_d_exp [i]  <= d_exp [i]; 
                r_d_man [i]  <= d_man_inv [i];
            end  
        end
    end
endgenerate

//第一级每16个指数取最大，剩余指数和尾数打拍
wire [16*5-1:0]max_exp_s1;
reg  [16*5-1:0]max_exp_s1_pip;

always@(posedge clk or negedge rst_n) begin
    if(!rst_n)
        result_state_pip1 <= COMMON_DATA;
    else if (pip1) begin
        result_state_pip1 <= result_state;
    end  
end
generate
    for (i = 0;i<16 ;i=i+1 ) begin :max_s1
        max_16 max_n_1(
            .a          (result_state == COMMON_DATA? all_exp [i*16*5 +: 16*5] :0),
            .max_data   (max_exp_s1[i*5 +:5])
        ); 
    end
endgenerate

always@(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        max_exp_s1_pip  <= 0; 
    end
    else if (pip1) begin
        max_exp_s1_pip  <= max_exp_s1; 
    end  
end

generate
    for (i = 0;i<256 ;i=i+1 ) begin :pip_s2
        always@(posedge clk or negedge rst_n) begin
            if(!rst_n) begin 
                pip1_r_d_exp [i]  <= 0; 
                pip1_r_d_man [i]  <= 0;
            end
            else if (pip1) begin
                pip1_r_d_exp [i]  <= result_state==COMMON_DATA ? r_d_exp [i] : 0; 
                pip1_r_d_man [i]  <= result_state==COMMON_DATA ? r_d_man [i] : 0;
            end  
        end
    end
endgenerate

//第二级指数最大，其余打拍
wire [5-1:0]max_exp_s2;
reg  [5-1:0]max_exp_s2_pip;
max_16 max_n_2(
    .a          (max_exp_s1_pip),
    .max_data   (max_exp_s2)
); 

always@(posedge clk or negedge rst_n) begin
    if(!rst_n)
        result_state_pip2 <= COMMON_DATA;
    else if (pip2) begin
        result_state_pip2 <= result_state_pip1;
    end  
end

always@(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        max_exp_s2_pip  <= 0; 
    end
    else if (pip2) begin
        max_exp_s2_pip  <= max_exp_s2; 
    end  
end

generate
    for (i = 0;i<256 ;i=i+1 ) begin :pip_s3
        always@(posedge clk or negedge rst_n) begin
            if(!rst_n) begin 
                pip2_r_d_exp [i]  <= 0; 
                pip2_r_d_man [i]  <= 0;
            end
            else if (pip2) begin
                pip2_r_d_exp [i]  <= pip1_r_d_exp [i]; 
                pip2_r_d_man [i]  <= pip1_r_d_man [i];
            end  
        end
    end
endgenerate

//指数求差，尾数移位
wire signed[20-1 :0]shift_in[256-1:0];
wire signed[20-1 :0]shift_out[256-1:0];
wire [5-1 :0]shift_bias[256-1:0];
reg signed[20-1 :0]shift_out_pip[256-1:0];
reg  [5-1:0]max_exp_s2_pip1;

generate
    for (i = 0;i<256 ;i=i+1 ) begin :shift_stage
        assign shift_in[i]       =  {pip2_r_d_man [i],8'b0};
        assign shift_bias[i]     =  max_exp_s2_pip - pip2_r_d_exp [i];
        assign shift_out[i]      =  shift_in[i] >>> shift_bias[i];
    end
endgenerate

always@(posedge clk or negedge rst_n) begin
    if(!rst_n)
        result_state_pip3 <= COMMON_DATA;
    else if (pip3) begin
        result_state_pip3 <= result_state_pip2;
    end  
end

always@(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        max_exp_s2_pip1  <= 0; 
    end
    else if (pip3) begin
        max_exp_s2_pip1  <= max_exp_s2_pip; 
    end  
end

generate
    for (i = 0;i<256 ;i=i+1 ) begin :pip_s4
        always@(posedge clk or negedge rst_n) begin
            if(!rst_n) begin 
                shift_out_pip [i]  <= 0; 
            end
            else if (pip3) begin
                shift_out_pip [i]  <= shift_out [i]; 
            end  
        end
    end
endgenerate


//尾数加法第一级，每16个数求和
wire signed[20*256-1 :0]add_in_s1;
wire signed[24*16-1 :0]add_out_s1;
reg  signed[24*16-1 :0]add_out_s1_pip;
reg  [5-1:0]max_exp_s2_pip2;


generate
    for (i = 0;i<256 ;i=i+1 ) begin :add_stage_i
        assign add_in_s1 [i*20 +: 20] = shift_out_pip [i];
    end

    for (i = 0;i<16 ;i=i+1 ) begin :add_stage_s1
        add_16 #(
            .WIDTH_IN (20),
            .WIDTH_OUT(24)
        ) add_s1 (
            .data_in    (add_in_s1[i*20*16 +:16*20]),
            .data_out   (add_out_s1[i*24 +:24])
        );
    end

endgenerate

always@(posedge clk or negedge rst_n) begin
    if(!rst_n)
        result_state_pip4 <= COMMON_DATA;
    else if (pip4) begin
        result_state_pip4 <= result_state_pip3;
    end  
end

always@(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        max_exp_s2_pip2  <= 0; 
    end
    else if (pip4) begin
        max_exp_s2_pip2  <= max_exp_s2_pip1; 
    end  
end

always@(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        add_out_s1_pip   <= 0; 
    end
    else if (pip4) begin
        add_out_s1_pip   <= add_out_s1 ; 
    end  
end

//尾数加法第二级，
wire signed[28-1 :0]add_out_s2;
reg signed[28-1 :0]add_out_s2_pip;
reg  [5-1:0]max_exp_s2_pip3;

add_16 #(
    .WIDTH_IN (24),
    .WIDTH_OUT(28)
) add_s2 (
    .data_in    (add_out_s1_pip),
    .data_out   (add_out_s2)
);


always@(posedge clk or negedge rst_n) begin
    if(!rst_n)
        result_state_pip5 <= COMMON_DATA;
    else if (pip5) begin
        result_state_pip5 <= result_state_pip4;
    end  
end

always@(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        max_exp_s2_pip3  <= 0; 
    end
    else if (pip5) begin
        max_exp_s2_pip3  <= max_exp_s2_pip2; 
    end  
end

always@(posedge clk or negedge rst_n) begin
    if(!rst_n) begin 
        add_out_s2_pip   <= 0; 
    end
    else if (pip5) begin
        add_out_s2_pip   <= add_out_s2 ; 
    end  
end

//规范化
wire signed [28-1:0]abs_add;
assign abs_add = add_out_s2_pip[27 +:1] ? (-add_out_s2_pip) : add_out_s2_pip; // 23改27
reg [4-1:0]posit1;
reg [4-1:0]posit;
reg [4 :0] offset_case;
reg [6-1:0]compound_offset_s1;
reg [6-1:0] compound_offset_s1_;
reg [28-1:0]compound_result_s1;
reg [28-1:0]compound_result_s1_;
reg [6-1:0] compound_offset_s0;
reg [28-1:0]compound_result_s0;

reg [6-1:0] compound_offset_sbuf0;
reg [24-1:0]compound_result_sbuf0;


reg [6-1:0] compound_offset_sbuf1;
reg [28-1:0]compound_result_sbuf1;

    always@(*) begin
        compound_offset_s1_ = {1'b0,max_exp_s2_pip3} + 10;
        compound_result_s1_ = abs_add;
        casex (abs_add[27 -:14])
        14'b00000000000000 : posit1 = 5'b11111;
        14'b00000000000001 : posit1 = 5'd14 ;
        14'b0000000000001x : posit1 = 5'd13 ;
        14'b000000000001xx : posit1 = 5'd12 ;
        14'b00000000001xxx : posit1 = 5'd11 ;
        14'b0000000001xxxx : posit1 = 5'd10 ;
        14'b000000001xxxxx : posit1 = 5'd9 ;
        14'b00000001xxxxxx : posit1 = 5'd8 ;
        14'b0000001xxxxxxx : posit1 = 5'd7 ;
        14'b000001xxxxxxxx : posit1 = 5'd6 ;
        14'b00001xxxxxxxxx : posit1 = 5'd5 ;
        14'b0001xxxxxxxxxx : posit1 = 5'd4 ;
        14'b001xxxxxxxxxxx : posit1 = 5'd3 ;
        14'b01xxxxxxxxxxxx : posit1 = 5'd2 ;
        14'b1xxxxxxxxxxxxx : posit1 = 5'd1 ;
        default posit1 = 5'd0;
        endcase

        casex (abs_add[0 +: 14])
        14'b00000000000000 : posit = 5'b11111;
        14'b00000000000001 : posit = 5'd28 ;
        14'b0000000000001x : posit = 5'd27 ;
        14'b000000000001xx : posit = 5'd26 ;
        14'b00000000001xxx : posit = 5'd25 ;
        14'b0000000001xxxx : posit = 5'd24 ;
        14'b000000001xxxxx : posit = 5'd23 ;
        14'b00000001xxxxxx : posit = 5'd22 ;
        14'b0000001xxxxxxx : posit = 5'd21 ;
        14'b000001xxxxxxxx : posit = 5'd20 ;
        14'b00001xxxxxxxxx : posit = 5'd19 ;
        14'b0001xxxxxxxxxx : posit = 5'd18 ;
        14'b001xxxxxxxxxxx : posit = 5'd17 ;
        14'b01xxxxxxxxxxxx : posit = 5'd16 ;
        14'b1xxxxxxxxxxxxx : posit = 5'd15 ;
        default posit = 5'd0;
        endcase

        offset_case = posit1==5'b11111 ? posit : posit1;
        if (offset_case>=compound_offset_s1_) begin
            compound_offset_s1 = 0;
            compound_result_s1 = compound_result_s1_ << (offset_case - compound_offset_s1_);
        end
        else begin
            compound_offset_s1 = compound_offset_s1_ - offset_case;
            compound_result_s1 = compound_result_s1_ << offset_case;
        end
/*
        if (offset_case>=5'd11) begin
            compound_offset_s0 = 0;
            compound_result_s0 = compound_result_s1_ << 1;
        end
        else begin
            compound_offset_s0 = 5'd11 - offset_case;
            compound_result_s0 = compound_result_s1_ << offset_case;
        end
*/
    end
    reg out_sign ;

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n) begin
            compound_offset_sbuf1 <= 0;
            compound_result_sbuf1 <= 0;
        end
        else if (pip6) begin
            compound_offset_sbuf1 <= compound_offset_s1;
            compound_result_sbuf1 <= compound_result_s1;
        end
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n) begin
            out_sign <= 0;
        end
        else if (pip6) begin
            out_sign <= add_out_s2_pip[27 +:1];
        end
    end

    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)
            result_state_pip6 <= COMMON_DATA;
        else if (pip6) begin
            result_state_pip6 <= result_state_pip5;
        end  
    end
    reg [28-1:0]used_result1;
    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)
            used_result1 <= 0;
        else if (pip6) begin
            used_result1 <= abs_add;
        end  
    end

    wire [9:0] z_m;
    wire [6-1:0] z_e;
    wire       guard;
    wire       round_bit;
    wire       sticky;
    reg [15:0] common_result;
    
    
    assign guard = compound_result_sbuf1[17];
    assign round_bit = compound_result_sbuf1[16];
    assign sticky = (compound_result_sbuf1[15:0] != 0); 

    assign z_m = (guard && (round_bit | sticky | compound_result_sbuf1[18])) ? (compound_result_sbuf1[27:18] + 1) : compound_result_sbuf1[27:18];
    assign z_e = ((compound_result_sbuf1[27:18] == 10'h3ff) && (guard && (round_bit | sticky | compound_result_sbuf1[18]))) ? (compound_offset_sbuf1 + 1) : compound_offset_sbuf1;
    always@(*) begin

        if(z_e[6-1:0] > (15 * 2 ))
            common_result = {out_sign,{5{1'b1}},{10{1'b0}}};
        else 
            common_result = {out_sign,z_e[5-1:0],z_m};
    end
             
    
    //输出
    always@(*)begin
        case(result_state_pip6)
            COMMON_DATA: begin
                if(used_result1 == 0)
                    float_result_o = 0;
                else begin
                    float_result_o = common_result;
                end
            end
            
            POS_INF_DATA: begin
                float_result_o = {1'b0,{5{1'b1}},{10{1'b0}}};
            end
            
            NEG_INF_DATA: begin
                float_result_o = {1'b1,{5{1'b1}},{10{1'b0}}};
            end
            
            NAN_DATA: begin
                float_result_o = {1'b0,{(5+1){1'b1}},{(10-1){1'b0}}};
            end
            
            default: begin
                float_result_o = {1'b0,{(5+10){1'b1}}};
            end
        endcase
    end 

    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)
            float_result <= 0;
        else if (pip7) begin
            float_result <= float_result_o;
        end  
    end
//流水线控制

always@(posedge clk or negedge rst_n)begin
    if(!rst_n)
        pip1 <= 0;
    else if(valid_in)
        pip1 <= 1;
    else
        pip1 <= 0;
end

always@(posedge clk or negedge rst_n)begin
    if(!rst_n)
        pip2 <= 0;
    else if(pip1)
        pip2 <= 1;
    else
        pip2 <= 0;
end

always@(posedge clk or negedge rst_n)begin
    if(!rst_n)
        pip3 <= 0;
    else if(pip2)
        pip3 <= 1;
    else
        pip3 <= 0;
end

always@(posedge clk or negedge rst_n)begin
    if(!rst_n)
        pip4 <= 0;
    else if(pip3)
        pip4 <= 1;
    else
        pip4 <= 0;
end

always@(posedge clk or negedge rst_n)begin
    if(!rst_n)
        pip5 <= 0;
    else if(pip4)
        pip5 <= 1;
    else
        pip5 <= 0;
end

always@(posedge clk or negedge rst_n)begin
    if(!rst_n)
        pip6 <= 0;
    else if(pip5)
        pip6 <= 1;
    else
        pip6 <= 0;
end

always@(posedge clk or negedge rst_n)begin
    if(!rst_n)
        pip7 <= 0;
    else if(pip6)
        pip7 <= 1;
    else
        pip7 <= 0;
end

always@(posedge clk or negedge rst_n)begin
    if(!rst_n)
        pip8 <= 0;
    else if(pip7)
        pip8 <= 1;
    else
        pip8 <= 0;
end

    
endmodule
