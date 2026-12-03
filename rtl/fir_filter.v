module fir_filter (
    input wire clk,
    input wire reset,
    input wire signed [15:0] data_in,
    input wire data_valid,
    output reg signed [15:0] data_out,
    output reg data_out_valid
);
    reg signed [15:0] fir_coeffs [0:100];
    
    initial begin
        $readmemh("coeffs.hex", fir_coeffs);
    end

    reg signed [15:0] shift_reg [0:100];
    reg signed [39:0] acc;
    reg [6:0] filter_counter;
    reg filter_busy;
    integer i;

    always @(posedge clk) begin
        if (reset) begin
            acc <= 0;
            filter_counter <= 0;
            filter_busy <= 0;
            data_out <= 0;
            data_out_valid <= 0;
        end else begin
            data_out_valid <= 0;
            
            if (data_valid && !filter_busy) begin
                for (i = 100; i > 0; i = i - 1)
                    shift_reg[i] <= shift_reg[i-1];
                shift_reg[0] <= data_in;
                
                filter_busy <= 1'b1;
                filter_counter <= 0;
                acc <= 0;
            end else if (filter_busy) begin
                if (filter_counter <= 100) begin
                    acc <= acc + (shift_reg[filter_counter] * fir_coeffs[filter_counter]);
                    filter_counter <= filter_counter + 1;
                end else begin
                    filter_busy <= 1'b0;
                    data_out <= acc[30:15];
                    data_out_valid <= 1'b1;
                end
            end
        end
    end
endmodule
