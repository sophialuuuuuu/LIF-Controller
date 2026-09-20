`timescale 1ns / 1ps
// LIF Parameter Loader
// Serially loads 2 parameters:
//   - threshold  : 8-bit (loaded first)
//   - leak_rate  : 4-bit (loaded second)
// 12 bits total, MSB first
//
// Usage:
//   1. Raise load_enable
//   2. Shift in 1 bit of serial_data per clock cycle (MSB first)
//   3. Release load_enable after the 12th bit
//   4. Wait 1us (50 cycles @ 50MHz); params_ready then asserts automatically
//   5. Stimulus current can now be applied
//
// Fixed settling timer: after loading completes, wait 50 cycles before
// asserting params_ready. This lets the parameters settle without the
// external side needing to poll params_ready.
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

    // FSM states
    localparam IDLE        = 3'd0;
    localparam LOAD_THRESH = 3'd1;
    localparam LOAD_LEAK   = 3'd2;
    localparam WAIT        = 3'd3;   // Fixed 50-cycle wait
    localparam READY       = 3'd4;

    // Default parameters (usable immediately after reset)
    localparam [7:0] DEFAULT_THRESHOLD = 8'd50;
    localparam [3:0] DEFAULT_LEAK      = 4'd8;

    // Number of wait cycles: 50 cycles = 1us @ 50MHz
    localparam [5:0] WAIT_CYCLES = 6'd50;

    reg [2:0]  state;
    reg [7:0]  shift_reg;
    reg [3:0]  bit_count;
    reg        load_enable_prev;
    reg [5:0]  wait_counter;         // Counter, 6-bit counts up to 63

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
            params_ready     <= 1'b1;   // Default parameters are valid immediately after reset
        end else if (enable) begin
            load_enable_prev <= load_enable;

            case (state)
                IDLE: begin
                    if (load_rising) begin
                        state        <= LOAD_THRESH;
                        bit_count    <= 4'd0;
                        shift_reg    <= 8'd0;
                        params_ready <= 1'b0;   // Pause the neuron while loading
                    end
                end

                // Load threshold: 8 bits MSB first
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

                // Load leak_rate: 4 bits MSB first
                LOAD_LEAK: begin
                    if (load_enable) begin
                        shift_reg <= {shift_reg[6:0], serial_data};
                        bit_count <= bit_count + 4'd1;

                        if (bit_count == 4'd3) begin
                            leak_rate    <= {shift_reg[2:0], serial_data};
                            state        <= WAIT;
                            wait_counter <= 6'd0;   // Start the timer
                        end
                    end
                end

                // Fixed 50-cycle wait to let the parameters settle
                WAIT: begin
                    if (wait_counter >= WAIT_CYCLES - 1) begin
                        state        <= READY;
                        params_ready <= 1'b1;   // Wait finished, unblock the neuron
                    end else begin
                        wait_counter <= wait_counter + 6'd1;
                    end
                end

                READY: begin
                    // If load_enable is raised again, restart loading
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
