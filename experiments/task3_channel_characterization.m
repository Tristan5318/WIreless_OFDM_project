
% TASK 3 - Channel characterization
%
% Analyze different channel emulator models
% using the same transmitted waveform.
%
% Standard reception and diagnostic reception
% are treated separately.
%
% Transmitted data are used only for offline analysis,
% never by the receiver.

clear;
close all;
clc;


%% 1. Project initialization

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));


%% 2. Experiment configuration

channel_ids = [2 3 4 5];

% Optionally include ID 1 as an AWGN reference:
% channel_ids = [1 2 3 4 5];

snr_db = 100;

save_results = true;
show_plots = true;

target_ber = 0.01;

% Diagnostic reception is attempted only when
% standard frame detection fails.

enable_diagnostic_detection = true;
diagnostic_threshold = 0.03;


%% 2.1 System configuration

overrides = struct();

overrides.audiosystem = 'emulator';
overrides.emulator_snr = snr_db;

overrides.phase_tracking.method = 'none';
overrides.debug.level = 'full';

overrides.experiment.seed = 1;

conf = default_config(overrides);

rng(conf.experiment.seed);

N = conf.ofdm.ncarrier;
C = conf.ofdm.cplen;
B = conf.ofdm.bandwidth;

Nd = conf.ofdm.n_data_symbols;
q = conf.modulation_order;

block_period = (N+C)/B;

cp_duration = C/B;

standard_threshold = conf.frame_sync.min_score;

assert(diagnostic_threshold >= 0 && ...
       diagnostic_threshold < standard_threshold, ...
       'Diagnostic threshold must be below standard threshold.');


%% 3. Generate common transmitted waveform

txbits = randi([0 1], conf.nbits, 1);

[txsignal, ~, txinfo] = txofdm(txbits, conf);

pad_samples = round( ...
    conf.audio.pad_seconds * conf.f_s);

rawtxsignal = [
    zeros(pad_samples, 1);
    txsignal;
    zeros(pad_samples, 1)
];


%% 4. Prepare result storage

n_channels = numel(channel_ids);

% Standard reception results

ber = nan(n_channels, 1);

sync_score = nan(n_channels, 1);

success = false(n_channels, 1);


% Diagnostic reception results

analysis_mode = repmat( ...
    "unavailable", n_channels, 1);

diagnostic_ber = nan(n_channels, 1);

diagnostic_sync_score = nan(n_channels, 1);

analysis_available = false(n_channels, 1);

standard_failure_reason = strings(n_channels, 1);

diagnostic_failure_reason = strings(n_channels, 1);

threshold_used = nan(n_channels, 1);


% Channel characterization results

frequency_range_db = nan(n_channels, 1);

magnitude_variation_db = nan(n_channels, 1);

max_phase_increment_deg = nan(n_channels, 1);

phase_coherence = nan(n_channels, 1);

peak_delay_ms = nan(n_channels, 1);

mean_coherent_fraction = nan(n_channels, 1);

carriers_below_target = nan(n_channels, 1);

channel_metrics = cell(n_channels, 1);


%% 4.1 Initialize results directory

if save_results

    results_dir = fullfile( ...
        root, 'experiments', 'results');

    if ~exist(results_dir, 'dir')
        mkdir(results_dir);
    end

    timestamp = char(datetime('now', ...
        'Format', 'yyyyMMdd_HHmmss_SSS'));

end


%% 5. Analyze each channel

