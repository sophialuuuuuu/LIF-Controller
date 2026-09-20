`timescale 1ns / 1ps
// LIF Parameter Loader
// 串列載入 2 個參數：
//   - threshold  : 8-bit（先載入）
//   - leak_rate  : 4-bit（後載入）
// 總共 12 bits，MSB first
//
// 使用方式：
//   1. 拉高 load_enable
//   2. 在每個 clock cycle 的 serial_data 送入 1 bit（MSB first）
//   3. 送完 12 bits 後放開 load_enable
//   4. 等待 1us（50 cycles @ 50MHz）後 params_ready 自動拉高
//   5. 此後可以開始送 current
//
// 固定等待計時器：載入完成後等 50 cycles 才 assert params_ready
// 這段時間確保參數穩定，不需要外部監看 params_ready 信號
module lif_param_loader (
    input  wire       clk,
    input  wire       reset_n,
    input  wire       enable,
    input  wire       serial_data,
    input  wire       load_enable,
    output reg [7:0]  threshold,
    output reg [3:0]  leak_rate,
    output reg        params_ready
);

    // FSM 狀態
    localparam IDLE        = 3'd0;
    localparam LOAD_THRESH = 3'd1;
    localparam LOAD_LEAK   = 3'd2;
    localparam WAIT        = 3'd3;   // 固定等待 50 cycles
    localparam READY       = 3'd4;

    // 預設參數（reset 後立即可用）
    localparam [7:0] DEFAULT_THRESHOLD = 8'd50;
    localparam [3:0] DEFAULT_LEAK      = 4'd8;

    // 等待週期數：50 cycles = 1us @ 50MHz
    localparam [5:0] WAIT_CYCLES = 6'd50;

    reg [2:0]  state;
    reg [7:0]  shift_reg;
    reg [3:0]  bit_count;
    reg        load_enable_prev;
    reg [5:0]  wait_counter;         // 計時器，6-bit 可數到 63

    wire load_rising = load_enable & ~load_enable_prev;

    always @(posedge clk) begin
        if (!reset_n) begin
            state            <= IDLE;
            shift_reg        <= 8'd0;
            bit_count        <= 4'd0;
            load_enable_prev <= 1'b0;
            wait_counter     <= 6'd0;
            threshold        <= DEFAULT_THRESHOLD;
            leak_rate        <= DEFAULT_LEAK;
            params_ready     <= 1'b1;   // 預設參數在 reset 後立即有效
        end else if (enable) begin
            load_enable_prev <= load_enable;

            case (state)
                IDLE: begin
                    if (load_rising) begin
                        state        <= LOAD_THRESH;
                        bit_count    <= 4'd0;
                        shift_reg    <= 8'd0;
                        params_ready <= 1'b0;   // 載入期間暫停神經元
                    end
                end

                // 載入 threshold：8 bits MSB first
                LOAD_THRESH: begin
                    if (load_enable) begin
                        shift_reg <= {shift_reg[6:0], serial_data};
                        bit_count <= bit_count + 4'd1;

                        if (bit_count == 4'd7) begin
                            threshold <= {shift_reg[6:0], serial_data};
                            state     <= LOAD_LEAK;
                            bit_count <= 4'd0;
                            shift_reg <= 8'd0;
                        end
                    end
                end

                // 載入 leak_rate：4 bits MSB first
                LOAD_LEAK: begin
                    if (load_enable) begin
                        shift_reg <= {shift_reg[6:0], serial_data};
                        bit_count <= bit_count + 4'd1;

                        if (bit_count == 4'd3) begin
                            leak_rate    <= {shift_reg[2:0], serial_data};
                            state        <= WAIT;
                            wait_counter <= 6'd0;   // 開始計時
                        end
                    end
                end

                // 固定等待 50 cycles，讓參數穩定
                WAIT: begin
                    if (wait_counter >= WAIT_CYCLES - 1) begin
                        state        <= READY;
                        params_ready <= 1'b1;   // 等待結束，放行神經元
                    end else begin
                        wait_counter <= wait_counter + 6'd1;
                    end
                end

                READY: begin
                    // 若再次拉高 load_enable，重新開始載入
                    if (load_rising) begin
                        state        <= LOAD_THRESH;
                        bit_count    <= 4'd0;
                        shift_reg    <= 8'd0;
                        params_ready <= 1'b0;
                    end else if (!load_enable) begin
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
