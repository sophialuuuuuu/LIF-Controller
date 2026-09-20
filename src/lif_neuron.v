`timescale 1ns / 1ps
// LIF Neuron Core
// Based on lif.v with:
//   - External threshold and leak_rate from parameter loader
//   - Fixed 4-cycle refractory period
//   - Removed adaptive threshold (handled externally)
module lif_neuron (
    input  wire        clk,
    input  wire        reset_n,
    input  wire        enable,
    input  wire [11:0] current,       // Stimulus input (12-bit)
    input  wire [7:0]  threshold,     // Spike threshold from parameter loader
    input  wire [3:0]  leak_rate,     // Leak rate from parameter loader (0-15)
    output reg  [7:0]  membrane,      // Membrane potential output
    output reg         spike          // Spike output (1 cycle pulse)
);

    // Refractory counter
    reg [2:0] refractory_cnt;         // Counts down from 4 after spike
    wire      in_refractory = (refractory_cnt > 3'd0);

    // Leak: membrane * (16 - leak_rate) / 16
    // leak_rate=0  → no leak (keep 16/16 = 100%)
    // leak_rate=8  → medium leak (keep 8/16 = 50%)
    // leak_rate=15 → fast leak (keep 1/16 = 6.25%)
    wire [11:0] leaked = ({4'b0, membrane} * (16 - leak_rate)) >> 4;

    // Integration: leaked membrane + input current, clamped to 8-bit
    wire [11:0] integrated = leaked + current;
    wire [7:0]  next_membrane = (integrated > 12'hFF) ? 8'hFF : integrated[7:0];

    always @(posedge clk) begin
        if (!reset_n) begin
            membrane       <= 8'd0;
            spike          <= 1'b0;
            refractory_cnt <= 3'd0;
        end else if (enable) begin

            if (in_refractory) begin
                // During refractory: hold membrane at 0, no spike
                membrane       <= 8'd0;
                spike          <= 1'b0;
                refractory_cnt <= refractory_cnt - 3'd1;

            end else if (next_membrane >= threshold) begin
                // Spike detected
                membrane       <= 8'd0;           // Reset membrane
                spike          <= 1'b1;
                refractory_cnt <= 3'd4;            // Start 4-cycle refractory

            end else begin
                // Normal integration
                membrane       <= next_membrane;
                spike          <= 1'b0;
                refractory_cnt <= 3'd0;
            end

        end else begin
            spike <= 1'b0;
        end
    end

endmodule
