
% Wireless Receivers: Algorithms and Architectures
% Acoustic OFDM Transmission Framework

clear;
close all;
clc;

%% 1. Initialize project

root = fileparts(mfilename('fullpath'));

addpath(genpath(root));


%% 2. Experiment configuration

overrides = struct();

% Transmission mode: 'emulator' or 'audio'
overrides.audiosystem = 'emulator';

% Channel emulator settings
overrides.emulator_idx = 1;
overrides.emulator_snr = 100;

% OFDM parameters
overrides.ofdm.ncarrier = 512;
overrides.ofdm.cplen = 256;
overrides.ofdm.n_data_symbols = 50;
overrides.ofdm.bandwidth = 2000;

overrides.ofdm.fft_normalization = 'unitary';

% Modulation
overrides.modulation.scheme = 'QPSK';

% Receiver algorithms
overrides.channel_estimation.method = 'ls';
overrides.equalization.method = 'zf';
overrides.phase_tracking.method = 'none';

% Diagnostics
overrides.debug.level = 'full';

% Reproducibility
overrides.experiment.seed = 1;

% Experiment options
save_capture = false;
show_plots = true;

%% Build complete configuration

conf = default_config(overrides);

rng(conf.experiment.seed);


%% 3. Display experiment settings

fprintf('====================================\n');
fprintf('ACOUSTIC OFDM TRANSMISSION\n');
fprintf('====================================\n');

fprintf('Mode: %s\n', conf.audiosystem);

if strcmp(conf.audiosystem, 'emulator')

    fprintf('Channel ID: %d\n', conf.emulator_idx);

    fprintf('Emulator SNR: %.2f dB\n', ...
        conf.emulator_snr);

end

fprintf('Modulation: %s\n', ...
    conf.modulation.scheme);

fprintf('Subcarriers: %d\n', ...
    conf.ofdm.ncarrier);

fprintf('Cyclic prefix: %d samples\n', ...
    conf.ofdm.cplen);

fprintf('OFDM bandwidth: %d Hz\n', ...
    conf.ofdm.bandwidth);

fprintf('Payload bits: %d\n', conf.nbits);

fprintf('Phase tracking: %s\n\n', ...
    conf.phase_tracking.method);


%% 4. Generate random payload

txbits = randi([0 1], conf.nbits, 1);


%% 5. Transmitter

disp('Generating transmitted signal...');

[txsignal, ~, txinfo] = txofdm(txbits, conf);


%% 6. Add silence padding

pad_samples = round( ...
    conf.audio.pad_seconds * conf.f_s);

tx_mono = [
    zeros(pad_samples, 1);
    txsignal;
    zeros(pad_samples, 1)
];

% Preserve the original stereo audio interface:
% signal on the left channel, silence on the right.

rawtxsignal = [
    tx_mono, zeros(size(tx_mono))
];


%% 7. Channel

switch conf.audiosystem

    case 'emulator'

        disp('Running channel emulator...');

        rxsignal = channel_emulator( ...
            rawtxsignal(:,1), conf);


    case 'audio'

        disp('Starting acoustic transmission...');

        % Save transmitted audio for inspection
        audiowrite(fullfile(root, 'out.wav'), ...
            rawtxsignal, conf.f_s);

        playobj = audioplayer( ...
            rawtxsignal, conf.f_s, conf.bitsps);

        recobj = audiorecorder( ...
            conf.f_s, conf.bitsps, 1);

        record(recobj);

        try

            pause(2);

            disp('Recording...');

            playblocking(playobj);

            pause(2);

            stop(recobj);

        catch ME

            stop(recobj);
            rethrow(ME);

        end

        % Return normalized double-precision samples
        rxsignal = getaudiodata(recobj, 'double');

        disp('Recording ended.');


    otherwise

        error('Unsupported audio system.');

end

rxsignal = rxsignal(:);


%% 8. Optional capture saving

% Save BEFORE decoding, so a failed receiver does not
% cause the recorded signal to be lost.

if save_capture

    capture_dir = fullfile( ...
        root, 'experiments', 'captures');

    if ~exist(capture_dir, 'dir')
        mkdir(capture_dir);
    end

    capture_file = [tempname(capture_dir), '.mat'];

    save(capture_file, ...
        'conf', ...
        'txbits', ...
        'txsignal', ...
        'rxsignal');

    fprintf('Capture saved: %s\n', capture_file);

end


%% 9. Receiver

disp('Decoding received signal...');

[rxbits, ~, rxinfo] = rxofdm(rxsignal, conf);


