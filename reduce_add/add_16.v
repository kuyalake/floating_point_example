module add_16 #(
    parameter WIDTH_IN = 12,
    parameter WIDTH_OUT= 16
) (
    input [WIDTH_IN*16-1:0]data_in,
    output signed[WIDTH_OUT-1:0]data_out
);
    
    assign data_out = $signed(data_in[0 *WIDTH_IN +:WIDTH_IN]) + $signed(data_in[1 *WIDTH_IN +:WIDTH_IN]) + $signed(data_in[2 *WIDTH_IN +:WIDTH_IN]) + $signed(data_in[3 *WIDTH_IN +:WIDTH_IN]) + 
                      $signed(data_in[4 *WIDTH_IN +:WIDTH_IN]) + $signed(data_in[5 *WIDTH_IN +:WIDTH_IN]) + $signed(data_in[6 *WIDTH_IN +:WIDTH_IN]) + $signed(data_in[7 *WIDTH_IN +:WIDTH_IN]) + 
                      $signed(data_in[8 *WIDTH_IN +:WIDTH_IN]) + $signed(data_in[9 *WIDTH_IN +:WIDTH_IN]) + $signed(data_in[10*WIDTH_IN +:WIDTH_IN]) + $signed(data_in[11*WIDTH_IN +:WIDTH_IN]) + 
                      $signed(data_in[12*WIDTH_IN +:WIDTH_IN]) + $signed(data_in[13*WIDTH_IN +:WIDTH_IN]) + $signed(data_in[14*WIDTH_IN +:WIDTH_IN]) + $signed(data_in[15*WIDTH_IN +:WIDTH_IN]) ;
endmodule