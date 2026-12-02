 module uart_tx (
    input wire clk,
    input wire reset,
    input wire [15:0] data_in, // Число, которое отправляется
    input wire data_valid,     // Сигнал "отправляй"
    output reg tx              // Выход на USB
);
    parameter CLK_FREQ = 27000000; // Частота нашей платы 27 МГц
    parameter BAUD_RATE = 115200;
    localparam BIT_TIMER = CLK_FREQ / BAUD_RATE;

    reg [3:0] bit_idx;
    reg [15:0] timer;
    reg [9:0] shift_reg;
    reg busy;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            tx <= 1'b1;
            busy <= 0;
            bit_idx <= 0;
            timer <= 0;
            shift_reg <= 0;
        end else begin
            if (!busy && data_valid) begin
                // Формирование пакета: START + 8 бит данных + STOP
                // Отправка только младшие 8 бит для простоты
                shift_reg <= {1'b1, data_in[7:0], 1'b0}; 
                busy <= 1'b1;
                bit_idx <= 0;
                timer <= 0;
            end else if (busy) begin
                if (timer == BIT_TIMER - 1) begin
                    timer <= 0;
                    tx <= shift_reg[0];
                    shift_reg <= {1'b1, shift_reg[9:1]};
                    bit_idx <= bit_idx + 1;
                    if (bit_idx == 9) begin
                        busy <= 1'b0;
                    end
                end else begin
                    timer <= timer + 1;
                end
            end
        end
    end
endmodule 