%% 10. Performance evaluation

[ber, n_errors, berinfo] = ...
    compute_ber(txbits, rxbits);

res.ber = ber;
res.biterrors = n_errors;
res.nbits = numel(txbits);

res.frame_duration = numel(txsignal) / conf.f_s;

res.recording_duration = numel(rxsignal) / conf.f_s;

% True EVM requires transmitted symbol references.

if isfield(txinfo, 'A_data') && ...
        isfield(rxinfo, 'A_hat')

    res.evm = norm( ...
        rxinfo.A_hat(:) - txinfo.A_data(:)) ...
        / norm(txinfo.A_data(:));

end


%% 11. Display results

fprintf('\n====================================\n');
fprintf('TRANSMISSION RESULTS\n');
fprintf('====================================\n');

fprintf('Frame duration: %.4f s\n', ...
    res.frame_duration);

fprintf('Recording duration: %.4f s\n', ...
    res.recording_duration);

fprintf('Transmitted bits: %d\n', res.nbits);

fprintf('Bit errors: %d\n', res.biterrors);

fprintf('BER: %.8f\n', res.ber);

fprintf('BER: %.4f %%\n', 100*res.ber);

if isfield(res, 'evm')

    fprintf('EVM: %.4f %%\n', 100*res.evm);

end

if isfield(rxinfo, 'frame_start')

    fprintf('Detected frame start: %d samples\n', ...
        rxinfo.frame_start);

    fprintf('Relative sync peak: %.6f\n', ...
        rxinfo.sync_relative_peak);

    fprintf('Invalid equalizer symbols: %d\n', ...
        rxinfo.invalid_equalizer_symbols);

end

if isfield(txinfo, 'audio_papr_db')

    fprintf('Audio PAPR: %.2f dB\n', ...
        txinfo.audio_papr_db);

end

if res.ber < 0.01

    disp('PASS: BER below 1 percent.');

else

    disp('FAIL: BER is not below 1 percent.');

end


%% 12. Diagnostic plots

if show_plots && ...
        isfield(rxinfo, 'A_hat') && ...
        isfield(rxinfo, 'sync')

    figure('Name', 'OFDM Transmission Results');

    tiledlayout(2, 3);


    %% Transmitted waveform

    nexttile;

    t_tx = (0:numel(tx_mono)-1).' / conf.f_s;

    plot(t_tx, tx_mono);

    xlabel('Time [s]');
    ylabel('Amplitude');
    title('Transmitted audio');

    grid on;


    %% Received waveform

    nexttile;

    t_rx = (0:numel(rxsignal)-1).' / conf.f_s;

    plot(t_rx, rxsignal);

    xlabel('Time [s]');
    ylabel('Amplitude');
    title('Received audio');

    grid on;


    %% Synchronization metric

    nexttile;

    t_sync = (0:numel(rxinfo.sync.scores)-1).' ...
        / conf.f_s;

    plot(t_sync, rxinfo.sync.scores);

    hold on;

    xline((rxinfo.frame_start-1)/conf.f_s, ...
        '--r', 'Detected start');

    yline(rxinfo.sync_threshold, ...
        '--k', 'Threshold');

    xlabel('Time [s]');
    ylabel('GLRT metric');
    title('Frame synchronization');

    grid on;


    %% Estimated channel magnitude

    nexttile;

    N = conf.ofdm.ncarrier;

    B = conf.ofdm.bandwidth;

    f = (-floor(N/2):ceil(N/2)-1).' * B/N;

    H_db = 20*log10(max(abs(rxinfo.H0), eps));

    plot(f, fftshift(H_db));

    xlabel('Baseband frequency [Hz]');
    ylabel('Magnitude [dB]');
    title('Estimated channel magnitude');

    grid on;


    %% Received constellation before equalization

    nexttile;

    plot(real(rxinfo.Z_data(:)), ...
         imag(rxinfo.Z_data(:)), '.');

    xlabel('In-phase');
    ylabel('Quadrature');
    title('Before equalization');

    axis equal;
    grid on;


    %% Equalized constellation

    nexttile;

    plot(real(rxinfo.A_hat(:)), ...
         imag(rxinfo.A_hat(:)), '.');

    hold on;

    spec = modulation_spec(conf.modulation.scheme);

    plot(real(spec.points), ...
         imag(spec.points), ...
         'rx', 'MarkerSize', 10, 'LineWidth', 2);

    xlabel('In-phase');
    ylabel('Quadrature');
    title('After equalization');

    axis equal;
    grid on;

end
