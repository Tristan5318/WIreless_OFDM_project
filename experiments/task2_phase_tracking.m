
% TASK 2 - Phase tracking performance
% Compare receivers on the same channel ID 2 realization.

clear;
close all;
clc;

%% 1. Project initialization

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));


%% 2. Experiment configuration

overrides = struct();

overrides.audiosystem = 'emulator';
overrides.emulator_idx = 2;
overrides.emulator_snr = 100;

overrides.modulation.scheme = 'QPSK';

overrides.debug.level = 'full';

overrides.experiment.seed = 1;

conf = default_config(overrides);

rng(conf.experiment.seed);

save_results = true;

target_ber = 0.01;

N = conf.ofdm.ncarrier;
Nd = conf.ofdm.n_data_symbols;
q = conf.modulation_order;

bits_per_block = N * q;

blocks = 1:Nd;


%% 3. Transmitter

txbits = randi([0 1], conf.nbits, 1);

[txsignal, ~, txinfo] = txofdm(txbits, conf);

pad_samples = round( ...
    conf.audio.pad_seconds * conf.f_s);

rawtxsignal = [
    zeros(pad_samples, 1);
    txsignal;
    zeros(pad_samples, 1)
];


%% 4. Channel realization

fprintf('Running channel ID %d at %.2f dB\n', ...
    conf.emulator_idx, conf.emulator_snr);

rxsignal = channel_emulator(rawtxsignal, conf);

rxsignal = rxsignal(:);


%% 5. Save capture before decoding

if save_results

    results_dir = fullfile( ...
        root, 'experiments', 'results');

    if ~exist(results_dir, 'dir')
        mkdir(results_dir);
    end

    timestamp = char(datetime('now', ...
        'Format', 'yyyyMMdd_HHmmss_SSS'));

    filename = fullfile(results_dir, ...
        ['task2_tracking_', timestamp, '.mat']);

    save(filename, ...
        'conf', 'txbits', 'txsignal', 'rxsignal');

end


%% 6. Receiver comparison

methods = {'none', 'viterbi_viterbi'};

n_methods = numel(methods);

ber_global = zeros(n_methods, 1);

ber_block = zeros(Nd, n_methods);

ber_cumulative = zeros(Nd, n_methods);

error_free_blocks = zeros(n_methods, 1);

consecutive_correct = zeros(n_methods, 1);

blocks_below_target = zeros(n_methods, 1);

first_error_block = nan(n_methods, 1);

evm = zeros(n_methods, 1);


