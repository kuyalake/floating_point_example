module max_16 #(
    parameter WIDTH = 5,
    parameter NUM   = 16
) (
    input [NUM*WIDTH-1:0] a,
    output [WIDTH-1:0]max_data
);  
    wire [WIDTH-1:0]stage1[NUM/2 -1:0];
    wire [WIDTH-1:0]stage2[NUM/4 -1:0];
    wire [WIDTH-1:0]stage3[NUM/8 -1:0];
    wire [WIDTH-1:0]stage4[NUM/16 -1:0];

    genvar i;

    generate
        for (i =0 ;i< NUM/2 ;i=i+1 ) begin : s1
            assign stage1 [i] = a [2*i*WIDTH +: WIDTH] > a [(2*i+1)*WIDTH +: WIDTH] ? a [2*i*WIDTH +: WIDTH] : a [(2*i+1)*WIDTH +: WIDTH];
        end
    endgenerate

    generate
        for (i =0 ;i< NUM/4 ;i=i+1 ) begin : s2
            assign stage2 [i] = stage1 [2*i] > stage1 [2*i+1] ? stage1 [2*i] : stage1 [2*i+1];
        end
    endgenerate

    generate
        for (i =0 ;i< NUM/8 ;i=i+1 ) begin : s3
            assign stage3 [i] = stage2 [2*i] > stage2 [2*i+1] ? stage2 [2*i] : stage2 [2*i+1];
        end
    endgenerate

    generate
        for (i =0 ;i< NUM/16 ;i=i+1 ) begin : s4
            assign stage4 [i] = stage3 [2*i] > stage3 [2*i+1] ? stage3 [2*i] : stage3 [2*i+1];
        end
    endgenerate

    assign max_data = stage4[0];
    
endmodule