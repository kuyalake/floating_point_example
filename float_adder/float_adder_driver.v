/*
    float_adder_driver #(
        .exponent_width(),
        .mantissa_width()
        ) FLOAT_ADDER
        (
        .float_result(),
        .valid_out(),
        .float_ina(),
        .float_inb(),
        .valid_in(),
        .clk(),
        .rst_n()
        );
*/
//exponent_width为指数位，mantissa_width为尾数位
module float_adder_driver #(parameter
    exponent_width = 5,
    mantissa_width = 10
    )
    (
    output reg[exponent_width+mantissa_width:0] float_result,
    output valid_out,
    input[exponent_width+mantissa_width:0] float_ina,
    input[exponent_width+mantissa_width:0] float_inb,
    input valid_in,
    input clk,
    input rst_n
    );
    
    localparam MANT_OFFSET = 2**(exponent_width-1) - 1;
    
    localparam COMMON_DATA = 0,
               POS_INF_DATA = 1,
               NEG_INF_DATA = 2,
               NAN_DATA = 3;
    
    wire a_inf;
    wire b_inf;
    wire a_nan;
    wire b_nan;
    wire a_sign;
    wire b_sign;
    reg  sign_buf;
    reg  sign_sbuf;
    wire[1:0] cmp_result;
    wire[1:0] result_state_buf;
    wire[exponent_width-1:0] a_exponent;
    wire[exponent_width-1:0] b_exponent;
    wire[mantissa_width-1:0] a_mantissa;
    wire[mantissa_width-1:0] b_mantissa;
    wire[exponent_width-1:0] exponent_buf;
    wire[exponent_width-1:0] exponent_sbuf;
    wire[mantissa_width+1:0] used_result_buf;
    reg [mantissa_width+1:0] compound_result_sbuf0;
    reg [mantissa_width+1:0] compound_result_sbuf1;
    reg [mantissa_width+1:0] compound_result_sbuf2;
    reg [exponent_width-1:0] compound_offset_sbuf0;
    reg [exponent_width-1:0] compound_offset_sbuf1;
    reg [exponent_width-1:0] compound_offset_sbuf2;
    wire for_done_buf0;
    reg for_done0;
    reg for_done1;
    reg calcul_type;
    reg result_sign;
    reg[1:0] result_state;
    reg[1:0] result_state1;
    reg[1:0] result_state2;
    reg[1:0] result_state3;
    reg[mantissa_width:0] a_sync;
    reg[mantissa_width:0] b_sync;
    reg[mantissa_width:0] a_calcul;
    reg[mantissa_width:0] b_calcul;
    reg[exponent_width-1:0] a_shift;
    reg[exponent_width-1:0] b_shift;
    reg[mantissa_width+1:0] add_result;
    reg[mantissa_width+1:0] sub_result;
    reg[mantissa_width+1:0] used_result;
    reg[mantissa_width+1:0] used_result1;
    reg[exponent_width-1:0] used_exponent;
    reg[exponent_width-1:0] used_exponent1;
    reg[exponent_width-1:0] used_exponent2;
    reg[exponent_width-1:0] used_exponent3;
    reg[mantissa_width+1:0] compound_result;
    reg[mantissa_width+1:0] compound_result_s0;
    reg[mantissa_width+1:0] compound_result_s1;
    reg[mantissa_width+1:0] compound_result_s2;
    reg[exponent_width-1:0] compound_offset;
    reg[exponent_width-1:0] compound_offset_s0;
    reg[exponent_width-1:0] compound_offset_s1;
    reg[exponent_width-1:0] compound_offset_s2;
    //reg[exponent_width-1:0] compound_offset_s1_;
    reg[exponent_width : 0] compound_offset_s1_; //需要多保留一位
    reg[mantissa_width+1:0] compound_result_s1_;
    reg [3:0] posit;
    reg pip1;
    reg pip2;
    reg pip3;
    reg pip4;

    assign valid_out = pip3;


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

    
    integer i;
    
    //符号位
    assign a_sign = float_ina[exponent_width+mantissa_width];
    assign b_sign = float_inb[exponent_width+mantissa_width];
    //指数位
    assign a_exponent = float_ina[exponent_width+mantissa_width-1-:exponent_width];
    assign b_exponent = float_inb[exponent_width+mantissa_width-1-:exponent_width];
    //尾数位
    assign a_mantissa = float_ina[0+:mantissa_width];
    assign b_mantissa = float_inb[0+:mantissa_width];
    //无穷
    assign a_inf = a_exponent == {exponent_width{1'b1}};
    assign b_inf = b_exponent == {exponent_width{1'b1}};
    //NAN
    assign a_nan = a_inf && a_mantissa != 0;
    assign b_nan = b_inf && b_mantissa != 0;
    
    //符号位是否相同
    always@(posedge clk)begin
        if(!rst_n)
            calcul_type <= 0;
        else if(valid_in)
            calcul_type <= a_sign != b_sign;
    end
    
    //计算类型and打排
    always@(posedge clk or negedge rst_n) begin
        if(!rst_n)
            result_state <= COMMON_DATA;
        else if(valid_in) begin
                if(a_nan || b_nan)
                    result_state <= NAN_DATA;
                else begin
                    case({a_sign,a_inf,b_sign,b_inf})
                        4'b0000: result_state <= COMMON_DATA;
                        4'b0001: result_state <= POS_INF_DATA;
                        4'b0010: result_state <= COMMON_DATA;
                        4'b0011: result_state <= NEG_INF_DATA;
                        4'b0100: result_state <= POS_INF_DATA;
                        4'b0101: result_state <= POS_INF_DATA;
                        4'b0110: result_state <= POS_INF_DATA;
                        4'b0111: result_state <= NAN_DATA;
                        4'b1000: result_state <= COMMON_DATA;
                        4'b1001: result_state <= POS_INF_DATA;
                        4'b1010: result_state <= COMMON_DATA;
                        4'b1011: result_state <= NEG_INF_DATA;
                        4'b1100: result_state <= NEG_INF_DATA;
                        4'b1101: result_state <= NAN_DATA;
                        4'b1110: result_state <= NEG_INF_DATA;
                        4'b1111: result_state <= NEG_INF_DATA;
                    endcase
                end
        end
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            result_state1 <= COMMON_DATA;
        else if(pip1)
            result_state1 <= result_state;
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            result_state2 <= COMMON_DATA;
        else if(pip2)
            result_state2 <= result_state1;
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            result_state3 <= COMMON_DATA;
        else if(pip3)
            result_state3 <= result_state2;
    end


    
    //符号位比较打拍
    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            used_exponent <= 0;
        else if (valid_in) begin
                if(a_exponent > b_exponent)
                    used_exponent <= a_exponent;
                else
                    used_exponent <= b_exponent;
        end
            
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            used_exponent1 <= 0;
        else if(pip1)
            used_exponent1 <= used_exponent;
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            used_exponent2 <= 0;
        else if(pip2)
            used_exponent2 <= used_exponent1;
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            used_exponent3 <= 0;
        else if(pip3)
            used_exponent3 <= used_exponent2;
    end
    

    //移位后打拍
    //移位计算
    always@(*) begin
        if(a_exponent > b_exponent) begin
            a_shift = 0;
            if(b_exponent == 0)
                b_shift = a_exponent - b_exponent - 1;
            else
                b_shift = a_exponent - b_exponent;
        end
        else if(a_exponent < b_exponent) begin
            if(a_exponent == 0)
                a_shift = b_exponent - a_exponent - 1;
            else
                a_shift = b_exponent - a_exponent;
            b_shift = 0;
        end
        else begin
            a_shift = 0;
            b_shift = 0;
        end
        
        if(a_exponent != 0)
            a_sync = {1'b1,a_mantissa} >> a_shift;
        else
            a_sync = {1'b0,a_mantissa} >> a_shift;
            
        if(b_exponent != 0)
            b_sync = {1'b1,b_mantissa} >> b_shift;
        else
            b_sync = {1'b0,b_mantissa} >> b_shift;
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n) begin
            a_calcul <= 0;
            b_calcul <= 0;
            result_sign <= 0;
        end
        else if (valid_in) begin
            if(a_sign != b_sign) begin
                if(cmp_result == 2'b00) begin
                    a_calcul <= b_sync;
                    b_calcul <= a_sync;
                    result_sign <= b_sign;
                end
                else begin
                    a_calcul <= a_sync;
                    b_calcul <= b_sync;
                    result_sign <= a_sign;
                end
            end
            else begin
                a_calcul <= a_sync;
                b_calcul <= b_sync;
                result_sign <= a_sign;
            end
        end
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            sign_buf <= 0;
        else if (pip1) begin
            sign_buf <= result_sign;
        end
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            sign_sbuf <= 0;
        else if (pip2) begin
            sign_sbuf <= sign_buf;
        end
    end
             
    
    //计算完打拍
    //尾数计算

    always@(*) begin
        add_result = a_calcul + b_calcul;
        sub_result = a_calcul - b_calcul;
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            used_result <= 0;
        else if (pip1) begin
            if(calcul_type)
                used_result <= sub_result;
            else
                used_result <= add_result;
        end
    end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n)
            used_result1 <= 0;
        else if (pip2) begin
            used_result1 <= used_result;
        end
    end

    always@(*) begin
        if(used_result[mantissa_width]) begin
            compound_offset_s0 = 1;
            compound_result_s0 = used_result << 2;
        end
        else begin
            compound_offset_s0 = 0;
            // debug
            // compound_result_s0 = used_result << 1;
            compound_result_s0 = used_result << 2;
        end
    end

    always@(*) begin
        //for_done0 = 0;
        compound_offset_s1_ = used_exponent1 + 2; //6bit
        compound_result_s1_ = used_result;
        casex (used_result)
        12'b000000000000 : posit = 4'b1111;
        12'b000000000001 : posit = 4'd12;
        12'b00000000001x : posit = 4'd11;
        12'b0000000001xx : posit = 4'd10;
        12'b000000001xxx : posit = 4'd9 ;
        12'b00000001xxxx : posit = 4'd8 ;
        12'b0000001xxxxx : posit = 4'd7 ;
        12'b000001xxxxxx : posit = 4'd6 ;
        12'b00001xxxxxxx : posit = 4'd5 ;
        12'b0001xxxxxxxx : posit = 4'd4 ;
        12'b001xxxxxxxxx : posit = 4'd3 ;
        12'b01xxxxxxxxxx : posit = 4'd2 ;
        12'b1xxxxxxxxxxx : posit = 4'd1 ;
        default posit = 4'd0;
        endcase

        if (posit>=compound_offset_s1_) begin
            compound_offset_s1 = 0;
            // debug
            // compound_result_s1 = compound_result_s1_ << (posit - compound_offset_s1_);
            compound_result_s1 = compound_result_s1_ << (compound_offset_s1_ - 1);
        end
        else begin
            compound_offset_s1 = compound_offset_s1_ - posit;
            compound_result_s1 = compound_result_s1_ << posit;
        end
        //compound_offset_s1 = compound_offset_s1 - posit;
        //compound_result_s1 = compound_result_s1 << posit;

        //for(i = mantissa_width + 1;i >= mantissa_width / 2;i = i - 1) begin :offset_for0
        //    if(!for_done0) begin
        //        if(used_result[i] == 1)
        //            for_done0 = 1;
        //        compound_offset_s1 = compound_offset_s1 - 1;
        //        compound_result_s1 = compound_result_s1 << 1;
        //    end
        //end
    end
    //always @(*) begin
    //    casex (used_result)
    //    12'b000000000000 : posit = 4'b1111;
    //    12'b000000000001 : posit = 4'd12;
    //    12'b00000000001x : posit = 4'd11;
    //    12'b0000000001xx : posit = 4'd10;
    //    12'b000000001xxx : posit = 4'd9 ;
    //    12'b00000001xxxx : posit = 4'd8 ;
    //    12'b0000001xxxxx : posit = 4'd7 ;
    //    12'b000001xxxxxx : posit = 4'd6 ;
    //    12'b00001xxxxxxx : posit = 4'd5 ;
    //    12'b0001xxxxxxxx : posit = 4'd4 ;
    //    12'b001xxxxxxxxx : posit = 4'd3 ;
    //    12'b01xxxxxxxxxx : posit = 4'd2 ;
    //    12'b1xxxxxxxxxxx : posit = 4'd1 ;
    //    default posit = 4'd0;
    //    endcase
    //end

    //always@(*) begin
    //    for_done1 = 0;
    //    compound_offset_s2 = used_exponent1 + 2 - (mantissa_width + 1 - mantissa_width / 2);
    //    compound_result_s2 = used_result << (mantissa_width + 1 - mantissa_width / 2);
    //    for(i = mantissa_width / 2;i >= 0;i = i - 1) begin :offset_for1
    //        if(!for_done1) begin
    //            if(used_result[i] == 1)
    //                for_done1 = 1;
    //            compound_offset_s2 = compound_offset_s2 - 1;
    //            compound_result_s2 = compound_result_s2 << 1;
    //        end
    //    end
    //end

    always@(posedge clk or negedge rst_n)begin
        if(!rst_n) begin
            compound_offset_sbuf0 <= 0;
            compound_result_sbuf0 <= 0;
            compound_offset_sbuf1 <= 0;
            compound_result_sbuf1 <= 0;
            //compound_offset_sbuf2 <= 0;
            //compound_result_sbuf2 <= 0;
        end
        else if (pip2) begin
            compound_offset_sbuf0 <= compound_offset_s0;
            compound_result_sbuf0 <= compound_result_s0;
            compound_offset_sbuf1 <= compound_offset_s1;
            compound_result_sbuf1 <= compound_result_s1;
            //compound_offset_sbuf2 <= compound_offset_s2;
            //compound_result_sbuf2 <= compound_result_s2;
        end
    end



    
    always@(*) begin
        if(used_exponent2 == 0) begin
            compound_offset = compound_offset_sbuf0;
            compound_result = compound_result_sbuf0;
        end
        else if(used_result1[mantissa_width+1:0] != 0) begin
                compound_offset = compound_offset_sbuf1;
                compound_result = compound_result_sbuf1;
        end
        else begin
            compound_offset = 0;
            compound_result = 0;
        end
    end

    wire [9:0] z_m;
    wire [4:0] z_e;
    wire       guard;
    wire       round_bit;
    wire       sticky;
    reg [15:0] common_result;
    
    assign guard = compound_result[1];
    assign round_bit = compound_result[0];
    //assign sticky = (compound_result[9:0] != 0); 

    assign z_m = (guard && (round_bit | compound_result[2])) ? (compound_result[11:2] + 1) : compound_result[11:2];
    assign z_e = ((compound_result[11:2] == 10'h3ff) && (guard && (round_bit | compound_result[2]))) ? (compound_offset + 1) : compound_offset;
    always@(*) begin

        if(z_e[exponent_width-1:0] == (MANT_OFFSET * 2 + 1))
            common_result = {sign_sbuf,{exponent_width{1'b1}},{mantissa_width{1'b0}}};
        else 
            common_result = {sign_sbuf,z_e,z_m};
    end
             
    
    //输出
    always@(*)begin
        case(result_state2)
            COMMON_DATA: begin
                if(used_result1 == 0)
                    float_result = 0;
                else begin
                    float_result = common_result;
                end
            end
            
            POS_INF_DATA: begin
                float_result = {1'b0,{exponent_width{1'b1}},{mantissa_width{1'b0}}};
            end
            
            NEG_INF_DATA: begin
                float_result = {1'b1,{exponent_width{1'b1}},{mantissa_width{1'b0}}};
            end
            
            NAN_DATA: begin
                float_result = {1'b0,{(exponent_width+1){1'b1}},{(mantissa_width-1){1'b0}}};
            end
            
            default: begin
                float_result = {1'b0,{(exponent_width+mantissa_width){1'b1}}};
            end
        endcase
    end 

    
    //符号位找0加移位
    
    
    float_compare #(
        .exponent_width(exponent_width),
        .mantissa_width(mantissa_width)
        ) FLOAT_CMP
        (
        .compare_result(cmp_result),
        .float_ina({1'b0,float_ina[exponent_width+mantissa_width-1:0]}),
        .float_inb({1'b0,float_inb[exponent_width+mantissa_width-1:0]})
        );
    /*
    reg_buffer #(.buf_level(2)) BUF0(
        .buf_all({sign_sbuf,sign_buf}),
        .buf_in(result_sign),
        .clk(clk),
        .rst_n(rst_n)
        );
    
    reg_buffer #(.buf_level(1)) BUF1(
        .buf_out(for_done_buf0),
        .buf_in(for_done0),
        .clk(clk),
        .rst_n(rst_n)
        );
    
    reg_buffer #(.buf_level(4)) BUF2(
        .buf_out(valid_out),
        .buf_in(valid_in),
        .clk(clk),
        .rst_n(rst_n)
        );
    
    data_buffer #(.data_width(mantissa_width+2),.buf_level(1)) DATA_BUF0(
        .dout(used_result_buf),
        .din(used_result),
        .clk(clk),
        .rst_n(rst_n)
        );
    
    data_buffer #(.data_width(exponent_width),.buf_level(2)) DATA_BUF1(
        .buf_all({exponent_sbuf,exponent_buf}),
        .din(used_exponent),
        .clk(clk),
        .rst_n(rst_n)
        );
    
    data_buffer #(.data_width((mantissa_width+2)*3),.buf_level(1)) DATA_BUF2(
        .dout({compound_result_sbuf2,compound_result_sbuf1,compound_result_sbuf0}),
        .din({compound_result_s2,compound_result_s1,compound_result_s0}),
        .clk(clk),
        .rst_n(rst_n)
        );
    
    data_buffer #(.data_width((exponent_width+2)*3),.buf_level(1)) DATA_BUF3(
        .dout({compound_offset_sbuf2,compound_offset_sbuf1,compound_offset_sbuf0}),
        .din({compound_offset_s2,compound_offset_s1,compound_offset_s0}),
        .clk(clk),
        .rst_n(rst_n)
        );
    
    data_buffer #(.data_width(exponent_width),.buf_level(2)) DATA_BUF4(
        .dout(result_state_buf),
        .din(result_state),
        .clk(clk),
        .rst_n(rst_n)
        );
        */
    
endmodule
