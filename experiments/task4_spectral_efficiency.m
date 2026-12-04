
% TASK 4 - Spectral efficiency optimization
%
% Investigate the trade-off between:
%   - Cyclic prefix length
%   - Spectral efficiency
%   - Bit error rate
%   - Error vector magnitude
%   - Frame reception reliability
%
% Channel emulator ID 3 provides static multipath.
% Controlled AWGN is added externally because the
% emulator SNR parameter has no observable effect
% on channel ID 3 in the tested conditions.

clear;
close all;
clc;


%% 1. Project initialization

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));


%% 2. Experiment parameters

channel_id = 3;

cp_values = [0 1 2 4 8 12 16 20 22 23 24 32 256];

% External AWGN SNR at the received audio sampling rate.
% Inf means no externally added noise.

snr_values = [Inf 15 5 0 -5];

n_trials = 3;

target_ber = 0.01;

base_seed = 1;

save_results = true;
show_plots = true;

% Optional engineering criterion:
% maximum relative EVM increase compared with
% the default CP at the same SNR.

max_evm_ratio = 1.10;


%% 3. Shared configuration

overrides = struct();

overrides.audiosystem = 'emulator';
overrides.emulator_idx = channel_id;

% Keep the internal emulator SNR fixed.
% All SNR variations are introduced externally.

overrides.emulator_snr = 100;

overrides.modulation.scheme = 'QPSK';

overrides.phase_tracking.method = 'none';

overrides.debug.level = 'full';

base_conf = default_config(overrides);

baseline = compute_spectral_efficiency(base_conf);

baseline_cp = base_conf.ofdm.cplen;

n_cp = numel(cp_values);
n_snr = numel(snr_values);

baseline_idx = find(cp_values == baseline_cp, 1);

assert(~isempty(baseline_idx), ...
    'The CP sweep must include the default CP.');

assert(numel(unique(cp_values)) == n_cp, ...
    'CP values must be unique.');

assert(max_evm_ratio >= 1, ...
    'Maximum EVM ratio must be at least one.');


%% 4. Allocate results

eta = zeros(n_cp, 1);

frame_duration = zeros(n_cp, 1);

cp_duration = zeros(n_cp, 1);

payload_bits = zeros(n_cp, 1);


%% Per-trial metrics

ber_trials = nan(n_cp, n_snr, n_trials);

evm_trials = nan(n_cp, n_snr, n_trials);

sync_trials = nan(n_cp, n_snr, n_trials);

measured_snr_trials = nan(n_cp, n_snr, n_trials);

reference_power_trials = nan(n_cp, n_snr, n_trials);

noise_power_trials = nan(n_cp, n_snr, n_trials);

error_counts = zeros(n_cp, n_snr, n_trials);

decoded_bits = zeros(n_cp, n_snr, n_trials);

frame_success = false(n_cp, n_snr, n_trials);

failure_reason = strings(n_cp, n_snr, n_trials);

configurations = cell(n_cp, 1);


%% 5. Run experiments

