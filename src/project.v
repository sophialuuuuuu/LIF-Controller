/*
 * LIF Neuron with Biphasic Stimulation Pulse Output
 * Tiny Tapeout wrapper module
 *
 * Pin mapping:
 *
 * ui_in[7:0]   → current[7:0]    輸入：刺激電流低 8-bit
 *
 * uio[0] 輸入  → load_enable     串列載入觸發
 * uio[1] 輸入  → serial_data     串列資料（MSB first）
 * uio[2] 輸入  → current[8]      刺激電流第 9 bit
 * uio[3] 輸入  → current[9]      刺激電流第 10 bit
 * uio[4] 輸入  → current[10]     刺激電流第 11 bit
 * uio[5] 輸入  → current[11]     刺激電流第 12 bit（最高位）
 * uio[6] 輸出  → spike_out       神經元 spike 信號
 * uio[7] 輸出  → pulse_pos       Biphasic pulse 正相
 *
 * uo_out[6:0]  → membrane[6:0]   膜電位低 7-bit（7-bit 精度）
 * uo_out[7]    → pulse_neg       Biphasic pulse 負相
 *
 * 注意：params_ready 和 waveform_busy 不對外輸出
 *       參數載入後系統內部自動等待，外部送完 12 bits 後等 1us 即可
 */
`default_nettype none

module tt_um_lif_neuron (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    // 組合 12-bit current
    // 低 8-bit 來自 ui_in，高 4-bit 來自 uio[5:2]
    wire [11:0] current = {uio_in[5:2], ui_in[7:0]};

    // 串列參數載入控制線
    wire load_enable = uio_in[0];
    wire serial_data = uio_in[1];

    // 內部信號
    wire [7:0] membrane_out;
    wire       spike_out;
    wire       pulse_pos;
    wire       pulse_neg;

    // 系統模組
    lif_neuron_system system (
        .clk         (clk),
        .reset_n     (rst_n),
        .enable      (ena),
        .current     (current),
        .serial_data (serial_data),
        .load_enable (load_enable),
        .membrane_out(membrane_out),
        .spike_out   (spike_out),
        .pulse_pos   (pulse_pos),
        .pulse_neg   (pulse_neg)
    );

    // 輸出接線
    // uo_out[6:0] = membrane 低 7-bit，uo_out[7] = pulse_neg
    assign uo_out[6:0] = membrane_out[6:0];
    assign uo_out[7]   = pulse_neg;

    // uio 輸出
    assign uio_out[5:0] = 6'b0;      // uio[5:0] 設為輸入，out 值無意義但需要接線
    assign uio_out[6]   = spike_out;
    assign uio_out[7]   = pulse_pos;

    // uio 方向：0~5 輸入，6~7 輸出
    assign uio_oe[5:0] = 6'b0;  // 輸入
    assign uio_oe[6]   = 1'b1;       // spike_out 輸出
    assign uio_oe[7]   = 1'b1;       // pulse_pos 輸出

    // 消除未使用輸入的警告
    wire _unused = &{uio_in[7:6], 1'b0};

endmodule