for i = 1:n_channels

    cfg = conf;

    cfg.emulator_idx = channel_ids(i);

    rng(conf.experiment.seed + channel_ids(i));

    fprintf('\n====================================\n');
    fprintf('CHANNEL ID %d\n', cfg.emulator_idx);
    fprintf('====================================\n');


    %% 5.1 Channel realization

    rxsignal = channel_emulator(rawtxsignal, cfg);

    rxsignal = rxsignal(:);


    %% 5.2 Save capture before decoding

    % Preserve the recording even if both standard
    % and diagnostic reception fail.

    if save_results

        capture_file = fullfile(results_dir, ...
            sprintf('task3_ID%d_%s.mat', ...
            cfg.emulator_idx, timestamp));

        save(capture_file, ...
            'cfg', ...
            'txbits', ...
            'txsignal', ...
            'rxsignal');

    end


    %% 5.3 Standard receiver

    cfg_rx = cfg;

    standard_received = false;
    diagnostic_received = false;

    try

        [rxbits, ~, rxinfo] = ...
            rxofdm(rxsignal, cfg_rx);

        standard_received = true;

        success(i) = true;

        analysis_mode(i) = "standard";

    catch ME

        expected_failure = ...
            strcmp(ME.identifier, ...
                'frame_sync:NoDetection') || ...
            strcmp(ME.identifier, ...
                'extract_frame:IncompleteFrame');

        if ~expected_failure

            % Do not hide unexpected software errors.
            rethrow(ME);

        end

        standard_failure_reason(i) = ...
            string(ME.message);

        fprintf('STANDARD FRAME FAILURE:\n');

        fprintf('%s\n', ME.message);


        %% 5.3b Optional diagnostic fallback

        % Lowering the detection threshold is an
        % offline diagnostic procedure.
        %
        % The standard configuration is not modified.
        % Only frame detection failures are retried.

        if enable_diagnostic_detection && ...
           strcmp(ME.identifier, ...
                'frame_sync:NoDetection')

            cfg_rx.frame_sync.min_score = ...
                diagnostic_threshold;

            fprintf('\nTrying diagnostic threshold: %.3f\n', ...
                diagnostic_threshold);

            try

                [rxbits, ~, rxinfo] = ...
                    rxofdm(rxsignal, cfg_rx);

                diagnostic_received = true;

                analysis_mode(i) = "diagnostic";

                disp('Diagnostic reception completed.');

            catch ME_diag

                expected_diagnostic_failure = ...
                    strcmp(ME_diag.identifier, ...
                        'frame_sync:NoDetection') || ...
                    strcmp(ME_diag.identifier, ...
                        'extract_frame:IncompleteFrame');

                if ~expected_diagnostic_failure
                    rethrow(ME_diag);
                end

                diagnostic_failure_reason(i) = ...
                    string(ME_diag.message);

                fprintf('DIAGNOSTIC FAILURE:\n');

                fprintf('%s\n', ME_diag.message);

            end

        end

    end


    %% 5.3c Check analysis availability

    analysis_available(i) = ...
        standard_received || diagnostic_received;

    if ~analysis_available(i)

        fprintf('Channel analysis unavailable.\n');

        if save_results

            failure_info.standard_reason = ...
                standard_failure_reason(i);

            failure_info.diagnostic_reason = ...
                diagnostic_failure_reason(i);

            failure_info.analysis_mode = ...
                analysis_mode(i);

            save(capture_file, ...
                'failure_info', 'cfg_rx', '-append');

        end

        continue;

    end

    threshold_used(i) = ...
        cfg_rx.frame_sync.min_score;


    %% 5.3d Reception performance

    [ber_analysis, n_errors, berinfo] = ...
        compute_ber(txbits, rxbits);

    if standard_received

        ber(i) = ber_analysis;

        sync_score(i) = ...
            rxinfo.sync_relative_peak;

    else

        diagnostic_ber(i) = ber_analysis;

        diagnostic_sync_score(i) = ...
            rxinfo.sync_relative_peak;

    end


    %% 5.4 Data-aided channel reference

    % IMPORTANT:
    % Known transmitted symbols are used only for
    % offline characterization.
    %
    % This reference can contain noise, ISI and ICI.
    % It is not necessarily the exact physical channel.

    A_data = txinfo.A_data;

    Z_data = rxinfo.Z_data;

    assert(isequal(size(A_data), size(Z_data)), ...
        'TX and RX OFDM dimensions must match.');

    H_data = Z_data ./ A_data;

    H0 = rxinfo.H0;

    % Include the initial training estimate
    % as block zero.

    H = [H0, H_data];


    %% 5.5 Frequency, delay and time analysis

    metrics = analyze_channel( ...
        H, B, block_period);


    %% 5.6 Frequency selectivity

    frequency_range_db(i) = ...
        max(metrics.mean_gain_db) ...
        - min(metrics.mean_gain_db);


    %% 5.7 Temporal magnitude variation

    % RMS of the per-carrier temporal standard
    % deviation, expressed in dB.

    magnitude_std_db = std( ...
        metrics.cfr_db, 0, 2);

    magnitude_variation_db(i) = ...
        sqrt(mean(magnitude_std_db.^2));


    %% 5.8 Phase variation

    delta_deg = rad2deg(metrics.phase_increment);

    max_phase_increment_deg(i) = ...
        max(abs(delta_deg(:)));


    %% 5.9 Common phase evolution

    H_previous = H(:,1:end-1);

    H_current = H(:,2:end);

    cross_product = sum( ...
        H_current .* conj(H_previous), 1);

    common_increment = angle(cross_product);

    denominator = sqrt( ...
        sum(abs(H_current).^2, 1) .* ...
        sum(abs(H_previous).^2, 1));


    %% Inter-block temporal coherence

    coherence = nan(size(denominator));

    valid = denominator > 0;

    coherence(valid) = ...
        abs(cross_product(valid)) ...
        ./ denominator(valid);

    % Protect against numerical round-off.

    coherence(valid) = ...
        min(coherence(valid), 1);

    phase_coherence(i) = ...
        mean(coherence, 'omitnan');

    metrics.common_phase_increment = ...
        common_increment;

    metrics.temporal_coherence = coherence;


    %% 5.10 Dominant relative delay

    [~, peak_idx] = max(metrics.pdp);

    peak_delay_ms(i) = ...
        1000*metrics.delay_s(peak_idx);


    %% 5.11 BER per subcarrier

    % Bit ordering:
    % q bits per symbol x N carriers x Nd blocks

    error_cube = reshape( ...
        berinfo.error_mask, q, N, Nd);

    errors_per_carrier = reshape( ...
        sum(sum(error_cube, 1), 3), N, 1);

    ber_carrier = ...
        errors_per_carrier / (q*Nd);

    % Consistency with global BER

    assert(abs(mean(ber_carrier) ...
        - ber_analysis) < 1e-12);

    carriers_below_target(i) = ...
        nnz(ber_carrier < target_ber);


    %% 5.12 Data-aided static LS channel fit

    % Estimate a single complex channel coefficient
    % for each subcarrier using all data blocks.
    %
    % H_fit(m) minimizes:
    %
    % sum_n |Z(m,n) - H(m)*A(m,n)|^2

    cross_product_data = ...
        sum(conj(A_data).*Z_data, 2);

    energy_tx = sum(abs(A_data).^2, 2);

    energy_rx = sum(abs(Z_data).^2, 2);

    assert(all(energy_tx > 0), ...
        'Static LS fit requires active carriers.');

    H_fit = cross_product_data ./ energy_tx;


    %% 5.13 Coherent signal fraction

    % Measures agreement with the static
    % one-tap channel model.
    %
    % A low value can indicate:
    % - Noise
    % - Strong attenuation
    % - Time-varying channel
    % - ISI or ICI
    %
    % It is not a direct SNR estimate.

    denominator_fit = ...
        energy_tx .* energy_rx;

    coherent_fraction = nan(N,1);

    valid_fit = denominator_fit > 0;

    coherent_fraction(valid_fit) = ...
        abs(cross_product_data(valid_fit)).^2 ...
        ./ denominator_fit(valid_fit);

    coherent_fraction(valid_fit) = ...
        min(coherent_fraction(valid_fit), 1);

    mean_coherent_fraction(i) = ...
        mean(coherent_fraction, 'omitnan');


    %% 5.14 Analyze fitted static response

    fit_metrics = analyze_channel( ...
        H_fit, B, block_period);


    %% 5.15 Store additional diagnostics

    % Frequency-domain vectors stored in metrics
    % use centered FFT ordering.

    metrics.ber_per_carrier = ...
        fftshift(ber_carrier);

    metrics.coherent_fraction = ...
        fftshift(coherent_fraction);

    metrics.magnitude_std_db = ...
        magnitude_std_db;

    % H_fit retains natural FFT ordering.
    % static_fit contains centered plotting axes.

    metrics.H_fit = H_fit;

    metrics.static_fit = fit_metrics;

    metrics.analysis_mode = analysis_mode(i);

    metrics.analysis_ber = ber_analysis;

    metrics.analysis_sync_score = ...
        rxinfo.sync_relative_peak;

    metrics.detection_threshold = ...
        cfg_rx.frame_sync.min_score;

    metrics.standard_received = ...
        standard_received;

    metrics.diagnostic_received = ...
        diagnostic_received;

    metrics.standard_failure_reason = ...
        standard_failure_reason(i);

    metrics.carriers_below_target = ...
        carriers_below_target(i);

    channel_metrics{i} = metrics;


    %% 5.16 Display diagnostics

    fprintf('\nAnalysis mode: %s\n', ...
        char(analysis_mode(i)));

    fprintf('Standard frame received: %d\n', ...
        standard_received);

    fprintf('Threshold used: %.6f\n', ...
        cfg_rx.frame_sync.min_score);

    fprintf('Analysis BER: %.6f %%\n', ...
        100*ber_analysis);

    fprintf('Bit errors: %d / %d\n', ...
        n_errors, conf.nbits);

    fprintf('Relative sync score: %.6f\n', ...
        rxinfo.sync_relative_peak);

    fprintf('Frequency gain range: %.4f dB\n', ...
        frequency_range_db(i));

    fprintf('Temporal magnitude variation: %.4f dB\n', ...
        magnitude_variation_db(i));

    fprintf('Maximum phase increment: %.4f deg\n', ...
        max_phase_increment_deg(i));

    fprintf('Mean temporal coherence: %.6f\n', ...
        phase_coherence(i));

    fprintf('Dominant relative delay: %.4f ms\n', ...
        peak_delay_ms(i));

    fprintf('Mean coherent fraction: %.6f\n', ...
        mean_coherent_fraction(i));

    fprintf('Carriers below 1 percent BER: %d / %d\n', ...
        carriers_below_target(i), N);


    %% 5.17 Save channel analysis

    if save_results

        save(capture_file, ...
            'cfg_rx', ...
            'H', ...
            'H0', ...
            'H_fit', ...
            'metrics', ...
            'rxbits', ...
            'ber_carrier', ...
            'coherent_fraction', ...
            'ber_analysis', ...
            'standard_received', ...
            'diagnostic_received', ...
            '-append');

    end


    %% 6. Diagnostic plots

    if show_plots


        %% FIGURE 1 - General characterization

        figure('Name', sprintf( ...
            'Channel ID %d Characterization', ...
            cfg.emulator_idx));

        tiledlayout(2,3);


        %% 6.1 Frequency response

        nexttile;

        plot(metrics.frequency_hz, ...
            metrics.mean_gain_db, ...
            'LineWidth', 1.5);

        hold on;

        plot(metrics.frequency_hz, ...
            metrics.cfr_db(:,1), '--');

        xlabel('Baseband frequency [Hz]');
        ylabel('Magnitude [dB]');

        title('Channel frequency response');

        legend('RMS average', ...
            'Training', ...
            'Location', 'best');

        grid on;


        %% 6.2 Power delay profile

        nexttile;

        plot(1000*metrics.delay_s, ...
            metrics.pdp_db, ...
            'LineWidth', 1.5);

        xlabel('Relative delay [ms]');
        ylabel('Relative power [dB]');

        title('Power delay profile');

        ylim([-80 5]);

        grid on;


        %% 6.3 Magnitude evolution

        nexttile;

        imagesc(metrics.time_s, ...
            metrics.frequency_hz, ...
            metrics.cfr_db);

        axis xy;
        colorbar;

        xlabel('Time [s]');
        ylabel('Baseband frequency [Hz]');

        title('Magnitude evolution [dB]');


        %% 6.4 Phase increments

        nexttile;

        imagesc(metrics.time_s(2:end), ...
            metrics.frequency_hz, ...
            delta_deg);

        axis xy;
        colorbar;

        xlabel('Time [s]');
        ylabel('Baseband frequency [Hz]');

        title('Phase increments [deg]');


        %% 6.5 Common phase increment

        nexttile;

        plot(metrics.time_s(2:end), ...
            rad2deg(common_increment), ...
            '-o', 'LineWidth', 1.2);

        hold on;

        yline(45, '--r', '+45 deg');
        yline(-45, '--r', '-45 deg');

        xlabel('Time [s]');
        ylabel('Phase increment [deg]');

        title('Common phase evolution');

        grid on;


        %% 6.6 Temporal coherence

        nexttile;

        plot(metrics.time_s(2:end), ...
            coherence, ...
            '-o', 'LineWidth', 1.2);

        xlabel('Time [s]');
        ylabel('Coherence');

        title('Inter-block temporal coherence');

        ylim([0 1.05]);

        grid on;


        sgtitle(sprintf( ...
            'Channel ID %d - SNR %.1f dB - %s analysis', ...
            cfg.emulator_idx, ...
            snr_db, ...
            char(analysis_mode(i))));


        %% FIGURE 2 - Per-subcarrier characterization

        figure('Name', sprintf( ...
            'Channel ID %d - Subcarrier Analysis', ...
            cfg.emulator_idx));

        tiledlayout(2,2);


        %% 6.7 Static channel fit

        nexttile;

        plot(metrics.frequency_hz, ...
            metrics.cfr_db(:,1));

        hold on;

        plot(metrics.frequency_hz, ...
            metrics.static_fit.cfr_db, ...
            'LineWidth', 1.5);

        xlabel('Baseband frequency [Hz]');
        ylabel('Magnitude [dB]');

        legend('Training estimate', ...
            'Static data-aided LS', ...
            'Location', 'best');

        title('Channel frequency response');

        grid on;


        %% 6.8 BER per subcarrier

        nexttile;

        plot(metrics.frequency_hz, ...
            100*metrics.ber_per_carrier);

        hold on;

        yline(50, '--r', 'Random decisions');

        yline(100*target_ber, '--g', ...
            'Target BER');

        xlabel('Baseband frequency [Hz]');
        ylabel('BER [%]');

        title('BER per subcarrier');

        ylim([0 100]);

        grid on;


        %% 6.9 Coherent fraction

        nexttile;

        plot(metrics.frequency_hz, ...
            metrics.coherent_fraction);

        xlabel('Baseband frequency [Hz]');
        ylabel('Coherent fraction');

        title('Agreement with static channel model');

        ylim([0 1.05]);

        grid on;


        %% 6.10 Static fitted PDP

        nexttile;

        plot(1000*metrics.static_fit.delay_s, ...
            metrics.static_fit.pdp_db, ...
            'LineWidth', 1.5);

        xlabel('Relative delay [ms]');
        ylabel('Relative power [dB]');

        title('PDP of static LS fit');

        ylim([-80 5]);

        grid on;


        sgtitle(sprintf( ...
            'Channel ID %d - %s analysis - BER %.2f %%', ...
            cfg.emulator_idx, ...
            char(analysis_mode(i)), ...
            100*ber_analysis));


        %% FIGURE 3 - Synchronization diagnostics

        % Only generated for diagnostic receptions.

        if diagnostic_received

            figure('Name', sprintf( ...
                'Channel ID %d - Detection Diagnostics', ...
                cfg.emulator_idx));

            tiledlayout(2,1);


            %% 6.11 Relative GLRT metric

            nexttile;

            t_sync = ...
                (0:numel(rxinfo.sync.scores)-1).' ...
                / cfg.f_s;

            relative_scores = ...
                rxinfo.sync.scores ...
                / rxinfo.sync.preamble_energy;

            plot(t_sync, relative_scores);

            hold on;

            yline(standard_threshold, '--r', ...
                'Standard threshold');

            yline(diagnostic_threshold, '--g', ...
                'Diagnostic threshold');

            xline((rxinfo.frame_start-1)/cfg.f_s, ...
                '--b', 'Detected start');

            xlabel('Time [s]');
            ylabel('Relative GLRT');

            title('Standard and diagnostic detection');

            grid on;


            %% 6.12 Equalized constellation

            nexttile;

            plot(real(rxinfo.A_hat(:)), ...
                 imag(rxinfo.A_hat(:)), '.');

            axis equal;

            xlabel('In-phase');
            ylabel('Quadrature');

            title(sprintf( ...
                'Diagnostic constellation - BER %.2f %%', ...
                100*ber_analysis));

            grid on;

        end

    end

