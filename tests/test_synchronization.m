
clear;
clc;

%% Project initialization

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

conf = default_config();

tol = 1e-10;

%% Generate known preamble

p = generate_preamble(conf);

% Keep the original pulse-shaped preamble.
% No additional normalization is required.

Ep = sum(abs(p).^2);

fprintf('Preamble length: %d samples\n', numel(p));
fprintf('Preamble energy: %.6f\n', Ep);
fprintf('Detection threshold: %.6f\n\n', ...
    conf.frame_sync.min_score * Ep);


%% Test 1: Unknown frame delay

for delay = [0 127 4800 54321]

    r = [
        zeros(delay, 1);
        p;
        zeros(1000, 1)
    ];

    [start_idx, info] = frame_sync( ...
        r, p, conf.frame_sync);

    % Verify synchronization position
    assert(start_idx == delay + 1);

    % The theoretical GLRT maximum is Ep
    assert(abs(info.peak_score / Ep - 1) < tol);

    % Verify detection threshold
    assert(abs(info.threshold / Ep ...
        - conf.frame_sync.min_score) < tol);

end

disp('PASS: Unknown frame delay');


%% Test 2: Attenuation and phase rotation

delay = 12347;

for amplitude = [0.01 0.5 2]

    for phase = [0 pi/4 pi/2 pi]

        gain = amplitude * exp(1j*phase);

        r = [
            zeros(delay, 1);
            gain*p;
            zeros(1000, 1)
        ];

        [start_idx, info] = frame_sync( ...
            r, p, conf.frame_sync);

        % Timing invariance
        assert(start_idx == delay + 1);

        % GLRT metric is invariant to complex gain
        assert(abs(info.peak_score / Ep - 1) < tol);

        % Verify estimated complex channel coefficient
        assert(abs(info.estimated_gain - gain) < tol);

    end

end

disp('PASS: Attenuation and phase invariance');


%% Test 3: Additive noise

delay = 17321;

gain = 0.5 * exp(1j*pi/3);

r_clean = [
    zeros(delay, 1);
    gain*p;
    zeros(10000, 1)
];

snr_db = 10;

signal_power = mean(abs(gain*p).^2);

noise_power = signal_power / 10^(snr_db/10);

noise = sqrt(noise_power/2) * ...
    (randn(size(r_clean)) + 1j*randn(size(r_clean)));

r = r_clean + noise;

[start_idx, info] = frame_sync( ...
    r, p, conf.frame_sync);

timing_error = start_idx - (delay + 1);

fprintf('\nNoisy channel:\n');

fprintf('SNR: %.2f dB\n', snr_db);

fprintf('GLRT peak: %.6f\n', ...
    info.peak_score);

fprintf('GLRT threshold: %.6f\n', ...
    info.threshold);

fprintf('Relative peak score: %.6f\n', ...
    info.peak_score / Ep);

fprintf('Timing error: %d samples\n', ...
    timing_error);

assert(abs(timing_error) <= 6);

assert(info.peak_score > info.threshold);

disp('PASS: Synchronization with additive noise');


%% Test 4: Synthetic multipath channel

delay = 12000;

r_clean = [
    zeros(delay, 1);
    p;
    zeros(10000, 1)
];

% Direct path and two weaker reflections

h = zeros(301, 1);

h(1) = 1;
h(138) = 0.2 * exp(1j*pi/3);
h(301) = 0.12 * exp(-1j*pi/4);

r = filter(h, 1, r_clean);

[start_idx, info] = frame_sync( ...
    r, p, conf.frame_sync);

timing_error = start_idx - (delay + 1);

fprintf('\nMultipath channel:\n');

fprintf('GLRT peak: %.6f\n', ...
    info.peak_score);

fprintf('Relative peak score: %.6f\n', ...
    info.peak_score / Ep);

fprintf('Timing error: %d samples\n', ...
    timing_error);

% Coarse synchronization criterion

assert(abs(timing_error) <= conf.sc.os_factor);

assert(info.peak_score > info.threshold);

disp('PASS: Multipath coarse synchronization');


%% Test 5: Frame extraction

s = randn(4096, 1) + 1j*randn(4096, 1);

[frame, tx_layout, txinfo] = build_frame(p, s);

delay = 7891;

gain = 0.7 * exp(1j*pi/5);

r = [
    zeros(delay, 1);
    gain*frame;
    zeros(1000, 1)
];

start_idx = frame_sync(r, p, conf.frame_sync);

% Receiver independently reconstructs expected lengths

layout = struct();

layout.preamble_length = numel(p);
layout.ofdm_length = numel(s);

[s_rx, info] = extract_frame(r, start_idx, layout);

expected = gain * txinfo.ofdm_gain * s;

assert(start_idx == delay + 1);

assert(numel(s_rx) == numel(s));

assert(max(abs(s_rx - expected)) < tol);

assert(info.ofdm_start == ...
    delay + tx_layout.ofdm_start);

disp('PASS: Frame extraction');


%% Test 6a: Noise-only recording