for i = 1:n_cp


    %% 5.1 Rebuild configuration

    overrides.ofdm.cplen = cp_values(i);

    conf = default_config(overrides);

    configurations{i} = conf;

    metrics = compute_spectral_efficiency(conf);

    eta(i) = metrics.eta_frame;

    frame_duration(i) = metrics.T_frame;

    cp_duration(i) = metrics.T_cp;

    payload_bits(i) = conf.nbits;

    pad_samples = round( ...
        conf.audio.pad_seconds * conf.f_s);


    %% Display configuration

    fprintf('\n====================================\n');
    fprintf('CP = %d samples\n', cp_values(i));
    fprintf('====================================\n');

    fprintf('CP duration: %.4f ms\n', ...
        1000*cp_duration(i));

    fprintf('Frame duration: %.4f s\n', ...
        frame_duration(i));

    fprintf('Spectral efficiency: %.6f bit/s/Hz\n', ...
        eta(i));


    for trial = 1:n_trials


        %% 5.2 Reproducible payload

        % The same trial uses identical bits for
        % every CP length.

        rng(base_seed + trial - 1);

        txbits = randi([0 1], conf.nbits, 1);


        %% 5.3 Transmitter

        [txsignal, ~, txinfo] = ...
            txofdm(txbits, conf);

        rawtxsignal = [
            zeros(pad_samples, 1);
            txsignal;
            zeros(pad_samples, 1)
        ];


        %% Verify theoretical frame duration

        actual_duration = ...
            numel(txsignal) / conf.f_s;

        assert(abs(actual_duration ...
            - metrics.T_frame) < 1e-10, ...
            'Unexpected transmitter duration.');


        %% 5.4 Multipath channel

        % Generate the multipath output only once
        % per CP configuration and trial.
        %
        % All SNR conditions use this same output.

        cfg = conf;

        cfg.emulator_snr = 100;

        rng(base_seed + 1000 + trial);

        rx_clean = channel_emulator( ...
            rawtxsignal, cfg);

        rx_clean = rx_clean(:);


        %% 5.5 Reference signal power

        % Total received signal energy divided by
        % the transmitted frame length.
        %
        % This avoids including experimental
        % silence padding in the power denominator.
        %
        % Channel tails contribute to signal energy.

        reference_power = ...
            sum(abs(rx_clean).^2) ...
            / numel(txsignal);

        assert(isfinite(reference_power) && ...
               reference_power > 0, ...
               'Invalid received signal power.');


        %% 5.6 Evaluate external SNR values

        for j = 1:n_snr

            snr_db = snr_values(j);


            %% Reproducible external noise

            rng(base_seed + 2000 + ...
                100*j + trial);

            [rxsignal, noiseinfo] = add_awgn( ...
                rx_clean, ...
                snr_db, ...
                reference_power);


            %% Store noise diagnostics

            measured_snr_trials(i,j,trial) = ...
                noiseinfo.measured_snr_db;

            reference_power_trials(i,j,trial) = ...
                noiseinfo.reference_power;

            noise_power_trials(i,j,trial) = ...
                noiseinfo.measured_noise_power;


            %% Display trial settings

            fprintf(['\nCP = %d | External SNR = %.1f dB' ...
                     ' | Trial %d/%d\n'], ...
                cp_values(i), ...
                snr_db, ...
                trial, n_trials);

            fprintf('Measured external SNR: %.4f dB\n', ...
                noiseinfo.measured_snr_db);


            %% 5.7 Receiver

            try

                [rxbits, ~, rxinfo] = ...
                    rxofdm(rxsignal, cfg);

            catch ME

                expected_failure = ...
                    strcmp(ME.identifier, ...
                        'frame_sync:NoDetection') || ...
                    strcmp(ME.identifier, ...
                        'extract_frame:IncompleteFrame');

                if ~expected_failure

                    % Unexpected software errors
                    % must not be hidden.

                    rethrow(ME);

                end

                failure_reason(i,j,trial) = ...
                    string(ME.message);

                fprintf('FRAME FAILURE: %s\n', ...
                    ME.message);

                continue;

            end


            %% 5.8 BER

            [ber, n_errors] = ...
                compute_ber(txbits, rxbits);

            ber_trials(i,j,trial) = ber;

            error_counts(i,j,trial) = n_errors;

            decoded_bits(i,j,trial) = numel(rxbits);

            frame_success(i,j,trial) = true;


            %% 5.9 EVM

            evm = norm( ...
                rxinfo.A_hat(:) - txinfo.A_data(:)) ...
                / norm(txinfo.A_data(:));

            evm_trials(i,j,trial) = evm;


            %% 5.10 Synchronization

            sync_trials(i,j,trial) = ...
                rxinfo.sync_relative_peak;


            %% Display trial results

            fprintf('BER: %.6f %%\n', 100*ber);

            fprintf('Bit errors: %d / %d\n', ...
                n_errors, conf.nbits);

            fprintf('EVM: %.4f %%\n', 100*evm);

            fprintf('Relative sync score: %.6f\n', ...
                rxinfo.sync_relative_peak);

            fprintf('Efficiency: %.6f bit/s/Hz\n', ...
                eta(i));

        end

    end

