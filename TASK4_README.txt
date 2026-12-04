TASK 4 - OFDM SPECTRAL EFFICIENCY
================================

The +task4 package extends the existing project.
It does not replace the original transmitter or receiver.

FIRST RUN:

addpath(genpath(pwd))
run('tests/test_task4_algorithms.m')
run('tests/test_task4_integration.m')

Stop if a test fails.

EXPERIMENTS:

run('experiments/task4_2_numerology.m')
run('experiments/task4_3_qam.m')
run('experiments/task4_4_estimation.m')
run('experiments/task4_5_tracking.m')
run('experiments/task4_6_allocation.m')
run('experiments/task4_7_overhead.m')

Optional:
run('experiments/task4_1_cp.m')

All extensions:
run('experiments/task4_run_all_extensions.m')

Start with n_trials=1.
Increase to at least 3 for final measurements.

Results are saved in experiments/results.

EXTENDED API:

p = task4.profile(overrides)
[x,txinfo] = task4.tx(bits,p)
[bits,rxinfo] = task4.rx(x,p)

For real audio, use task4.tx and task4.rx.
Do not call task4.capture, which uses the emulator.

LIMITATIONS:

The predictive tracker assumes common QPSK phase.
It does not compensate intra-symbol ICI.

Adaptive allocation requires independent calibration
and a shared TX/RX bit allocation.

The allocation thresholds are empirical heuristics.

Scalar gain-aware MMSE does not guarantee better
hard-decision BER than ZF.

Repeated training noise estimates assume a static
channel during training.

External SNR is defined at the audio sampling rate.

CorrectBitEta is a diagnostic correct-bit rate,
not CRC/ARQ protocol goodput.

The supplied channel emulator is a black box.
Compatibility with changed frame geometries must
be verified experimentally.

The new MATLAB tests have not yet been executed
on the local project.