r = randn(50000, 1) + 1j*randn(50000, 1);

rejected = false;

try

    frame_sync(r, p, conf.frame_sync);

catch ME

    rejected = strcmp(ME.identifier, ...
        'frame_sync:NoDetection');

end

assert(rejected);

disp('PASS: Noise-only recording rejected');


%% Test 6b: Incomplete recording

rejected = false;

try

    extract_frame(frame(1:end-100), 1, layout);

catch ME

    rejected = strcmp(ME.identifier, ...
        'extract_frame:IncompleteFrame');

end

assert(rejected);

disp('PASS: Incomplete frame rejected');


%% Test 6c: Zero-energy received signal

r = zeros(numel(p) + 1000, 1);

rejected = false;

try

    frame_sync(r, p, conf.frame_sync);

catch ME

    rejected = strcmp(ME.identifier, ...
        'frame_sync:NoDetection');

end

assert(rejected);

disp('PASS: Zero-energy recording rejected');


%% Test 7: Complete synchronized audio chain

overrides = struct();

overrides.ofdm.ncarrier = 256;
overrides.ofdm.cplen = 128;
overrides.ofdm.n_data_symbols = 10;

cfg = default_config(overrides);

N = cfg.ofdm.ncarrier;
C = cfg.ofdm.cplen;
Nt = cfg.ofdm.n_training_symbols;

scheme = cfg.modulation.scheme;
normalization = cfg.ofdm.fft_normalization;


%% 7.1 Transmitter

bits = randi([0 1], cfg.nbits, 1);

symbols = map_bits(bits, scheme);

A_data = reshape(symbols, N, []);

A_train = generate_training(cfg);

A = [A_train, A_data];

s_bb = ofdm_modulate(A, C, normalization);

s_os = ofdm_tx_resampling(s_bb, cfg);

p_tx = generate_preamble(cfg);

frame = build_frame(p_tx, s_os);

x = upconvert(frame, cfg.f_c, cfg.f_s);

% Audio peak normalization

x = cfg.audio.peak_limit * x / max(abs(x));


%% 7.2 Synthetic audio channel

delay = 12347;

channel_gain = 0.5;

y_clean = [
    zeros(delay, 1);
    channel_gain*x;
    zeros(cfg.f_s, 1)
];

snr_db = 25;

signal_power = mean(abs(channel_gain*x).^2);

noise_power = signal_power / 10^(snr_db/10);

y = y_clean + sqrt(noise_power)*randn(size(y_clean));


%% 7.3 Receiver front-end

r = downconvert(y, cfg.f_c, cfg.f_s);

r = ofdmlowpass( ...
    r, cfg, 0.75*cfg.ofdm.bandwidth);


%% 7.4 Independent reference generation

p_rx = generate_preamble(cfg);

A_train_rx = generate_training(cfg);

layout = struct();

layout.preamble_length = numel(p_rx);

layout.ofdm_length = ...
    cfg.ofdm.total_bb_samples * cfg.ofdm.os_factor;


%% 7.5 Synchronization and extraction

[start_idx, syncinfo] = frame_sync( ...
    r, p_rx, cfg.frame_sync);

[s_rx, extractinfo] = extract_frame( ...
    r, start_idx, layout);


%% 7.6 OFDM demodulation

r_bb = ofdm_rx_resampling(s_rx, cfg);

assert(numel(r_bb) == cfg.ofdm.total_bb_samples);

Z = ofdm_demodulate(r_bb, N, C, normalization);

Z_train = Z(:, 1:Nt);
Z_data = Z(:, Nt+1:end);


%% 7.7 Channel processing

H0 = estimate_channel( ...
    Z_train, A_train_rx, ...
    cfg.channel_estimation.method);

H = track_phase( ...
    Z_data, H0, cfg.phase_tracking);

[A_hat, eqinfo] = equalize_channel( ...
    Z_data, H, cfg.equalization);

bits_hat = demap_bits(A_hat(:), scheme);


%% 7.8 Performance evaluation

ber = mean(bits ~= bits_hat);

evm = norm(A_hat(:) - A_data(:)) ...
    / norm(A_data(:));

timing_error = start_idx - (delay + 1);

fprintf('\nComplete synchronized audio chain:\n');

fprintf('Expected frame start: %d\n', ...
    delay + 1);

fprintf('Detected frame start: %d\n', ...
    start_idx);

fprintf('Timing error: %d samples\n', ...
    timing_error);

fprintf('GLRT peak: %.6f\n', ...
    syncinfo.peak_score);

fprintf('GLRT threshold: %.6f\n', ...
    syncinfo.threshold);

fprintf('Relative peak score: %.6f\n', ...
    syncinfo.peak_score / syncinfo.preamble_energy);

fprintf('Invalid equalizer symbols: %d\n', ...
    eqinfo.n_invalid);

fprintf('BER: %.6f\n', ber);

fprintf('EVM: %.4f %%\n', 100*evm);

assert(abs(timing_error) <= 6);

assert(syncinfo.peak_score > syncinfo.threshold);