end


%% 6. Aggregate results

total_errors = sum(error_counts, 3);

total_decoded_bits = sum(decoded_bits, 3);

successful_frames = sum(frame_success, 3);

frame_failure_rate = ...
    1 - successful_frames/n_trials;


%% 6.1 Aggregate BER

% BER is defined over successfully decoded frames.
% Failed frames are reported separately.

ber_average = nan(n_cp, n_snr);

valid = total_decoded_bits > 0;

ber_average(valid) = ...
    total_errors(valid) ./ total_decoded_bits(valid);


%% 6.2 RMS EVM across successful trials

evm_average = sqrt( ...
    mean(evm_trials.^2, 3, 'omitnan'));


%% 6.3 Mean synchronization score

sync_average = mean( ...
    sync_trials, 3, 'omitnan');


%% 6.4 Aggregate measured SNR

% Aggregate signal and noise powers in the linear
% domain before converting to dB.

measured_snr_average = 10*log10( ...
    sum(reference_power_trials, 3) ...
    ./ sum(noise_power_trials, 3));


%% 6.5 Relative spectral efficiency improvement

improvement_percent = ...
    100*(eta/baseline.eta_frame - 1);


%% 6.6 Empirical correct-bit spectral rate

% Count correctly decoded bits.
% Failed frames contribute zero correct bits.

correct_bits = ...
    total_decoded_bits - total_errors;

attempted_bits = payload_bits * n_trials;

correct_bit_fraction = ...
    correct_bits ./ attempted_bits;

eta_goodput = eta .* correct_bit_fraction;


%% 7. Determine feasible configurations

% A configuration passes when:
%   1. All attempted frames were received.
%   2. Aggregate BER is below the target.

passes = (ber_average < target_ber) ...
       & (successful_frames == n_trials);


%% 7.1 Additional EVM criterion

% Compare the EVM with the default CP at the
% same external SNR.
%
% This avoids imposing the same absolute EVM
% threshold at very different noise levels.

baseline_evm = evm_average(baseline_idx,:);

evm_ratio = nan(n_cp, n_snr);

for j = 1:n_snr

    if passes(baseline_idx,j) && ...
       isfinite(baseline_evm(j)) && ...
       baseline_evm(j) > 0

        evm_ratio(:,j) = ...
            evm_average(:,j) / baseline_evm(j);

    end

end


% Additional quality criterion.
% This is an engineering choice, not a mandatory
% requirement of the project.

quality_pass = passes ...
             & (evm_ratio <= max_evm_ratio);


%% 8. Results table

[CP_grid, SNR_grid] = ...
    ndgrid(cp_values, snr_values);

results = table( ...
    CP_grid(:), ...
    SNR_grid(:), ...
    measured_snr_average(:), ...
    repmat(1000*cp_duration, n_snr, 1), ...
    repmat(frame_duration, n_snr, 1), ...
    repmat(eta, n_snr, 1), ...
    repmat(improvement_percent, n_snr, 1), ...
    eta_goodput(:), ...
    100*ber_average(:), ...
    100*evm_average(:), ...
    evm_ratio(:), ...
    sync_average(:), ...
    successful_frames(:), ...
    100*frame_failure_rate(:), ...
    passes(:), ...
    quality_pass(:), ...
    'VariableNames', { ...
        'CP_samples', ...
        'ExternalSNR_dB', ...
        'MeasuredSNR_dB', ...
        'CP_ms', ...
        'FrameDuration_s', ...
        'SpectralEfficiency', ...
        'Improvement_percent', ...
        'CorrectBitEfficiency', ...
        'BER_percent', ...
        'EVM_percent', ...
        'EVM_ratio', ...
        'SyncScore', ...
        'SuccessfulFrames', ...
        'FrameFailure_percent', ...
        'Pass', ...
        'QualityPass' ...
    });

fprintf('\n====================================\n');
fprintf('TASK 4 - EXPERIMENT RESULTS\n');
fprintf('====================================\n\n');

disp(results);


%% 9. Best configuration for each SNR

best_cp = nan(n_snr, 1);

best_eta = nan(n_snr, 1);