end


%% 7. Reception results table

results = table( ...
    channel_ids(:), ...
    success, ...
    100*ber, ...
    sync_score, ...
    analysis_available, ...
    analysis_mode, ...
    100*diagnostic_ber, ...
    diagnostic_sync_score, ...
    threshold_used, ...
    'VariableNames', { ...
        'ChannelID', ...
        'FrameReceived', ...
        'BER_percent', ...
        'SyncScore', ...
        'AnalysisAvailable', ...
        'AnalysisMode', ...
        'DiagnosticBER_percent', ...
        'DiagnosticSyncScore', ...
        'ThresholdUsed' ...
    });


%% 8. Channel characteristics table

% Metrics may come from either standard or
% diagnostic reception.
%
% AnalysisMode explicitly identifies their origin.

characteristics = table( ...
    channel_ids(:), ...
    analysis_mode, ...
    frequency_range_db, ...
    magnitude_variation_db, ...
    max_phase_increment_deg, ...
    phase_coherence, ...
    peak_delay_ms, ...
    mean_coherent_fraction, ...
    carriers_below_target, ...
    'VariableNames', { ...
        'ChannelID', ...
        'AnalysisMode', ...
        'FrequencyRange_dB', ...
        'MagnitudeVariation_dB', ...
        'MaxPhaseIncrement_deg', ...
        'TemporalCoherence', ...
        'PeakDelay_ms', ...
        'CoherentFraction', ...
        'CarriersBelow1Percent' ...
    });


