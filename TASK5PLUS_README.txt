TASK 5 PLUS - PHYSICAL THROUGHPUT OPTIMIZATION

Run in this order:

1. tests/test_task5plus.m
2. experiments/task5plus_1_probe.m
3. experiments/task5plus_2_screen.m
4. experiments/task5plus_3_validate.m

Do not change the physical geometry or audio gain between
the reference measurements and these experiments.

The 256-QAM extension uses normalized Gray-coded square QAM.

Existing modulation orders retain their original implementation.

The new profile builder is task5plus.make.
It constructs the OFDM geometry using task4.profile and installs
the extended modulation allocation afterwards.

The original task4.profile modulation parser is not replaced.

The calibration uses previously recorded training symbols.
No transmitted payload is used for subcarrier ranking.

The ranking is based on channel magnitude.
It is not a per-subcarrier noise variance estimate.

Uniform profiles use 49152 information bits.
Mixed profiles use the closest integer number of OFDM blocks.
Their actual payload is recorded in candidate_design.csv.

Both BER targets are evaluated independently:

- All frames received
- No digital clipping detected
- Worst individual trial BER strictly below threshold

Screening uses 2 trials per configuration.
Independent validation uses 5 new trials per selected profile.

Nominal efficiency excludes silence padding.
Correct-bit efficiency is not protocol-level goodput.

The mixed modulation allocation is known to both transmitter
and receiver. Calibration and allocation signalling overhead
are not included in nominal efficiency.

All physical experiments create separate result directories.

The original validated experiment is preserved.