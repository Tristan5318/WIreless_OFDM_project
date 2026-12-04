
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

tol = 1e-12;


%% Test 1: Complete transceiver with default configuration

conf_tx = default_config();

% Receiver builds its own configuration
conf_rx = default_config();

txbits = randi([0 1], conf_tx.nbits, 1);

[txsignal, conf_tx_out, txinfo] = ...
    txofdm(txbits, conf_tx);

%% Verify transmitter output

assert(isreal(txsignal));

assert(iscolumn(txsignal));

assert(all(isfinite(txsignal)));

assert(max(abs(txsignal)) <= ...
    conf_tx.audio.peak_limit + tol);

assert(isequal(conf_tx_out, conf_tx));

%% Ideal audio channel with unknown delay

delay = 12347;

rxsignal = [
    zeros(delay, 1);
    0.5 * txsignal;
    zeros(conf_tx.f_s, 1)
];

%% Receiver

[rxbits, conf_rx_out, rxinfo] = ...
    rxofdm(rxsignal, conf_rx);

assert(isequal(conf_rx_out, conf_rx));

assert(numel(rxbits) == numel(txbits));

ber = mean(txbits ~= rxbits);

timing_error = rxinfo.frame_start - (delay+1);

fprintf('Default configuration:\n');

fprintf('Payload bits: %d\n', numel(txbits));

fprintf('Frame duration: %.4f s\n', txinfo.duration);

fprintf('Audio peak: %.4f\n', txinfo.peak_after);

fprintf('Audio PAPR: %.2f dB\n', txinfo.audio_papr_db);

fprintf('Timing error: %d samples\n', timing_error);

fprintf('Relative sync peak: %.6f\n', ...
    rxinfo.sync_relative_peak);

fprintf('BER: %.6f\n\n', ber);

assert(abs(timing_error) <= 6);

assert(ber < 0.01);

disp('PASS: Complete default transceiver');


%% Test 2: Variable system configurations

schemes = {'BPSK', 'QPSK'};

normalizations = {'unitary', 'standard'};

for N = [128 256]

    for i = 1:numel(schemes)

        for j = 1:numel(normalizations)

            overrides = struct();

            overrides.ofdm.ncarrier = N;
            overrides.ofdm.cplen = N/2;
            overrides.ofdm.n_data_symbols = 10;

            overrides.modulation.scheme = schemes{i};

            overrides.ofdm.fft_normalization = ...
                normalizations{j};

            overrides.debug.level = 'none';

            conf_tx = default_config(overrides);

            conf_rx = default_config(overrides);

            txbits = randi([0 1], conf_tx.nbits, 1);

            txsignal = txofdm(txbits, conf_tx);

            delay = randi([1000 20000]);

            rxsignal = [
                zeros(delay, 1);
                0.3 * txsignal;
                zeros(conf_tx.f_s, 1)
            ];

            rxbits = rxofdm(rxsignal, conf_rx);

            assert(numel(rxbits) == numel(txbits));

            ber = mean(txbits ~= rxbits);

            fprintf(['N = %d | Mod = %s | ' ...
                     'FFT = %s | BER = %.6f\n'], ...
                N, schemes{i}, normalizations{j}, ber);

            assert(ber < 0.01);

        end

    end

end

disp('PASS: Variable transceiver configurations');


%% Test 3: Debugging levels

overrides = struct();

overrides.ofdm.ncarrier = 256;
overrides.ofdm.cplen = 128;
overrides.ofdm.n_data_symbols = 10;

overrides.debug.level = 'full';

conf_full = default_config(overrides);

txbits = randi([0 1], conf_full.nbits, 1);

[txsignal, ~, txinfo_full] = ...
    txofdm(txbits, conf_full);

rxsignal = [
    zeros(12347, 1);
    txsignal;
    zeros(conf_full.f_s, 1)
];

[rxbits_full, ~, rxinfo_full] = ...
    rxofdm(rxsignal, conf_full);

%% Full diagnostics

assert(isfield(txinfo_full, 'A_data'));
assert(isfield(txinfo_full, 's_bb'));

assert(isfield(rxinfo_full, 'A_hat'));
assert(isfield(rxinfo_full, 'Z_data'));
assert(isfield(rxinfo_full, 'sync'));
assert(isfield(rxinfo_full, 'H'));

