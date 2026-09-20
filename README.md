# LIF Neuron Controller

A hardware **Leaky Integrate-and-Fire (LIF)** spiking neuron with biphasic
stimulation pulse output, written in Verilog and hardened through the
[OpenLane](https://github.com/The-OpenROAD-Project/OpenLane) RTL-to-GDSII
flow as a [Tiny Tapeout](https://tinytapeout.com/) design (`tt_um_lif_neuron`).

The neuron integrates a stimulus current, leaks charge over time, and fires
a spike once its membrane potential crosses a threshold. Each spike triggers
a biphasic (charge-balanced) output pulse, the kind of stimulation waveform
used in neurostimulation applications.

## Architecture

```
tt_um_lif_neuron (Tiny Tapeout top-level wrapper)
└── lif_neuron_system
    ├── lif_param_loader   → serial-loads threshold & leak_rate
    ├── lif_neuron         → membrane integration + spike generation
    └── lif_waveform_gen   → biphasic pulse generation, triggered by spike
```

| File | Module | Description |
|---|---|---|
| [`src/project.v`](src/project.v) | `tt_um_lif_neuron` | Tiny Tapeout wrapper: maps the 8+8 chip I/O pins to the internal signals below. |
| [`src/lif_neuron_system.v`](src/lif_neuron_system.v) | `lif_neuron_system` | Wires the three submodules together. |
| [`src/lif_neuron.v`](src/lif_neuron.v) | `lif_neuron` | LIF core: leaky integration, threshold comparison, 4-cycle refractory period. |
| [`src/lif_param_loader.v`](src/lif_param_loader.v) | `lif_param_loader` | Serial (bit-banged) loader for `threshold` and `leak_rate`. |
| [`src/lif_waveform_gen.v`](src/lif_waveform_gen.v) | `lif_waveform_gen` | Generates the biphasic (positive/gap/negative) output pulse on each spike. |

## Pin mapping

| Chip pin | Direction | Signal | Description |
|---|---|---|---|
| `ui_in[7:0]` | in | `current[7:0]` | Stimulus current, low 8 bits |
| `uio[0]` | in | `load_enable` | Serial parameter-load trigger |
| `uio[1]` | in | `serial_data` | Serial data, MSB first |
| `uio[5:2]` | in | `current[11:8]` | Stimulus current, high 4 bits |
| `uio[6]` | out | `spike_out` | Neuron spike signal |
| `uio[7]` | out | `pulse_pos` | Biphasic pulse, positive phase |
| `uo_out[6:0]` | out | `membrane[6:0]` | Membrane potential, low 7 bits |
| `uo_out[7]` | out | `pulse_neg` | Biphasic pulse, negative phase |

`current` is therefore a 12-bit value split across `ui_in` and `uio`.

## Parameter loading protocol

Before applying a stimulus current, `threshold` (8 bits) and `leak_rate`
(4 bits) must be serially loaded, MSB first, 12 bits total:

1. Raise `load_enable`.
2. On each clock cycle, shift one bit of `serial_data` in (threshold first, then leak_rate).
3. Release `load_enable` after the 12th bit.
4. Wait 1 µs (50 cycles @ 50 MHz) for the values to settle — this happens automatically inside `lif_param_loader`, no external polling needed.
5. Start driving `current`.

Reset defaults (usable immediately after `rst_n`, without loading anything):
`threshold = 50`, `leak_rate = 8`.

## Membrane dynamics

Each clock cycle (when not in refractory):

```
leaked           = membrane * (16 - leak_rate) / 16
next_membrane    = clamp(leaked + current, 0, 255)
```

If `next_membrane >= threshold`, the neuron spikes, the membrane resets to
0, and a 4-cycle refractory period begins during which the membrane is held
at 0 and no new spikes can occur.

## Biphasic pulse timing

At the design clock of 50 MHz (20 ns/cycle):

- Positive phase: `pulse_pos` high for 5 cycles (100 ns)
- Inter-phase gap: both outputs low for 2 cycles (40 ns)
- Negative phase: `pulse_neg` high for 5 cycles (100 ns)

## Physical implementation

Hardened with OpenLane 2 using [`config.json`](config.json):

- Design: `tt_um_lif_neuron`
- Clock: 20 ns period (50 MHz)
- Die area: 160 × 100 µm (Tiny Tapeout tile), `PL_TARGET_DENSITY_PCT = 80`
- CTS enabled, routing up to `met4`

OpenLane run outputs (`runs/`) and layout/diagram screenshots (`figures/`)
are generated artifacts and are not tracked in this repository — regenerate
them locally by running the OpenLane flow against `config.json`.

## License

MIT — see [LICENSE](LICENSE).
