# Agent Instructions - Acoustic OFDM Project

## Required reading

Before modifying this repository, read:

- PROJECT_HANDOVER.md
- RESULTS_MANIFEST.md
- TASK4_README.txt, if present.
- TASK5ULTIMATE_README.txt, if present.

PROJECT_HANDOVER.md contains the complete technical and experimental
history of the project.

RESULTS_MANIFEST.md contains an automatically generated inventory
of the files actually present in the repository.

The MATLAB source code and original experiment states are authoritative
if discrepancies exist.

## Project context

Course: Wireless Receivers: Algorithms and Architectures, EPFL.

This repository contains a functional MATLAB acoustic OFDM system.

Mandatory Tasks 1-5 have been substantially completed.

Extensive optional throughput optimization has also been performed.

Do not restart the implementation from scratch.

## Current experimental stopping point

Latest physical refinement:

    experiments/results/task5_ultimate_refine_20261201_000351_125/

Latest receiver diagnostic:

    experiments/results/task5_receiver_diagnostic_20261201_001526/

Best screening candidate satisfying BER < 10% in every trial:

    REF10_LONG_H640

Configuration:

- FFT size: 1024.
- CP: 24 baseband samples.
- Training blocks: 1.
- Preamble symbols: 64.
- Data blocks: 13.
- 256-QAM carriers: 384.
- 1024-QAM carriers: 640.
- Payload: 123136 bits.
- Frame duration: 7.440 seconds.

Results:

- Nominal efficiency: 8.275269 bit/s/Hz.
- Mean BER: 8.4384%.
- Worst trial BER: 8.6457%.
- Correct-bit efficiency: 7.577 bit/s/Hz.
- Correct-bit efficiency including padding: 5.9717 bit/s/Hz.
- All three physical trials received.
- No detected digital clipping.

Independent final validation is pending.

Physical transmission above 10 bit/s/Hz has been demonstrated,
but not while satisfying BER < 10%.

The 10 bit/s/Hz objective is self-imposed, not an official requirement.

## Independently validated reference results

| Profile | Efficiency | Mean BER | Worst BER |
|---|---:|---:|---:|
| Original QPSK | 1.272113 | 0% | 0% |
| Matched QPSK baseline | 1.269684 | 0% | 0% |
| 16-QAM LS | 3.579898 | 0.018311% | 0.030518% |
| 64-QAM LS | 5.205677 | 0.71126% | 0.82601% |

Efficiencies are in bit/s/Hz.

These results are limited to their respective measurement campaigns.

Later measurements showed reduced BER margin for 64-QAM.

## Engineering rules

1. Inspect existing code before creating replacements.
2. Preserve backward compatibility.
3. Keep the original transmitter and receiver operational.
4. Prefer separate packages or optional configuration fields.
5. Never delete historical experimental results.
6. Never overwrite raw physical recordings.
7. Run digital tests after modifying mapping or receiver algorithms.
8. Prefer offline replay when comparing receiver algorithms.
9. Do not automatically start physical audio playback.
10. Separate calibration, screening and independent validation.
11. Preserve natural FFT indexing and constellation conventions.
12. Do not hide failed trials.
13. Do not silently relax acceptance criteria.
14. Do not hard-code developer-specific absolute paths.
15. Do not fabricate numerical results.

## Main MATLAB packages

- +task4: Flexible OFDM transceiver and simulation framework.
- +task5: Physical acoustic experiments.
- +task5plus: Higher-order QAM and physical optimization.
- +task5ultimate: Generalized QAM up to 4096 and adaptive optimization.

Inspect the current implementation before changing any API.

## Receiver interface

Preserve:

    [bits_hat, rd] = task4.rx(x, p);

Physical raw captures can be replayed offline.

Typical capture fields:

    d.x
    d.a.p
    d.td.A_data

Example:

    d = load(capture_path);
    p = d.a.p;
    [bits_hat, rd] = task4.rx(d.x, p);