%% 9. Display final results

fprintf('\n====================================\n');
fprintf('TASK 3 - RECEPTION RESULTS\n');
fprintf('====================================\n\n');

disp(results);


fprintf('\n====================================\n');
fprintf('TASK 3 - CHANNEL CHARACTERISTICS\n');
fprintf('====================================\n\n');

disp(characteristics);


fprintf('Delay resolution: %.4f ms\n', ...
    1000/B);

fprintf('Cyclic prefix duration: %.4f ms\n', ...
    1000*cp_duration);

fprintf('OFDM block period: %.4f s\n', ...
    block_period);

fprintf('Subcarrier spacing: %.6f Hz\n', ...
    B/N);

fprintf('Standard detection threshold: %.4f\n', ...
    standard_threshold);

fprintf('Diagnostic detection threshold: %.4f\n', ...
    diagnostic_threshold);

fprintf('\nStandard receptions: %d / %d\n', ...
    nnz(success), n_channels);

fprintf('Diagnostic receptions: %d / %d\n', ...
    nnz(analysis_mode == "diagnostic"), ...
    n_channels);

fprintf('Available channel analyses: %d / %d\n', ...
    nnz(analysis_available), n_channels);


%% 10. Save summary

if save_results

    summary_file = fullfile(results_dir, ...
        ['task3_summary_', timestamp, '.mat']);

    save(summary_file, ...
        'conf', ...
        'channel_ids', ...
        'results', ...
        'characteristics', ...
        'channel_metrics', ...
        'block_period', ...
        'cp_duration', ...
        'target_ber', ...
        'standard_threshold', ...
        'diagnostic_threshold', ...
        'enable_diagnostic_detection', ...
        'standard_failure_reason', ...
        'diagnostic_failure_reason');

    fprintf('\nResults saved to:\n%s\n', ...
        summary_file);

end


%% 11. Final status

if all(analysis_available)

    disp('All requested channel analyses completed.');

else

    warning(['Some channels could not be analyzed. ' ...
             'Inspect saved captures and failure reasons.']);

end
