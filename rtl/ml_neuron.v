 module ml_neuron (
    input wire clk,
    input wire reset,
    input wire signed [15:0] filtered_data,
    input wire data_valid,
    output reg anomaly,
    output reg score_valid
);
    // Веса в формате Q9.6 (умноженные на 64, как в Python)
    // Загружаются из weights.hex (строка 0: W1, строка 1: W2, строка 2: BIAS)
       localparam signed [15:0] W1   = 16'sh00e8; //  232
    localparam signed [15:0] W2   = 16'sh00da; //  218
    localparam signed [15:0] BIAS = 16'shff5f; // -161

    reg [6:0] sample_cnt;
    reg [15:0] max_acc;
    reg [23:0] sum_acc;

    // Модуль текущего отсчета (без переполнения для -32768)
    wire signed [16:0] data_ext = {filtered_data[15], filtered_data};
    wire [15:0] abs_val = (data_ext < 0) ? -data_ext : data_ext[15:0];

    // Обновленные максимум и сумма с учетом 100-го отсчета
    wire [15:0] next_max = (abs_val > max_acc) ? abs_val : max_acc;
    wire [23:0] next_sum = sum_acc + abs_val;

    // Среднее по 100 отсчетам: деление на 100 заменено на (sum * 655) >> 16 (погрешность < 0.05%)
    wire [31:0] mean_calc = (next_sum * 32'd655) >> 16;

    wire signed [31:0] max_s  = {16'd0, next_max};
    wire signed [31:0] mean_s = {16'd0, mean_calc[15:0]};
    wire signed [31:0] bias_s = {{16{BIAS[15]}}, BIAS};

    // Итоговый score в масштабе 2^21
    wire signed [31:0] score = (W1 * max_s) + (W2 * mean_s) + (bias_s <<< 15);

    always @(posedge clk) begin
        if (reset) begin
            sample_cnt  <= 7'd0;
            max_acc     <= 16'd0;
            sum_acc     <= 24'd0;
            anomaly     <= 1'b0;
            score_valid <= 1'b0;
        end else begin
            score_valid <= 1'b0;

            if (data_valid) begin
                if (sample_cnt == 7'd99) begin
                    anomaly     <= (score > 0) ? 1'b1 : 1'b0;
                    score_valid <= 1'b1;
                    sample_cnt  <= 7'd0;
                    max_acc     <= 16'd0;
                    sum_acc     <= 24'd0;
                end else begin
                    max_acc    <= next_max;
                    sum_acc    <= next_sum;
                    sample_cnt <= sample_cnt + 7'd1;
                end
            end
        end
    end
endmodule.
