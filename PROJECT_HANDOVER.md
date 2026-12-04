
cd "<repository-root>"

& {
    $ErrorActionPreference = 'Stop'
    $root = (Get-Location).Path
    $utf8 = New-Object System.Text.UTF8Encoding($false)

    # Verify repository root

    if (-not (Test-Path "$root\audiotrans.m")) {
        throw "Wrong project directory."
    }

    if (-not (Test-Path "$root\+task4")) {
        throw "Task4 package not found."
    }

    Clear-Host

    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host " OFDM DOCUMENTATION INSTALLER" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan

    Write-Host ""
    Write-Host "STEP 1: Return to ChatGPT."
    Write-Host "STEP 2: Copy the large 40-section Markdown handover."
    Write-Host "STEP 3: Return to PowerShell."
    Write-Host "STEP 4: Press ENTER without pasting the Markdown."
    Write-Host ""

    Read-Host "Press ENTER when the handover is in your clipboard" | Out-Null

    $handover = Get-Clipboard -Raw

    if ([string]::IsNullOrWhiteSpace($handover)) {
        throw "Clipboard is empty."
    }

    if ($handover -notmatch "Acoustic OFDM Transmission System") {
        throw "Wrong clipboard content. Copy the original Markdown handover."
    }

    if ($handover -notmatch "End of handover") {
        throw "Incomplete document. Copy the entire Markdown handover."
    }

    # Remove personal absolute paths

    $handover = $handover.Replace(
        $root,
        "<repository-root>"
    )

    $handover = $handover.Replace(
        "<local-project-parent>\",
        "<local-project-parent>\"
    )

    # Backup existing documentation

    $stamp = Get-Date -Format "yyyyMMdd_HHmmss_fff"

    $docs = @(
        "PROJECT_HANDOVER.md",
        "AGENTS.md",
        "RESULTS_MANIFEST.md"
    )

    $existing = @(
        $docs | Where-Object {
            Test-Path (Join-Path $root $_)
        }
    )

    if ($existing.Count -gt 0) {

        $backup = Join-Path `
            (Split-Path $root -Parent) `
            "documentation_backup_$stamp"

        New-Item `
            -ItemType Directory `
            -Path $backup `
            -Force | Out-Null

        foreach ($name in $existing) {

            Copy-Item `
                -LiteralPath (Join-Path $root $name) `
                -Destination $backup
        }

        Write-Host "Previous documents backed up:" -ForegroundColor Yellow
        Write-Host $backup
    }

    # ========================================
    # PROJECT_HANDOVER.md
    # ========================================

    [System.IO.File]::WriteAllText(
        (Join-Path $root "PROJECT_HANDOVER.md"),
        $handover,
        $utf8
    )

    Write-Host "[OK] PROJECT_HANDOVER.md" -ForegroundColor Green

    # ========================================
    # AGENTS.md
    # ========================================

    $agents = @'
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
'@

    [System.IO.File]::WriteAllText(
        (Join-Path $root "AGENTS.md"),
        $agents,
        $utf8
    )

    Write-Host "[OK] AGENTS.md" -ForegroundColor Green

    # ========================================
    # RESULTS_MANIFEST.md
    # ========================================

    Write-Host ""
    Write-Host "Scanning MATLAB source code and experiments..."

    function Relative-Path {
        param([string]$path)

        return $path.Substring(
            $root.Length + 1
        ).Replace('\','/')
    }

    $lines = New-Object 'System.Collections.Generic.List[string]'

    $lines.Add("# Experimental Results Manifest")
    $lines.Add("")
    $lines.Add("Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')")
    $lines.Add("")
    $lines.Add("Automatically generated from the actual local repository.")
    $lines.Add("All paths are relative to the repository root.")
    $lines.Add("")
    $lines.Add("See PROJECT_HANDOVER.md for scientific interpretation.")
    $lines.Add("See AGENTS.md for development instructions.")
    $lines.Add("")
    $lines.Add("File presence does not imply experimental qualification.")
    $lines.Add("")

    $resultsPath = Join-Path $root "experiments\results"

    $resultFiles = @()
    $largeFiles = @()
    $totalBytes = 0

    if (Test-Path $resultsPath) {

        $resultFiles = @(
            Get-ChildItem `
                -LiteralPath $resultsPath `
                -File `
                -Recurse `
                -Force
        )

        $totalBytes = (
            $resultFiles |
            Measure-Object Length -Sum
        ).Sum

        $matCount = @(
            $resultFiles |
            Where-Object Extension -eq '.mat'
        ).Count

        $csvCount = @(
            $resultFiles |
            Where-Object Extension -eq '.csv'
        ).Count

        $pngCount = @(
            $resultFiles |
            Where-Object Extension -eq '.png'
        ).Count

        $figCount = @(
            $resultFiles |
            Where-Object Extension -eq '.fig'
        ).Count

        $lines.Add("## Results overview")
        $lines.Add("")
        $lines.Add("- Total files: $($resultFiles.Count)")
        $lines.Add("- Total size: $([math]::Round($totalBytes / 1MB,2)) MiB")
        $lines.Add("- MAT files: $matCount")
        $lines.Add("- CSV files: $csvCount")
        $lines.Add("- PNG figures: $pngCount")
        $lines.Add("- MATLAB FIG files: $figCount")
        $lines.Add("")

        # Standalone files

        $lines.Add("## Standalone experimental files")
        $lines.Add("")
        $lines.Add("| File | Size (MiB) |")
        $lines.Add("|---|---:|")

        $standalone = @(
            Get-ChildItem `
                -LiteralPath $resultsPath `
                -File |
            Sort-Object Name
        )

        foreach ($file in $standalone) {

            $rel = Relative-Path $file.FullName
            $size = [math]::Round($file.Length / 1MB,3)

            $lines.Add("| $rel | $size |")
        }

        $lines.Add("")

        # Experiment directories

        $lines.Add("## Experiment directories")
        $lines.Add("")

        $dirs = @(
            Get-ChildItem `
                -LiteralPath $resultsPath `
                -Directory |
            Sort-Object Name
        )

        foreach ($dir in $dirs) {

            $files = @(
                Get-ChildItem `
                    -LiteralPath $dir.FullName `
                    -File `
                    -Recurse `
                    -Force
            )

            $bytes = (
                $files |
                Measure-Object Length -Sum
            ).Sum

            $relDir = Relative-Path $dir.FullName

            $lines.Add("### $($dir.Name)")
            $lines.Add("")
            $lines.Add("Directory: $relDir")
            $lines.Add("")
            $lines.Add("- Files: $($files.Count)")
            $lines.Add("- Size: $([math]::Round($bytes / 1MB,2)) MiB")
            $lines.Add("")
            $lines.Add("| File | Size (MiB) |")
            $lines.Add("|---|---:|")

            foreach ($file in ($files | Sort-Object FullName)) {

                $rel = Relative-Path $file.FullName
                $size = [math]::Round($file.Length / 1MB,3)

                $lines.Add("| $rel | $size |")
            }

            $lines.Add("")
        }

        # Important state files

        $lines.Add("## Experiment and calibration state files")
        $lines.Add("")

        $stateFiles = @(
            $resultFiles |
            Where-Object {
                $_.Extension -eq '.mat' -and
                $_.Name -match 'state|calibrat|diagnostic'
            } |
            Sort-Object FullName
        )

        foreach ($file in $stateFiles) {

            $rel = Relative-Path $file.FullName

            $lines.Add("- $rel")
        }

        $lines.Add("")

        # Raw capture inventory

        $lines.Add("## Raw physical captures")
        $lines.Add("")

        $captures = @(
            $resultFiles |
            Where-Object {
                $_.Extension -eq '.mat' -and
                $_.FullName -match '[\\/]captures[\\/]'
            }
        )

        $captureBytes = (
            $captures |
            Measure-Object Length -Sum
        ).Sum

        $lines.Add("- Number of captures: $($captures.Count)")
        $lines.Add("- Total size: $([math]::Round($captureBytes / 1MB,2)) MiB")
        $lines.Add("")
        $lines.Add("Raw captures allow offline receiver replay.")
        $lines.Add("Preserve their original paths and configuration.")
        $lines.Add("")

        # Large files

        $lines.Add("## Large files requiring upload review")
        $lines.Add("")
        $lines.Add("Review all files above 50 MiB before Git upload.")
        $lines.Add("")
        $lines.Add("| File | Size (MiB) |")
        $lines.Add("|---|---:|")

        $largeFiles = @(
            $resultFiles |
            Where-Object Length -ge 50MB |
            Sort-Object Length -Descending
        )

        foreach ($file in $largeFiles) {

            $rel = Relative-Path $file.FullName
            $size = [math]::Round($file.Length / 1MB,2)

            $lines.Add("| $rel | $size |")
        }

        if ($largeFiles.Count -eq 0) {

            $lines.Add("| No files above threshold | - |")
        }

        $lines.Add("")

    } else {

        $lines.Add("WARNING: experiments/results was not found.")
        $lines.Add("")
    }

    # MATLAB source inventory

    $lines.Add("## MATLAB source code inventory")
    $lines.Add("")

    $sourceFiles = @(
        Get-ChildItem `
            -LiteralPath $root `
            -Recurse `
            -File `
            -Filter "*.m" |
        Where-Object {
            $_.FullName -notmatch '[\\/]\.git[\\/]'
        } |
        Sort-Object FullName
    )

    foreach ($file in $sourceFiles) {

        $rel = Relative-Path $file.FullName

        $lines.Add("- $rel")
    }

    $lines.Add("")

    # Experiment scripts

    $lines.Add("## Experiment scripts")
    $lines.Add("")

    $experimentPath = Join-Path $root "experiments"

    if (Test-Path $experimentPath) {

        $scripts = @(
            Get-ChildItem `
                -LiteralPath $experimentPath `
                -File `
                -Filter "*.m" |
            Sort-Object Name
        )

        foreach ($file in $scripts) {

            $rel = Relative-Path $file.FullName

            $lines.Add("- $rel")
        }
    }

    $lines.Add("")

    # Tests

    $lines.Add("## MATLAB tests")
    $lines.Add("")

    $testsPath = Join-Path $root "tests"

    if (Test-Path $testsPath) {

        $tests = @(
            Get-ChildItem `
                -LiteralPath $testsPath `
                -File `
                -Recurse `
                -Filter "*.m" |
            Sort-Object FullName
        )

        foreach ($file in $tests) {

            $rel = Relative-Path $file.FullName

            $lines.Add("- $rel")
        }
    }

    $lines.Add("")

    # Documentation and dataset preservation

    $lines.Add("## Dataset preservation")
    $lines.Add("")
    $lines.Add("Preserve raw acoustic captures and experiment states.")
    $lines.Add("Use Git LFS or shared storage for large datasets.")
    $lines.Add("Do not blindly exclude all MAT files.")
    $lines.Add("Maintain relative paths used by existing MATLAB loaders.")
    $lines.Add("Check recordings for private background speech.")
    $lines.Add("Verify redistribution permission for provided course code.")
    $lines.Add("")
    $lines.Add("End of manifest.")

    [System.IO.File]::WriteAllLines(
        (Join-Path $root "RESULTS_MANIFEST.md"),
        $lines.ToArray(),
        $utf8
    )

    Write-Host "[OK] RESULTS_MANIFEST.md" -ForegroundColor Green

    # ========================================
    # Final verification
    # ========================================

    foreach ($name in $docs) {

        $path = Join-Path $root $name

        if (-not (Test-Path $path)) {
            throw "Missing generated document: $name"
        }

        if ((Get-Item $path).Length -eq 0) {
            throw "Empty generated document: $name"
        }
    }

    Write-Host ""
    Write-Host "========================================" -ForegroundColor Green
    Write-Host " ALL DOCUMENTS CREATED SUCCESSFULLY" -ForegroundColor Green
    Write-Host "========================================" -ForegroundColor Green
    Write-Host ""

    foreach ($name in $docs) {

        $file = Get-Item (Join-Path $root $name)

        Write-Host (
            "{0,-25} {1,10:N2} KiB" -f
            $file.Name,
            ($file.Length / 1KB)
        )
    }

    Write-Host ""
    Write-Host "MATLAB source files: $($sourceFiles.Count)"
    Write-Host "Experimental files: $($resultFiles.Count)"
    Write-Host "Results size: $([math]::Round($totalBytes / 1MB,2)) MiB"
    Write-Host "Large result files: $($largeFiles.Count)"

    Write-Host ""
    Write-Host "No MATLAB code modified."
    Write-Host "No experimental files deleted."
    Write-Host "No audio played."
    Write-Host "No Git commit or push performed."

    Write-Host ""
    Write-Host "Opening project directory..."

    Invoke-Item $root
}
