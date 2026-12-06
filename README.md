# LIF Neuron Controller

**VLSI Design · Aarhus University · Spring 2026**

A digital Leaky Integrate-and-Fire (LIF) neuron controller implemented in Verilog, exploring the integration of neuron dynamics and spike-triggered stimulation control in a digital hardware architecture.

## System Design

The controller consists of three main modules:

- **Parameter Loader** — programmable firing threshold and leak rate.
- **LIF Neuron** — membrane integration, spike generation, and refractory control.
- **Waveform Generator** — spike-triggered biphasic digital control signals.

## Physical Implementation

The design was taken through a complete RTL-to-GDSII flow using LibreLane and the Sky130 HD standard cell library, including:

- Synthesis, placement, and routing
- Clock tree synthesis
- Multi-corner static timing analysis
- Power and IR drop analysis
- DRC and LVS verification

Post-route analysis identified the clock network as the dominant contributor to estimated power consumption, motivating further investigation into clock activity reduction.

## Project Documentation

The full project report presents the system architecture, implementation process, design results, and analysis.

**[LIF Controller — VLSI Project (PDF)](docs/LIF_Controller_Project.pdf)**

## Tools

Verilog · LibreLane · Sky130 · Yosys · OpenROAD · Magic · Netgen · KLayout
