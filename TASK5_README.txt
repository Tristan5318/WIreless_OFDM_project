TASK 5 - REAL ACOUSTIC OFDM CHANNEL
=================================

The +task5 package reuses the existing OFDM system
and the validated Task 4 algorithms.

No existing project files are replaced.

FIRST RUN (NO PHYSICAL AUDIO):

addpath(genpath(pwd))

run('tests/test_task5.m')

run('experiments/task5_1_audio_setup.m')

Both commands are silent: no acoustic transmission.

NEXT:

Edit +task5/settings.m to configure the physical setup.

Use low speaker volume initially.
Select the correct microphone and speaker.
Avoid headphones.
Disable automatic gain control and enhancements when possible.

Run:

run('experiments/task5_2_baseline.m')

Inspect synchronization, clipping, BER and EVM.
Do not proceed to comparison until the baseline setup is usable.

Then:

run('experiments/task5_3_channel_characterization.m')

run('experiments/task5_4_profile_comparison.m')

Optional:

run('experiments/task5_5_robustness.m')

run('experiments/task5_6_real_optimization.m')

All physical capture files are saved before decoding.

RESULTS:

experiments/results/task5_*/

Each experiment folder contains:
- experiment_config.mat
- trials.csv
- trials.mat
- summary.csv
- summary.mat
- captures/*.mat
- comparison.fig
- comparison.png

The captures contain the waveform, recorded samples,
known payload, profile and hardware settings.

METHODOLOGY:

A0 reproduces the original physical configuration.

A/B/C/D carry equal payload lengths.

The playback scale, system volume, audio devices,
distance and orientation must remain fixed during
a comparison.

The real channel is not necessarily stationary.
Independent payload seeds do not imply independent
physical channel realizations.

A profile qualifies if all trials are decoded,
all individual BER values are below 1 percent,
and no digital input clipping is detected.

Nominal spectral efficiency excludes silence padding.

Correct-bit efficiency includes decoded bit errors
and synchronization failures, but is not CRC/ARQ
protocol goodput.

CorrectBitEtaWithPadding additionally includes
the transmitted silence padding.

The background RMS is an approximate noise observation,
not a calibrated SNR or sound pressure measurement.

Delay-domain channel estimates describe the effective
channel, including analog filters and synchronization.

The -25 dB delay span is a diagnostic heuristic,
not a guaranteed minimum cyclic prefix.

The actual acoustic channel must be characterized
before drawing general conclusions.

No physical audio tests have been performed by
the author of this installer.