best_quality_cp = nan(n_snr, 1);

best_quality_eta = nan(n_snr, 1);


for j = 1:n_snr

    fprintf('\n====================================\n');

    fprintf('EXTERNAL SNR = %.1f dB\n', ...
        snr_values(j));

    fprintf('====================================\n');


    %% 9.1 Maximum feasible spectral efficiency

    feasible = find(passes(:,j));

    if isempty(feasible)

        disp('No configuration satisfies the BER target.');

    else

        [~, idx] = max(eta(feasible));

        best_idx = feasible(idx);

        best_cp(j) = cp_values(best_idx);

        best_eta(j) = eta(best_idx);

        fprintf('\nMaximum feasible efficiency:\n');

        fprintf('CP: %d samples\n', ...
            best_cp(j));

        fprintf('CP duration: %.4f ms\n', ...
            1000*cp_duration(best_idx));

        fprintf('BER: %.6f %%\n', ...
            100*ber_average(best_idx,j));

        fprintf('EVM: %.4f %%\n', ...
            100*evm_average(best_idx,j));

        fprintf('Spectral efficiency: %.6f bit/s/Hz\n', ...
            best_eta(j));

        fprintf('Correct-bit efficiency: %.6f bit/s/Hz\n', ...
            eta_goodput(best_idx,j));

        fprintf('Efficiency improvement: %.4f %%\n', ...
            improvement_percent(best_idx));

    end


    %% 9.2 Configuration preserving EVM quality

    feasible_quality = find(quality_pass(:,j));

    if isempty(feasible_quality)

        disp('No configuration satisfies the EVM criterion.');

    else

        [~, idx] = max(eta(feasible_quality));

        quality_idx = feasible_quality(idx);

        best_quality_cp(j) = ...
            cp_values(quality_idx);

        best_quality_eta(j) = ...
            eta(quality_idx);

        fprintf('\nBest quality-preserving configuration:\n');

        fprintf('CP: %d samples\n', ...
            best_quality_cp(j));

        fprintf('CP duration: %.4f ms\n', ...
            1000*cp_duration(quality_idx));

        fprintf('BER: %.6f %%\n', ...
            100*ber_average(quality_idx,j));

        fprintf('EVM: %.4f %%\n', ...
            100*evm_average(quality_idx,j));

        fprintf('EVM ratio: %.4f\n', ...
            evm_ratio(quality_idx,j));

        fprintf('Spectral efficiency: %.6f bit/s/Hz\n', ...
            best_quality_eta(j));

    end

end


%% 10. Configuration summary per SNR

optimization_results = table( ...
    snr_values(:), ...
    best_cp, ...
    best_eta, ...
    best_quality_cp, ...
    best_quality_eta, ...
    'VariableNames', { ...
        'ExternalSNR_dB', ...
        'BestCP', ...
        'BestEfficiency', ...
        'QualityPreservingCP', ...
        'QualityPreservingEfficiency' ...
    });

fprintf('\n====================================\n');
fprintf('OPTIMIZATION SUMMARY\n');
fprintf('====================================\n\n');

disp(optimization_results);


%% 11. Configuration satisfying all tested SNRs

robust_pass = all(passes, 2);

robust_quality_pass = all(quality_pass, 2);

best_common_cp = NaN;

best_common_eta = NaN;

best_common_quality_cp = NaN;

best_common_quality_eta = NaN;


fprintf('\n====================================\n');
fprintf('COMMON FEASIBLE CONFIGURATION\n');
fprintf('====================================\n');


%% 11.1 BER criterion

feasible = find(robust_pass);

if ~isempty(feasible)

    [~, idx] = max(eta(feasible));

    best_idx = feasible(idx);

    best_common_cp = cp_values(best_idx);

    best_common_eta = eta(best_idx);

    fprintf('CP: %d samples\n', ...
        best_common_cp);

    fprintf('Spectral efficiency: %.6f bit/s/Hz\n', ...
        best_common_eta);

    fprintf('Efficiency improvement: %.4f %%\n', ...
        improvement_percent(best_idx));

else

    disp('No configuration passes at all tested SNRs.');

