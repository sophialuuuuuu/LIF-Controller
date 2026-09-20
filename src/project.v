/*
 * LIF Neuron with Biphasic Stimulation Pulse Output
 * Tiny Tapeout wrapper module
 *
 * Pin mapping:
 *
 * ui_in[7:0]   → current[7:0]    Input: stimulus current, low 8 bits
 *
 * uio[0] in    → load_enable     Serial parameter-load trigger
 * uio[1] in    → serial_data     Serial data (MSB first)
 * uio[2] in    → current[8]      Stimulus current, bit 9
 * uio[3] in    → current[9]      Stimulus current, bit 10
 * uio[4] in    → current[10]     Stimulus current, bit 11
 * uio[5] in    → current[11]     Stimulus current, bit 12 (MSB)
 * uio[6] out   → spike_out       Neuron spike signal
 * uio[7] out   → pulse_pos       Biphasic pulse, positive phase
 *
 * uo_out[6:0]  → membrane[6:0]   Membrane potential, low 7 bits (7-bit precision)
 * uo_out[7]    → pulse_neg       Biphasic pulse, negative phase
 *
 * Note: params_ready and waveform_busy are internal-only signals, not
 *       exposed on any pin. The system waits automatically after a
 *       parameter load; externally you just need to wait 1us after
 *       shifting in the 12 bits before applying a stimulus current.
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

    // Assemble the 12-bit current
    // Low 8 bits from ui_in, high 4 bits from uio[5:2]
    wire [11:0] current = {uio_in[5:2], ui_in[7:0]};

    // Serial parameter-load control lines
    wire load_enable = uio_in[0];
    wire serial_data = uio_in[1];

    // Internal signals
    wire [7:0] membrane_out;
    wire       spike_out;
    wire       pulse_pos;
    wire       pulse_neg;

    // System module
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

    // Output wiring
    // uo_out[6:0] = membrane low 7 bits, uo_out[7] = pulse_neg
    assign uo_out[6:0] = membrane_out[6:0];
    assign uo_out[7]   = pulse_neg;

    // uio outputs
    assign uio_out[5:0] = 6'b0;      // uio[5:0] are inputs; output value doesn't matter but must be driven
    assign uio_out[6]   = spike_out;
    assign uio_out[7]   = pulse_pos;

    // uio direction: 0-5 input, 6-7 output
    assign uio_oe[5:0] = 6'b0;  // input
    assign uio_oe[6]   = 1'b1;       // spike_out output
    assign uio_oe[7]   = 1'b1;       // pulse_pos output

    // Silence unused-input warnings
    wire _unused = &{uio_in[7:6], 1'b0};

endmodule
