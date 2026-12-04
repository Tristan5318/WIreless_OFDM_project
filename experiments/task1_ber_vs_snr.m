
% TASK 1 - BER versus SNR
% Performance evaluation using channel emulator ID 1.

clear;
close all;
clc;

%% 1. Project initialization

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));


%% 2. Experiment parameters

snr_values = 10:0.5:15;

n_trials = 10;

target_ber = 0.01;

base_seed = 1;

save_results = true;


%% 3. System configuration

overrides = struct();

overrides.audiosystem = 'emulator';
overrides.emulator_idx = 1;

overrides.phase_tracking.method = 'none';

overrides.debug.level = 'none';

conf = default_config(overrides);

pad_samples = round( ...
    conf.audio.pad_seconds * conf.f_s);

n_snr = numel(snr_values);


%% 4. Allocate experiment results

% NaN indicates that no BER could be measured.

ber_trials = nan(n_snr, n_trials);

error_counts = zeros(n_snr, n_trials);

decoded_bits = zeros(n_snr, n_trials);

frame_success = false(n_snr, n_trials);


%% 5. Run experiment

for trial = 1:n_trials

    %% Generate reproducible payload

    rng(base_seed + trial - 1);

    txbits = randi([0 1], conf.nbits, 1);

    %% Generate transmitter signal only once per trial

    txsignal = txofdm(txbits, conf);

    rawtxsignal = [
        zeros(pad_samples, 1);
        txsignal;
        zeros(pad_samples, 1)
    ];

    %% Evaluate different SNR values

    for i = 1:n_snr

        cfg = conf;

        cfg.emulator_snr = snr_values(i);

        % Separate reproducible channel realization

        rng(base_seed + n_trials ...
            + (trial-1)*n_snr + i);

        fprintf('\nTrial %d/%d | SNR = %.2f dB\n', ...
            trial, n_trials, cfg.emulator_snr);

        %% Channel

        rxsignal = channel_emulator( ...
            rawtxsignal, cfg);

        %% Receiver

        try

            rxbits = rxofdm(rxsignal, cfg);

        catch ME

            % Expected reception failures are recorded.
            % Unexpected software errors are not hidden.

            if strcmp(ME.identifier, ...
                    'frame_sync:NoDetection') || ...
               strcmp(ME.identifier, ...
                    'extract_frame:IncompleteFrame')

                fprintf('FRAME FAILURE: %s\n', ...
                    ME.message);

                continue;

            else

                rethrow(ME);

            end

        end

        %% BER calculation

        [ber, n_errors] = ...
            compute_ber(txbits, rxbits);

        ber_trials(i, trial) = ber;

        error_counts(i, trial) = n_errors;

        decoded_bits(i, trial) = numel(rxbits);

        frame_success(i, trial) = true;

        fprintf('Bit errors: %d / %d\n', ...
            n_errors, numel(rxbits));

        fprintf('BER: %.6f %%\n', 100*ber);

    end

end


%% 6. Aggregate results

total_errors = sum(error_counts, 2);

total_decoded_bits = sum(decoded_bits, 2);

successful_frames = sum(frame_success, 2);

frame_failure_rate = ...
    1 - successful_frames / n_trials;

% BER over successfully decoded frames

ber_average = nan(n_snr, 1);

valid = total_decoded_bits > 0;

ber_average(valid) = ...
    total_errors(valid) ./ total_decoded_bits(valid);


%% 7. Determine SNR threshold

% An SNR passes only when:
% 1. All tested frames were successfully received.
% 2. The aggregate BER is below the target.

passes = (ber_average < target_ber) ...
         & (successful_frames == n_trials);

first_pass = find(passes, 1, 'first');

snr_threshold = NaN;

if ~isempty(first_pass)

    snr_threshold = snr_values(first_pass);

end


%% 8. Results table

results = table( ...
    snr_values(:), ...
    total_errors, ...
    total_decoded_bits, ...
    ber_average, ...
    100*ber_average, ...
    successful_frames, ...
    frame_failure_rate, ...
    passes, ...
    'VariableNames', { ...
        'SNR_dB', ...
        'BitErrors', ...
        'DecodedBits', ...
        'BER', ...
        'BER_percent', ...
        'SuccessfulFrames', ...
        'FrameFailureRate', ...
        'Pass' ...
    });

fprintf('\n====================================\n');
fprintf('TASK 1 - EXPERIMENT RESULTS\n');
fprintf('====================================\n\n');

disp(results);

if isnan(snr_threshold)

    fprintf('No tested SNR satisfies the target.\n');

else

    fprintf(['Lowest tested SNR satisfying ' ...
             'the target: %.2f dB\n'], ...
             snr_threshold);

    if first_pass > 1

        fprintf('Previous tested SNR: %.2f dB\n', ...
            snr_values(first_pass-1));

    end

    if any(~passes(first_pass:end))

        warning(['Non-monotonic pass/fail results. ' ...
                 'More trials are recommended.']);

    end

end


%% 9. Save results

if save_results

    results_dir = fullfile( ...
        root, 'experiments', 'results');

    if ~exist(results_dir, 'dir')
        mkdir(results_dir);
    end

    timestamp = char(datetime('now', ...
        'Format', 'yyyyMMdd_HHmmss_SSS'));

    filename = fullfile(results_dir, ...
        ['task1_ber_', timestamp, '.mat']);

    save(filename, ...
        'conf', ...
        'results', ...
        'snr_values', ...
        'n_trials', ...
        'base_seed', ...
        'target_ber', ...
        'ber_trials', ...
        'error_counts', ...
        'decoded_bits', ...
        'frame_success', ...
        'snr_threshold');

    fprintf('Results saved to:\n%s\n', filename);

end


%% 10. Plot results

figure('Name', 'Task 1 - BER versus SNR');

tiledlayout(2, 1);


%% BER curve

nexttile;

ber_plot = ber_average;

% BER = 0 cannot be represented on a logarithmic axis.
% Display zero-error measurements at 1/decoded bits.

zero_error = valid & (ber_average == 0);

ber_plot(zero_error) = ...
    1 ./ total_decoded_bits(zero_error);

semilogy(snr_values, ber_plot, ...
    '-o', 'LineWidth', 1.5);

hold on;

yline(target_ber, '--r', 'BER target');

if any(zero_error)

    semilogy(snr_values(zero_error), ...
        ber_plot(zero_error), ...
        'v', 'MarkerSize', 9, ...
        'LineWidth', 1.5);

end

if ~isnan(snr_threshold)

    xline(snr_threshold, '--g', ...
        'Lowest passing SNR');

end

xlabel('Emulator SNR [dB]');
ylabel('Bit Error Rate');

title('Channel ID 1 - BER versus SNR');

grid on;

if any(zero_error)

    legend('Measured BER / plotting floor', ...
        'Target BER', ...
        'Zero observed errors', ...
        'Location', 'best');

end


%% Frame failure rate

nexttile;

plot(snr_values, 100*frame_failure_rate, ...
    '-o', 'LineWidth', 1.5);

xlabel('Emulator SNR [dB]');
ylabel('Frame failures [%]');

title('Frame reception failures');

ylim([0 100]);

grid on;
