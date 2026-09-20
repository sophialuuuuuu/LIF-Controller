`timescale 1ns / 1ps
// LIF Neuron System
// Connects: lif_param_loader → lif_neuron → lif_waveform_gen
// params_ready and waveform_busy are internal-only signals, not exposed on any pin.
// External usage: after shifting in the 12 bits, wait 1us before driving current.
module lif_neuron_system (
    input  wire        clk,
    input  wire        reset_n,
    input  wire        enable,
    input  wire [11:0] current,        // Stimulus current (12-bit)
    input  wire        serial_data,    // Serial parameter data
    input  wire        load_enable,    // Serial load trigger
    output wire [7:0]  membrane_out,   // Membrane potential
    output wire        spike_out,      // Spike signal
    output wire        pulse_pos,      // Biphasic pulse, positive phase
    output wire        pulse_neg       // Biphasic pulse, negative phase
);

    // Internal parameter lines
    wire [7:0] threshold;
    wire [3:0] leak_rate;
    wire       params_ready;           // Internal use only, not exposed

    // Parameter loader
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

    // LIF neuron core
    // enable & params_ready: neuron stays idle until parameters have loaded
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

    // Biphasic waveform generator
    // waveform_busy is internal-only, not exposed on any pin
    lif_waveform_gen waveform (
        .clk          (clk),
        .reset_n      (reset_n),
        .enable       (enable & params_ready),
        .spike        (spike_out),
        .pulse_out    (pulse_pos),
        .pulse_neg_out(pulse_neg),
        .busy         ()              // unconnected, internal use only
    );

endmodule
