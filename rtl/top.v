module top (
    input wire clk,          // Пин 4 (27 МГц)
    input wire reset,        // Пин 88 (кнопка S1)
    output wire anomaly_led, // Пин 15 (светодиод LED0)
    output wire uart_tx_out  // Пин 69 (USB-UART TX)
);
    // Отключение сброса по кнопке, чтобы исключить случайное зависание
    wire sys_reset = 1'b0;

    wire signed [15:0] raw_signal;
    wire raw_valid;

    wire signed [15:0] filt_signal;
    wire filt_valid;

    wire anomaly_flag;
    wire anomaly_valid;

    // 1. Генератор сигнала
    signal_gen gen (
        .clk(clk),
        .reset(sys_reset),
        .signal_out(raw_signal),
        .signal_valid(raw_valid)
    );

    // 2. КИХ-фильтр
    fir_filter fir (
        .clk(clk),
        .reset(sys_reset),
        .data_in(raw_signal),
        .data_valid(raw_valid),
        .data_out(filt_signal),
        .data_out_valid(filt_valid)
    );

    // 3. ML-нейрон
    ml_neuron ml (
        .clk(clk),
        .reset(sys_reset),
        .filtered_data(filt_signal),
        .data_valid(filt_valid),
        .anomaly(anomaly_flag),
        .score_valid(anomaly_valid)
    );

    // Светодиод: инвертирование anomaly_flag
    assign anomaly_led = ~anomaly_flag;

    // Отправка в UART: если пришло решение нейрона - отправка '0' или '1'
    wire [7:0] ascii_char = anomaly_flag ? 8'h31 : 8'h30;

    uart_tx uart (
        .clk(clk),
        .reset(sys_reset),
        .data_in({8'd0, ascii_char}),
        .data_valid(anomaly_valid),
        .tx(uart_tx_out)
    );
endmodule
