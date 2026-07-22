module compare_4(
    input [16*4-1:0] float_in,
    output wire [16-1:0] max_data
);

localparam LESS = 0,
               EQUAL = 1,
               GREATER = 2,
               NAN_FALSE = 3;

reg [16-1:0] max_s1_1;
reg [16-1:0] max_s1_2;
reg [16-1:0] max_s2_1;
wire [2-1:0]  max_result_s1_1;
wire [2-1:0]  max_result_s1_2;
wire [2-1:0]  max_result_s2_1;

    float_compare_nonan #(
    .exponent_width (5),
    .mantissa_width (10)
    ) u_compare_s1_1(
    .compare_result(max_result_s1_1),
    .float_ina     (float_in[16*0 +: 16]),
    .float_inb     (float_in[16*1 +: 16])
    );

    float_compare_nonan #(
    .exponent_width (5),
    .mantissa_width (10)
    ) u_compare_s1_2(
    .compare_result(max_result_s1_2),
    .float_ina     (float_in[16*2 +: 16]),
    .float_inb     (float_in[16*3 +: 16])
    );

    float_compare_nonan #(
    .exponent_width (5),
    .mantissa_width (10)
    ) u_compare_s2_1(
    .compare_result(max_result_s2_1),
    .float_ina     (max_s1_1),
    .float_inb     (max_s1_2)
    );

    always@(*) begin 
        case(max_result_s1_1)
            LESS:       max_s1_1 <= float_in[16*1 +: 16];
            EQUAL:      max_s1_1 <= float_in[16*0 +: 16];
            GREATER:    max_s1_1 <= float_in[16*0 +: 16];
            NAN_FALSE:  max_s1_1 <= {1'b0,{(5+1){1'b1}},{(10-1){1'b0}}};
        endcase

        case(max_result_s1_2)
            LESS:       max_s1_2 <= float_in[16*3 +: 16];
            EQUAL:      max_s1_2 <= float_in[16*2 +: 16];
            GREATER:    max_s1_2 <= float_in[16*2 +: 16];
            NAN_FALSE:  max_s1_2 <= {1'b0,{(5+1){1'b1}},{(10-1){1'b0}}};
        endcase

        case(max_result_s2_1)
            LESS:       max_s2_1 <= max_s1_2;
            EQUAL:      max_s2_1 <= max_s1_1;
            GREATER:    max_s2_1 <= max_s1_1;
            NAN_FALSE:  max_s2_1 <= {1'b0,{(5+1){1'b1}},{(10-1){1'b0}}};
        endcase
    end

    assign max_data = max_s2_1;

endmodule