assert(ber < 0.01);

disp('PASS: Complete synchronized audio chain');


%% Test 8: Direct GLRT formula verification

% Compare the FFT-based implementation with the
% direct mathematical definition from Topic 2.

p_small = [1; -1; 1; 1; -1];

r_small = [
    0.1;
    0.2;
    2*p_small*exp(1j*pi/3);
    0.3;
    0.1
];

[~, info_glrt] = frame_sync( ...
    r_small, p_small, conf.frame_sync);

Lp = numel(p_small);
Lr = numel(r_small);

expected_scores = zeros(Lr-Lp+1, 1);

expected_correlation = zeros(Lr-Lp+1, 1);

expected_energy = zeros(Lr-Lp+1, 1);

for k = 1:Lr-Lp+1

    window = r_small(k:k+Lp-1);

    C_direct = p_small' * window;

    Er_direct = sum(abs(window).^2);

    expected_correlation(k) = C_direct;

    expected_energy(k) = Er_direct;

    if Er_direct > 0

        expected_scores(k) = ...
            abs(C_direct)^2 / Er_direct;

    end

end

% Verify the matched filter output

assert(max(abs(info_glrt.correlation ...
    - expected_correlation)) < tol);

% Verify the received sliding-window energy

assert(max(abs(info_glrt.received_energy ...
    - expected_energy)) < tol);

% Verify the complete GLRT metric

assert(max(abs(info_glrt.scores ...
    - expected_scores)) < tol);

assert(info_glrt.start_idx == 3);

assert(abs(info_glrt.peak_score ...
    - sum(abs(p_small).^2)) < tol);

disp('PASS: Direct GLRT formula verification');


%% Test 9: Preamble reference scaling

% Changing the amplitude of the known reference
% scales the GLRT metric and threshold equally.

p_small = [1; -1; 1; 1; -1];

r_small = [
    0.1;
    0.2;
    p_small;
    0.3;
    0.1
];

[idx_ref, info_ref] = frame_sync( ...
    r_small, p_small, conf.frame_sync);

for amplitude = [0.1 2 10]

    p_scaled = amplitude * p_small;

    [idx_scaled, info_scaled] = frame_sync( ...
        r_small, p_scaled, conf.frame_sync);

    expected_scale = amplitude^2;

    % Timing must remain unchanged

    assert(idx_scaled == idx_ref);

    % GLRT metric scales with preamble energy

    assert(max(abs( ...
        info_scaled.scores / expected_scale ...
        - info_ref.scores)) < tol);

    % Threshold must scale in the same way

    assert(abs( ...
        info_scaled.threshold / expected_scale ...
        - info_ref.threshold) < tol);

end

disp('PASS: Preamble reference scaling');


%% Test 10: Variable preamble dimensions

for Np = [50 127 500]

    for symbol_rate = [500 1000 2000]

        overrides = struct();

        overrides.sc.nsyms = Np;
        overrides.sc.f_sym = symbol_rate;

        cfg_var = default_config(overrides);

        p_var = generate_preamble(cfg_var);

        Ep_var = sum(abs(p_var).^2);

        delay_var = 1234;

        gain_var = 0.4 * exp(1j*pi/3);

        r_var = [
            zeros(delay_var, 1);
            gain_var*p_var;
            zeros(1000, 1)
        ];

        [idx_var, info_var] = frame_sync( ...
            r_var, p_var, cfg_var.frame_sync);

        assert(idx_var == delay_var + 1);

        assert(abs(info_var.peak_score ...
            / Ep_var - 1) < tol);

        assert(numel(info_var.scores) == ...
            numel(r_var) - numel(p_var) + 1);

        assert(abs(info_var.threshold / Ep_var ...
            - cfg_var.frame_sync.min_score) < tol);

    end

end

disp('PASS: Variable preamble dimensions');


%% Final result

fprintf('\n');
disp('All synchronization tests passed.');


%% Optional diagnostic plots

% Enable for visual debugging

show_plots = true;

if show_plots

    figure('Name', 'Frame Synchronization Diagnostics');

    tiledlayout(3, 1);

    % Matched filter output

    nexttile;

    plot(abs(syncinfo.correlation));

    hold on;

    xline(syncinfo.start_idx, '--r', ...
        'Detected start');

    xlabel('Sample index');
    ylabel('|C[k]|');

    title('Matched filter output');

    grid on;


    % Received window energy

    nexttile;

    plot(syncinfo.received_energy);

    hold on;

    xline(syncinfo.start_idx, '--r');

    xlabel('Sample index');
    ylabel('E_r[k]');

    title('Sliding-window received energy');

    grid on;


    % GLRT detection metric

    nexttile;

    plot(syncinfo.scores);

    hold on;

    xline(syncinfo.start_idx, '--r', ...
        'Detected start');

    yline(syncinfo.threshold, '--k', ...
        'Threshold');

    xlabel('Sample index');

    ylabel('|C[k]|^2 / E_r[k]');

    title('GLRT detection metric');

    grid on;

end
