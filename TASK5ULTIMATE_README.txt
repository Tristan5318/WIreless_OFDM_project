TASK5ULTIMATE - HIGH ORDER QAM AND THROUGHPUT FRONTIER

Execution order:

1. tests/test_task5ultimate.m
2. experiments/task5ultimate_1_probe.m
3. experiments/task5ultimate_2_screen.m
4. experiments/task5ultimate_3_refine.m
5. experiments/task5ultimate_4_validate.m
6. experiments/task5ultimate_5_frontier.m

The generalized mapper supports 256-QAM, 1024-QAM
and 4096-QAM with normalized Gray-coded Cartesian symbols.

Legacy modulation orders retain the original implementation.

The previous Task5Plus API is preserved.

All previous physical experiments are preserved.

The new experiments use:

- The same physical geometry.
- The same audio devices.
- The same playback scale of 0.30.
- The same nominal bandwidth of 2000 Hz.
- Conventional LS channel estimation.

The probe intentionally includes potentially failing
high-order modulation configurations.

The mixed modulation allocation uses EVM-based quality
from independent previously recorded calibration data.

Known calibration payloads are used for offline quality
evaluation only. They are not used during normal decoding.

EVM-based quality is not necessarily equivalent to AWGN SNR.

The reference payload is approximately 49152 bits.
Mixed and 1024-QAM profiles may have a slightly different
payload because complete OFDM blocks are required.

A separate experiment evaluates exactly 122880 bits.

Both BER constraints are tested independently:

- Every frame received.
- No detected digital clipping.
- Worst individual trial BER strictly below threshold.

Screening and final validation use different payload seeds.

Three efficiency metrics are retained:

- Nominal spectral efficiency.
- Correct-bit efficiency.
- Correct-bit efficiency including silence padding.

Correct-bit efficiency is not protocol-level goodput.

The overhead required to exchange adaptive bit allocations
and perform calibration is not included.

No result is considered guaranteed outside the measured
physical conditions.

The digital loopback tests must pass before physical tests.