for i = 1:n_methods

    %% Change receiver algorithm only

    cfg = conf;

    cfg.phase_tracking.method = methods{i};

    fprintf('\nReceiver method: %s\n', methods{i});

    [rxbits, ~, rxinfo] = rxofdm(rxsignal, cfg);


    %% Global BER

    [ber_global(i), n_errors, berinfo] = ...
        compute_ber(txbits, rxbits);


    %% Organize errors by OFDM block

    error_matrix = reshape( ...
        berinfo.error_mask, bits_per_block, Nd);

    errors_per_block = sum(error_matrix, 1).';

    ber_block(:, i) = ...
        errors_per_block / bits_per_block;


    %% Cumulative BER

    ber_cumulative(:, i) = ...
        cumsum(errors_per_block) ...
        ./ (blocks.' * bits_per_block);


    %% Error-free blocks

    correct_blocks = errors_per_block == 0;

    error_free_blocks(i) = nnz(correct_blocks);

    idx = find(~correct_blocks, 1, 'first');

    if isempty(idx)

        consecutive_correct(i) = Nd;

    else

        first_error_block(i) = idx;

        consecutive_correct(i) = idx - 1;

    end


    %% Blocks satisfying the BER target

    blocks_below_target(i) = ...
        nnz(ber_block(:, i) < target_ber);


    %% EVM

    evm(i) = norm( ...
        rxinfo.A_hat(:) - txinfo.A_data(:)) ...
        / norm(txinfo.A_data(:));


    %% Save information for comparison

    if i == 1

        A_none = rxinfo.A_hat;

        H0 = rxinfo.H0;

        Z_data = rxinfo.Z_data;

    else

        A_vv = rxinfo.A_hat;

        H_vv = rxinfo.H;

        phaseinfo = rxinfo.phase_tracking;

        % Both receivers must process identical symbols.

        assert(isequal(Z_data, rxinfo.Z_data));

        assert(isequal(H0, rxinfo.H0));

    end


    %% Display results

    fprintf('Global BER: %.6f %%\n', ...
        100*ber_global(i));

    fprintf('Bit errors: %d / %d\n', ...
        n_errors, conf.nbits);

    fprintf('Error-free blocks: %d / %d\n', ...
        error_free_blocks(i), Nd);

    fprintf('Consecutive correct blocks: %d\n', ...
        consecutive_correct(i));

    fprintf('First erroneous block: %.0f\n', ...
        first_error_block(i));

    fprintf('Blocks below 1 percent BER: %d / %d\n', ...
        blocks_below_target(i), Nd);

    fprintf('EVM: %.4f %%\n', 100*evm(i));

    fprintf('Relative sync peak: %.6f\n', ...
        rxinfo.sync_relative_peak);

end


%% 7. Offline reference channel estimation

% IMPORTANT:
% The transmitted data are used ONLY for offline analysis.
% They are never provided to the receiver algorithms.

H_reference = Z_data ./ txinfo.A_data;

phase_reference = unwrap( ...
    angle([H0, H_reference]), [], 2);

phase_estimated = [
    angle(H0), phaseinfo.unwrapped_phase
];


%% 8. Phase ambiguity analysis

% Compare tracked channel with the data-aided
% reference channel.

phase_error = angle( ...
    H_vv .* conj(H_reference));

valid = phaseinfo.update_mask ...
      & (abs(H_reference) > 0);

% A phase discrepancy larger than 45 degrees
% indicates selection of an incorrect QPSK branch
% relative to the data-aided reference.

wrong_branch = valid ...
             & (abs(phase_error) > pi/4);

valid_counts = sum(valid, 1);

wrong_branch_fraction = nan(1, Nd);

has_valid = valid_counts > 0;

wrong_branch_fraction(has_valid) = ...
    sum(wrong_branch(:, has_valid), 1) ...
    ./ valid_counts(has_valid);


%% 9. Select an interesting subcarrier

% Select the carrier with the largest number
% of incorrect phase branch decisions.

[~, selected_carrier] = ...
    max(sum(wrong_branch, 2));

% If no ambiguity occurred, select the carrier
% with the largest observed phase excursion.

if ~any(wrong_branch(:))

    phase_excursion = ...
        max(phase_reference, [], 2) ...
        - min(phase_reference, [], 2);

    [~, selected_carrier] = max(phase_excursion);

end


%% 10. Summary table

results = table( ...
    string(methods(:)), ...
    100*ber_global, ...
    error_free_blocks, ...
    consecutive_correct, ...
    first_error_block, ...
    blocks_below_target, ...
    100*evm, ...
    'VariableNames', { ...
        'Method', ...
        'BER_percent', ...
        'ErrorFreeBlocks', ...
        'ConsecutiveCorrect', ...
        'FirstErrorBlock', ...
        'BlocksBelow1Percent', ...
        'EVM_percent' ...
    });

fprintf('\n====================================\n');
fprintf('TASK 2 - EXPERIMENT RESULTS\n');
fprintf('====================================\n\n');

disp(results);

fprintf('Selected diagnostic subcarrier: %d\n', ...
    selected_carrier);

fprintf('Maximum wrong-branch fraction: %.4f %%\n', ...
    100*max(wrong_branch_fraction, [], 'omitnan'));


%% 11. Save experiment results

if save_results

    save(filename, ...
        'results', ...
        'methods', ...
        'target_ber', ...
        'ber_global', ...
        'ber_block', ...
        'ber_cumulative', ...
        'H0', ...
        'H_reference', ...
        'H_vv', ...
        'phase_reference', ...
        'phase_estimated', ...
        'phase_error', ...
        'wrong_branch', ...
        'wrong_branch_fraction', ...
        'selected_carrier', ...
        '-append');

    fprintf('Results saved to:\n%s\n', filename);

end


%% 12. Performance plots

figure('Name', 'Task 2 - Phase Tracking');

tiledlayout(2, 3);


%% 12.1 BER per OFDM block

nexttile;

plot(blocks, 100*ber_block(:,1), ...
    '-o', 'LineWidth', 1.2);

hold on;

plot(blocks, 100*ber_block(:,2), ...
    '-o', 'LineWidth', 1.2);

yline(100*target_ber, '--r', 'Target');

xlabel('OFDM block index');
ylabel('BER [%]');

title('BER per OFDM block');

legend('Without tracking', ...
       'Viterbi-Viterbi', ...
       'Location', 'best');

grid on;


%% 12.2 Cumulative BER

nexttile;

plot(blocks, 100*ber_cumulative(:,1), ...
    'LineWidth', 1.5);

hold on;

plot(blocks, 100*ber_cumulative(:,2), ...
    'LineWidth', 1.5);

yline(100*target_ber, '--r', 'Target');

xlabel('OFDM block index');
ylabel('Cumulative BER [%]');

title('Cumulative BER');

legend('Without tracking', ...
       'Viterbi-Viterbi', ...
       'Location', 'best');

grid on;


%% 12.3 Without phase tracking

nexttile;

plot(real(A_none(:)), imag(A_none(:)), '.');

axis equal;
grid on;

xlabel('In-phase');
ylabel('Quadrature');

title(sprintf('No tracking: BER %.2f %%', ...
    100*ber_global(1)));


%% 12.4 With phase tracking

nexttile;

plot(real(A_vv(:)), imag(A_vv(:)), '.');

axis equal;
grid on;

xlabel('In-phase');
ylabel('Quadrature');

title(sprintf('V-V tracking: BER %.2f %%', ...
    100*ber_global(2)));


%% 12.5 Selected subcarrier phase evolution

nexttile;

m = selected_carrier;

plot(0:Nd, ...
    rad2deg(phase_reference(m,:)), ...
    'LineWidth', 1.5);

hold on;

plot(0:Nd, ...
    rad2deg(phase_estimated(m,:)), ...
    '--', 'LineWidth', 1.5);

xlabel('OFDM block index');
ylabel('Unwrapped phase [deg]');

title(sprintf('Phase evolution - Carrier %d', m));

legend('Data-aided reference', ...
       'Estimated phase', ...
       'Location', 'best');

grid on;


%% 12.6 Wrong phase branch fraction

nexttile;

plot(blocks, ...
    100*wrong_branch_fraction, ...
    '-o', 'LineWidth', 1.5);

xlabel('OFDM block index');
ylabel('Wrong phase branches [%]');

title('Phase ambiguity analysis');

ylim([0 100]);

grid on;


%% 13. Phase error heatmap

figure('Name', 'Task 2 - Phase Error Analysis');

imagesc(blocks, 1:N, rad2deg(phase_error));

axis xy;

clim([-180 180]);

colorbar;

xlabel('OFDM block index');
ylabel('Subcarrier index');

title('Phase error relative to reference [deg]');

%% 14. Cycle slip cause analysis

% Include the initial channel estimate
H_previous = [H0, H_reference(:,1:end-1)];

% Reference phase increment between consecutive blocks
delta_ref = angle(H_reference .* conj(H_previous));

delta_ref_deg = rad2deg(delta_ref);

% Valid consecutive observations
valid_pair = valid & ...
    [abs(H0) > 0, valid(:,1:end-1)];

% Detect violations of the unambiguous interval
limit_exceeded = valid_pair & ...
    (abs(delta_ref) > pi/4);

% Identify the selected ambiguity branch
branch = mod(round(phase_error / (pi/2)), 4);

previous_branch = [zeros(N,1), branch(:,1:end-1)];

% A cycle slip corresponds to a change of branch
slip_event = valid_pair & ...
    (branch ~= previous_branch);

%% Statistics

violations_per_block = sum(limit_exceeded, 1);

slips_per_block = sum(slip_event, 1);

first_violation = find( ...
    violations_per_block > 0, 1, 'first');

first_slip = find( ...
    slips_per_block > 0, 1, 'first');

fprintf('\nCYCLE SLIP ANALYSIS\n');

fprintf('First threshold violation: %d\n', ...
    first_violation);

fprintf('First cycle slip: %d\n', ...
    first_slip);

fprintf('Total threshold violations: %d\n', ...
    nnz(limit_exceeded));

fprintf('Total cycle slips: %d\n', ...
    nnz(slip_event));

fprintf('Coincident events: %d\n', ...
    nnz(limit_exceeded & slip_event));

%% Diagnostic plots

figure('Name', 'Cycle Slip Cause Analysis');

tiledlayout(2,1);

nexttile;

plot(blocks, delta_ref_deg(selected_carrier,:), ...
    '-o', 'LineWidth', 1.2);

hold on;

yline(45, '--r', '+45 deg');
yline(-45, '--r', '-45 deg');

xlabel('OFDM block index');
ylabel('Phase increment [deg]');

title(sprintf('Phase increment - Carrier %d', ...
    selected_carrier));

grid on;

nexttile;

plot(blocks, violations_per_block, ...
    '-o', 'LineWidth', 1.2);

hold on;

plot(blocks, slips_per_block, ...
    '--x', 'LineWidth', 1.2);

xlabel('OFDM block index');
ylabel('Number of subcarriers');

title('Phase threshold violations and cycle slips');

legend('Phase increment > 45 deg', ...
    'Cycle slip events', ...
    'Location', 'best');

grid on;