end


%% 11.2 BER and EVM criteria

feasible_quality = find(robust_quality_pass);

if ~isempty(feasible_quality)

    [~, idx] = max(eta(feasible_quality));

    quality_idx = feasible_quality(idx);

    best_common_quality_cp = ...
        cp_values(quality_idx);

    best_common_quality_eta = ...
        eta(quality_idx);

    fprintf('\nCommon quality-preserving CP: %d samples\n', ...
        best_common_quality_cp);

    fprintf('Spectral efficiency: %.6f bit/s/Hz\n', ...
        best_common_quality_eta);

else

    disp(['No configuration satisfies the quality ' ...
          'criterion at all tested SNRs.']);

end


%% 12. Save results

% Save before plotting to preserve the experiment
% even if a plotting error occurs.

if save_results

    results_dir = fullfile( ...
        root, 'experiments', 'results');

    if ~exist(results_dir, 'dir')
        mkdir(results_dir);
    end

    timestamp = char(datetime('now', ...
        'Format', 'yyyyMMdd_HHmmss_SSS'));

    filename = fullfile(results_dir, ...
        ['task4_cp_awgn_', timestamp, '.mat']);

    save(filename, ...
        'base_conf', ...
        'baseline', ...
        'baseline_idx', ...
        'configurations', ...
        'channel_id', ...
        'cp_values', ...
        'snr_values', ...
        'n_trials', ...
        'base_seed', ...
        'target_ber', ...
        'max_evm_ratio', ...
        'results', ...
        'optimization_results', ...
        'eta', ...
        'eta_goodput', ...
        'frame_duration', ...
        'cp_duration', ...
        'payload_bits', ...
        'improvement_percent', ...
        'ber_trials', ...
        'evm_trials', ...
        'sync_trials', ...
        'measured_snr_trials', ...
        'reference_power_trials', ...
        'noise_power_trials', ...
        'measured_snr_average', ...
        'error_counts', ...
        'decoded_bits', ...
        'frame_success', ...
        'failure_reason', ...
        'total_errors', ...
        'total_decoded_bits', ...
        'successful_frames', ...
        'frame_failure_rate', ...
        'ber_average', ...
        'evm_average', ...
        'sync_average', ...
        'evm_ratio', ...
        'passes', ...
        'quality_pass', ...
        'robust_pass', ...
        'robust_quality_pass', ...
        'best_cp', ...
        'best_eta', ...
        'best_quality_cp', ...
        'best_quality_eta', ...
        'best_common_cp', ...
        'best_common_eta', ...
        'best_common_quality_cp', ...
        'best_common_quality_eta');

    fprintf('\nResults saved to:\n%s\n', filename);

end


%% 13. Diagnostic plots