assert(isequal(size(rxinfo_full.A_hat), ...
    size(txinfo_full.A_data)));

%% Summary diagnostics

overrides.debug.level = 'summary';

conf_summary = default_config(overrides);

[txsignal_summary, ~, txinfo_summary] = ...
    txofdm(txbits, conf_summary);

[rxbits_summary, ~, rxinfo_summary] = ...
    rxofdm(rxsignal, conf_summary);

assert(isfield(txinfo_summary, 'duration'));

assert(isfield(rxinfo_summary, 'sync_peak'));

assert(isfield(rxinfo_summary, 'H0'));

assert(~isfield(txinfo_summary, 'A_data'));

assert(~isfield(rxinfo_summary, 'r_filtered'));

assert(~isfield(rxinfo_summary, 'sync'));

%% No diagnostics

overrides.debug.level = 'none';

conf_none = default_config(overrides);

[txsignal_none, ~, txinfo_none] = ...
    txofdm(txbits, conf_none);

[rxbits_none, ~, rxinfo_none] = ...
    rxofdm(rxsignal, conf_none);

assert(isempty(fieldnames(txinfo_none)));
assert(isempty(fieldnames(rxinfo_none)));

%% Debugging must not affect signal processing

assert(isequal(txsignal, txsignal_summary));

assert(isequal(txsignal, txsignal_none));

assert(isequal(rxbits_full, rxbits_summary));

assert(isequal(rxbits_full, rxbits_none));

disp('PASS: Debugging levels and signal invariance');


%% Test 4: EVM and full diagnostics

evm = norm(rxinfo_full.A_hat(:) ...
    - txinfo_full.A_data(:)) ...
    / norm(txinfo_full.A_data(:));

ber = mean(txbits ~= rxbits_full);

fprintf('\nFull diagnostics test:\n');

fprintf('BER: %.6f\n', ber);

fprintf('EVM: %.4f %%\n', 100*evm);

fprintf('Invalid equalizer symbols: %d\n', ...
    rxinfo_full.invalid_equalizer_symbols);

assert(ber < 0.01);

assert(isfinite(evm));

disp('PASS: Full diagnostics and performance metrics');


%% Test 5: Invalid payload length

rejected = false;

try

    txofdm(zeros(conf_full.nbits-1, 1), ...
        conf_full);

catch

    rejected = true;

end

assert(rejected);

disp('PASS: Invalid payload length rejected');


%% Test 6: No transmitted frame

rejected = false;

try

    rxofdm(zeros(2*conf_full.f_s, 1), ...
        conf_full);

catch ME

    rejected = strcmp(ME.identifier, ...
        'frame_sync:NoDetection');

end

assert(rejected);

disp('PASS: Missing frame rejected');


%% Final result

fprintf('\n');

disp('All transceiver tests passed.');


%% Optional diagnostic plots

show_plots = true;

if show_plots

    figure('Name', 'Transceiver Diagnostics');

    tiledlayout(2, 2);

    %% Transmitted constellation

    nexttile;

    plot(real(txinfo_full.A_data(:)), ...
         imag(txinfo_full.A_data(:)), '.');

    axis equal;
    grid on;

    xlabel('In-phase');
    ylabel('Quadrature');

    title('Transmitted constellation');

    %% Equalized constellation

    nexttile;

    plot(real(rxinfo_full.A_hat(:)), ...
         imag(rxinfo_full.A_hat(:)), '.');

    axis equal;
    grid on;

    xlabel('In-phase');
    ylabel('Quadrature');

    title('Equalized constellation');

    %% Channel magnitude

    nexttile;

    N = conf_full.ofdm.ncarrier;

    B = conf_full.ofdm.bandwidth;

    f = (-floor(N/2):ceil(N/2)-1).' * B/N;

    H_db = 20*log10(max(abs(rxinfo_full.H0), eps));

    plot(f, fftshift(H_db));

    xlabel('Baseband frequency [Hz]');
    ylabel('|H| [dB]');

    title('Estimated effective channel');

    grid on;

    %% Synchronization metric

    nexttile;

    plot(rxinfo_full.sync.scores);

    hold on;

    xline(rxinfo_full.frame_start, '--r');

    yline(rxinfo_full.sync_threshold, '--k');

    xlabel('Sample index');
    ylabel('GLRT metric');

    title('Frame synchronization');

    grid on;

end
