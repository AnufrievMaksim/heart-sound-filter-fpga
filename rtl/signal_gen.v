module signal_gen (
    input wire clk,
    input wire reset,
    output reg signed [15:0] signal_out,
    output reg signal_valid
);
    // 27 МГц / 3375 = 8000 Гц (частота дискретизации FS = 8000, как в Python)
    reg [11:0] div_cnt;
    reg [12:0] beat_cnt; // Счетчик периода 0.8 сек (6400 отсчетов при 8 кГц)
    reg [2:0] noise_cnt;

    // Высокочастотный шум (~1333 Гц), который подавит FIR-фильтр (срез 150 Гц)
    wire signed [15:0] hf_noise = (noise_cnt < 3'd3) ? 16'sd8000 : -16'sd8000;

    // Два тона сердца: 0..0.1 сек (0..800) и 0.25..0.35 сек (2000..2800)
    wire in_pulse1 = (beat_cnt < 13'd800);
    wire in_pulse2 = (beat_cnt >= 13'd2000) && (beat_cnt < 13'd2800);

    // Несущая частота удара сердца (~31.25 Гц, лежит внутри полосы пропускания фильтра)
    wire signed [15:0] pulse_wave = beat_cnt[7] ? 16'sd20000 : -16'sd20000;

    // Чистый сигнал сердца
    wire signed [15:0] heart_sig = in_pulse1 ? pulse_wave :
                                   in_pulse2 ? (pulse_wave >>> 1) : 16'sd0;

    always @(posedge clk) begin
        if (reset) begin
            div_cnt      <= 12'd0;
            beat_cnt     <= 13'd0;
            noise_cnt    <= 3'd0;
            signal_out   <= 16'sd0;
            signal_valid <= 1'b0;
        end else begin
            if (div_cnt == 12'd3374) begin
                div_cnt      <= 12'd0;
                signal_out   <= heart_sig + hf_noise;
                signal_valid <= 1'b1;

                noise_cnt <= (noise_cnt == 3'd5) ? 3'd0 : noise_cnt + 3'd1;
                beat_cnt  <= (beat_cnt == 13'd6399) ? 13'd0 : beat_cnt + 13'd1;
            end else begin
                div_cnt      <= div_cnt + 12'd1;
                signal_valid <= 1'b0;
            end
        end
    end
endmodule
