`timescale 1ns / 1ps
// Biphasic Pulse Waveform Generator
// Triggered by spike input, generates:
//   Phase 1 (positive): pulse_out = 1 for PHASE_WIDTH cycles
//   Inter-phase gap:    pulse_out = 0 for GAP_WIDTH cycles
//   Phase 2 (negative): pulse_out = 0, pulse_neg = 1 for PHASE_WIDTH cycles
//   Idle:               both outputs = 0
//
// pulse_out     = positive phase
// pulse_neg_out = negative phase
// busy          = high during entire biphasic sequence
module lif_waveform_gen (
    input  wire       clk,
    input  wire       reset_n,
    input  wire       enable,
    input  wire       spike,           // Trigger from LIF neuron
    output reg        pulse_out,       // Positive phase output
    output reg        pulse_neg_out,   // Negative phase output
    output reg        busy             // High during pulse sequence
);

    // Pulse timing parameters (in clock cycles)
    // At 50MHz: 1 cycle = 20ns
    // PHASE_WIDTH = 5 → 100ns per phase (typical for neural stimulation)
    // GAP_WIDTH   = 2 → 40ns inter-phase gap
    localparam [3:0] PHASE_WIDTH = 4'd5;
    localparam [2:0] GAP_WIDTH   = 3'd2;

    // FSM states
    localparam IDLE      = 3'd0;
    localparam POS_PHASE = 3'd1;   // Positive phase
    localparam GAP       = 3'd2;   // Inter-phase gap
    localparam NEG_PHASE = 3'd3;   // Negative phase
    localparam DONE      = 3'd4;   // 1-cycle cleanup

    reg [2:0] state;
    reg [3:0] counter;             // Phase duration counter

    always @(posedge clk) begin
        if (!reset_n) begin
            state        <= IDLE;
            counter      <= 4'd0;
            pulse_out    <= 1'b0;
            pulse_neg_out <= 1'b0;
            busy         <= 1'b0;
        end else if (enable) begin
            case (state)
                IDLE: begin
                    pulse_out     <= 1'b0;
                    pulse_neg_out <= 1'b0;
                    busy          <= 1'b0;
                    if (spike) begin
                        state   <= POS_PHASE;
                        counter <= 4'd0;
                        busy    <= 1'b1;
                    end
                end

                // Positive phase: pulse_out high
                POS_PHASE: begin
                    pulse_out     <= 1'b1;
                    pulse_neg_out <= 1'b0;
                    if (counter >= PHASE_WIDTH - 1) begin
                        state   <= GAP;
                        counter <= 4'd0;
                    end else begin
                        counter <= counter + 4'd1;
                    end
                end

                // Inter-phase gap: both low
                GAP: begin
                    pulse_out     <= 1'b0;
                    pulse_neg_out <= 1'b0;
                    if (counter >= GAP_WIDTH - 1) begin
                        state   <= NEG_PHASE;
                        counter <= 4'd0;
                    end else begin
                        counter <= counter + 4'd1;
                    end
                end

                // Negative phase: pulse_neg_out high
                NEG_PHASE: begin
                    pulse_out     <= 1'b0;
                    pulse_neg_out <= 1'b1;
                    if (counter >= PHASE_WIDTH - 1) begin
                        state   <= DONE;
                        counter <= 4'd0;
                    end else begin
                        counter <= counter + 4'd1;
                    end
                end

                // Cleanup cycle
                DONE: begin
                    pulse_out     <= 1'b0;
                    pulse_neg_out <= 1'b0;
                    busy          <= 1'b0;
                    state         <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