if show_plots

    labels = string(compose( ...
        'External SNR = %.0f dB', snr_values));

    labels(isinf(snr_values)) = "No added noise";


    %% FIGURE 1 - Main optimization results

    figure('Name', ...
        'Task 4 - CP Optimization with AWGN');

    tiledlayout(2,3);


    %% 13.1 Spectral efficiency

    nexttile;

    plot(cp_values, eta, ...
        '-o', 'LineWidth', 1.5);

    hold on;

    yline(baseline.eta_frame, ...
        '--r', 'Default');

    xlabel('Cyclic prefix [samples]');
    ylabel('Spectral efficiency [bit/s/Hz]');

    title('Nominal spectral efficiency');

    grid on;


    %% 13.2 BER

    nexttile;

    plot(cp_values, 100*ber_average, ...
        '-o', 'LineWidth', 1.5);

    hold on;

    yline(100*target_ber, ...
        '--r', 'BER target', ...
        'HandleVisibility', 'off');

    xlabel('Cyclic prefix [samples]');
    ylabel('BER [%]');

    title('BER versus CP');

    legend(labels, 'Location', 'best');

    grid on;


    %% 13.3 RMS EVM

    nexttile;

    plot(cp_values, 100*evm_average, ...
        '-o', 'LineWidth', 1.5);

    xlabel('Cyclic prefix [samples]');
    ylabel('RMS EVM [%]');

    title('EVM versus CP');

    legend(labels, 'Location', 'best');

    grid on;


    %% 13.4 Frame reception failures

    nexttile;

    plot(cp_values, 100*frame_failure_rate, ...
        '-o', 'LineWidth', 1.5);

    xlabel('Cyclic prefix [samples]');
    ylabel('Frame failures [%]');

    title('Frame reception reliability');

    ylim([0 100]);

    legend(labels, 'Location', 'best');

    grid on;


    %% 13.5 Correct-bit spectral efficiency

    nexttile;

    plot(cp_values, eta_goodput, ...
        '-o', 'LineWidth', 1.5);

    hold on;

    plot(cp_values, eta, ...
        '--k', 'LineWidth', 1.2);

    xlabel('Cyclic prefix [samples]');
    ylabel('Correct bit/s/Hz');

    title('Empirical correct-bit efficiency');

    legend([labels(:); "Nominal efficiency"], ...
        'Location', 'best');

    grid on;


    %% 13.6 EVM relative to baseline

    nexttile;

    plot(cp_values, evm_ratio, ...
        '-o', 'LineWidth', 1.5);

    hold on;

    yline(max_evm_ratio, ...
        '--r', 'Quality criterion', ...
        'HandleVisibility', 'off');

    yline(1, ...
        '--k', 'Baseline', ...
        'HandleVisibility', 'off');

    xlabel('Cyclic prefix [samples]');
    ylabel('EVM / baseline EVM');

    title('Relative EVM degradation');

    legend(labels, 'Location', 'best');

    grid on;


    sgtitle(sprintf( ...
        'Channel ID %d - Controlled external AWGN', ...
        channel_id));


    %% FIGURE 2 - Short CP investigation

    figure('Name', ...
        'Task 4 - Short CP Investigation');

    tiledlayout(2,2);

    short_cp = cp_values <= 32;


    %% 13.7 Short CP efficiency

    nexttile;

    plot(cp_values(short_cp), eta(short_cp), ...
        '-o', 'LineWidth', 1.5);

    xlabel('Cyclic prefix [samples]');
    ylabel('Spectral efficiency [bit/s/Hz]');

    title('Efficiency - short CP');

    grid on;


    %% 13.8 Short CP BER

    nexttile;

    plot(cp_values(short_cp), ...
        100*ber_average(short_cp,:), ...
        '-o', 'LineWidth', 1.5);

    hold on;

    yline(100*target_ber, ...
        '--r', 'BER target', ...
        'HandleVisibility', 'off');

    xlabel('Cyclic prefix [samples]');
    ylabel('BER [%]');

    title('BER - short CP');

    legend(labels, 'Location', 'best');

    grid on;


    %% 13.9 Short CP EVM

    nexttile;

    plot(cp_values(short_cp), ...
        100*evm_average(short_cp,:), ...
        '-o', 'LineWidth', 1.5);

    xlabel('Cyclic prefix [samples]');
    ylabel('RMS EVM [%]');

    title('EVM - short CP');

    legend(labels, 'Location', 'best');

    grid on;


    %% 13.10 Short CP efficiency versus EVM

    nexttile;

    plot(eta(short_cp), ...
        100*evm_average(short_cp,:), ...
        '-o', 'LineWidth', 1.5);

    xlabel('Spectral efficiency [bit/s/Hz]');
    ylabel('RMS EVM [%]');

    title('Efficiency-distortion trade-off');

    legend(labels, 'Location', 'best');

    grid on;

end


%% 14. Final status

fprintf('\n====================================\n');
fprintf('TASK 4 EXPERIMENT COMPLETED\n');
fprintf('====================================\n');

fprintf('CP configurations: %d\n', n_cp);

fprintf('External SNR conditions: %d\n', n_snr);

fprintf('Trials per configuration: %d\n', n_trials);

fprintf('Total reception attempts: %d\n', ...
    n_cp*n_snr*n_trials);

fprintf('Successful receptions: %d\n', ...
    nnz(frame_success));

fprintf('Failed receptions: %d\n', ...
    nnz(~frame_success));