Use transmitted reference data only for evaluation.

## Ground-truth restrictions

A deployable receiver may use:

- Known preamble.
- Known training.
- Known pilots.
- Received waveform.
- Configured modulation allocation.
- Its own symbol decisions.

A deployable receiver must not use:

- True unknown payload bits.
- True unknown transmitted constellation symbols.
- BER against the true payload to select decoding decisions.

Ground truth is allowed only for evaluation and explicitly
labeled data-aided diagnostics.

The latest receiver diagnostic is NOT a deployable receiver.

## Qualification criteria

Pass1:

- Every frame received.
- No detected digital clipping.
- Worst individual BER strictly below 1%.

Pass10:

- Every frame received.
- No detected digital clipping.
- Worst individual BER strictly below 10%.

Check historical criteria before comparing results.

Mean BER alone is insufficient for qualification.

Frame detection does not imply error-free communication.

## Efficiency metrics

Distinguish:

- Nominal spectral efficiency.
- Correct-bit spectral efficiency.
- Correct-bit spectral efficiency including playback padding.
- Actual application-level goodput.

Correct-bit efficiency is not protocol-level goodput.

The current implementation does not include a complete
CRC/FEC/ARQ protocol.

Adaptive allocation signaling overhead is not included.

## Important experimental findings

- Original physical QPSK: zero observed bit errors over five trials.
- The physical channel is static in the reference geometry.
- Significant measured delay span: approximately 3-3.5 ms.
- Initial physical failure was consistent with audio suppression.
- Conventional LS outperformed tested delay-domain LS estimators
  on real acoustic captures.
- Protected adaptive bit loading improved BER at equal efficiency.
- Long payloads amortize preamble, training and padding overhead.
- Higher-order QAM is limited by residual symbol distortion.
- Offline data-aided channel estimation improved BER in all
  21 evaluated recordings.

## Latest diagnostic interpretation

Potential improvements indicated by data-aided analysis:

- 5.6698 bit/s/Hz with diagnostic BER below 1%.
- 8.8837 bit/s/Hz with diagnostic BER below 10%.

These are not validated receiver results.

No deployable decision-directed receiver has been implemented
following this diagnostic.

## MATLAB initialization

From the repository root:

    addpath(genpath(pwd));
    clear functions;
    rehash;

Run digital regression tests:

    run('tests/test_task5ultimate.m')

Expected final message:

    ALL TASK5ULTIMATE TESTS PASSED

No physical audio is played by this test.

## Recover the latest candidate

    [d, folder] = task5ultimate.latest('refine');
    a = task5ultimate.pick(d.P,'REF10_LONG_H640');
    disp(a);
    disp(a.p);

Use the exact timestamped result directory for reproducibility.

## Important datasets

Preserve:

- Raw physical captures.
- Joint optimization states.
- Calibration states.
- Stage states.
- Individual trial CSV files.
- Aggregated summary CSV files.
- Candidate design CSV files.
- Diagnostic results.
- Relevant figures.

Some calibration scripts depend directly on earlier captures.

Do not exclude every MAT file without providing an alternative
shared data location.

## Possible continuation directions

These are proposed future work, not completed functionality:

1. Independent final validation of throughput candidates.
2. Decision-directed channel estimation using offline captures.
3. Multiple training-block optimization.
4. Adaptive power loading.
5. Transmit power and PAPR investigation.
6. Controlled microphone movement.
7. Creative physical channel measurements.
8. Image transmission.
9. Final report and presentation.

Do not automatically undertake all these tasks.

Follow the current user objective.

## Documentation

Update PROJECT_HANDOVER.md when new results are obtained.

Always distinguish:

- Simulation.
- Digital loopback.
- Physical screening.
- Independent physical validation.
- Non-deployable diagnostics.

Regenerate RESULTS_MANIFEST.md after adding substantial datasets.

Preserve original experimental evidence.