`timescale 1ns / 1ps
// LIF Neuron System
// Connects: lif_param_loader → lif_neuron → lif_waveform_gen
// params_ready 和 waveform_busy 為內部信號，不對外輸出
// 外部使用方式：送完 12 bits 後等待 1us 即可開始送 current
module lif_neuron_system (
    input  wire        clk,
    input  wire        reset_n,
    input  wire        enable,
    input  wire [11:0] current,        // 刺激電流（12-bit）
    input  wire        serial_data,    // 串列參數資料
    input  wire        load_enable,    // 串列載入觸發
    output wire [7:0]  membrane_out,   // 膜電位
    output wire        spike_out,      // Spike 信號
    output wire        pulse_pos,      // Biphasic pulse 正相
    output wire        pulse_neg       // Biphasic pulse 負相
);

    // 內部參數線
    wire [7:0] threshold;
    wire [3:0] leak_rate;
    wire       params_ready;           // 內部使用，不對外

    // 參數載入器
    lif_param_loader loader (
        .clk         (clk),
        .reset_n     (reset_n),
        .enable      (enable),
        .serial_data (serial_data),
        .load_enable (load_enable),
        .threshold   (threshold),
        .leak_rate   (leak_rate),
        .params_ready(params_ready)
    );

    // LIF 神經元核心
    // enable & params_ready：參數還沒載入完成時神經元不動作
    lif_neuron neuron (
        .clk      (clk),
        .reset_n  (reset_n),
        .enable   (enable & params_ready),
        .current  (current),
        .threshold(threshold),
        .leak_rate(leak_rate),
        .membrane (membrane_out),
        .spike    (spike_out)
    );

    // Biphasic 波形產生器
    // waveform_busy 為內部信號，不對外輸出
    lif_waveform_gen waveform (
        .clk          (clk),
        .reset_n      (reset_n),
        .enable       (enable & params_ready),
        .spike        (spike_out),
        .pulse_out    (pulse_pos),
        .pulse_neg_out(pulse_neg),
        .busy         ()              // 不接，內部消化
    );

endmodule
