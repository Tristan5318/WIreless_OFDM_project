# Anechoic Chamber Measurements

## Purpose

Characterize the acoustic channel using the existing OFDM system,
rather than maximizing throughput.

The script uses the same transmitted waveform for every condition
to ensure consistent comparisons.

## Quick start

Open MATLAB in the repository root and run:

    addpath(genpath(pwd));
    run('experiments/task5_anechoic_measurements.m');

Enter the speaker and microphone models, then follow the interactive
prompts.

Example:

    Condition name: LOS_050cm
    Distance [m]: 0.5
    Rotation angle [deg]: 0
    Notes: Static LOS reference

Position the equipment and press Enter.

Three recordings are automatically acquired per condition.
Enter an empty condition name to finish the session.

## Default configuration

| Parameter | Value |
|---|---:|
| Modulation | QPSK |
| FFT size | 1024 |
| Cyclic prefix | 64 samples (32 ms) |
| Training blocks | 2 |
| Data blocks | 12 |
| Preamble symbols | 500 |
| Carrier frequency | 8 kHz |
| Bandwidth | 2 kHz |
| Playback scale | 0.30 |
| Repetitions | 3 |
| Channel estimator | LS |
| Equalizer | ZF |

This configuration prioritizes robust reception.

## Changing parameters

Edit the configuration section at the beginning of the MATLAB script.

- cfg.n_trials: number of repetitions.
- cfg.playback_scale: transmitted amplitude scaling.
- cfg.pdp_threshold_dB: significant delay threshold.
- o.N: FFT size.
- o.C: cyclic prefix length.
- o.Nd: number of data blocks.
- o.Nt: number of training blocks.
- o.scheme: modulation (QPSK, 16-QAM, 64-QAM).
- o.preamble_symbols: preamble length.

Save and restart the script after changing these parameters.

Distance, angle and condition labels are entered interactively.
No code modification is needed between measurement conditions.

## Suggested measurements

| Condition | Distance | Angle |
|---|---:|---:|
| LOS reference | 0.5 m | 0 deg |
| Distance sweep | 1 m | 0 deg |
| Distance sweep | 1.5 m | 0 deg |
| Distance sweep | 2 m | 0 deg |
| Directivity | 1 m | 30 deg |
| Directivity | 1 m | 60 deg |
| Directivity | 1 m | 90 deg |
| Repeat reference | 0.5 m | 0 deg |

Optional:

- Introduce a reflecting surface, if permitted.
- Repeat the same setup in a normal room.
- Investigate microphone movement.

Keep hardware, audio gains and waveform configuration unchanged
when comparing physical conditions.

Disable AGC, noise suppression and echo cancellation.
Use comfortable playback levels and document the actual geometry.

## Saved results

All measurements are automatically saved under:

    experiments/results/task5_anechoic_TIMESTAMP/

| File | Content |
|---|---|
| experiment_config.mat | Configuration and reference waveform |
| measurement_state.mat | Measurement state and statistics |
| trials.csv | Individual measurement results |
| summary.csv | Aggregated results by condition |
| comparison.png | Final comparison plots |
| comparison.fig | Editable MATLAB figures |
| captures/ | Raw recordings and channel estimates |
| figures/ | Individual measurement plots |

Raw captures are saved before decoding, allowing offline analysis.

## Metrics

- CFR: channel frequency response.
- CIR: channel impulse response.
- PDP: power delay profile.
- Delay spread: temporal dispersion.
- Relative gain: attenuation relative to the first valid condition.
- Coherence: temporal channel stability.
- Phase drift: common phase evolution.
- BER and EVM: communication quality.
- Sync score: synchronization quality.

In ideal free-field conditions, doubling the distance produces
approximately 6 dB of attenuation.

The measured response includes the loudspeaker, microphone and DSP,
not only acoustic propagation.

Delay resolution is approximately 0.5 ms.
The PDP is aligned to the strongest path, not absolute time of flight.

Known payload symbols are used only for channel characterization,
not ordinary receiver decoding.