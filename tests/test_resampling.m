
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

conf = default_config();

B = conf.ofdm.bandwidth;
Fs = conf.f_s;
fc = conf.f_c;
R = conf.ofdm.os_factor;


%% Test 1: Signal length and variable sampling rates

for bandwidth = [1000 2000 3000 4000]

    overrides = struct();
    overrides.ofdm.bandwidth = bandwidth;

    % Keep the preamble compatible with the lowpass
    overrides.sc.f_sym = 500;

    cfg = default_config(overrides);

    for L = [128 1000 4096]

        s = randn(L, 1) + 1j*randn(L, 1);

        s_os = ofdm_tx_resampling(s, cfg);

        r = ofdm_rx_resampling(s_os, cfg);

        assert(numel(s_os) == ...
            L * cfg.ofdm.os_factor);

        assert(isequal(size(r), [L 1]));

        assert(all(isfinite(r)));

    end

end

disp('PASS: Resampling lengths and variable bandwidth');


%% Test 2: Impulse response and sample alignment

L = 2048;

s = zeros(L, 1);

impulse_idx = floor(L/2);

s(impulse_idx) = 1;

s_os = ofdm_tx_resampling(s, conf);
r = ofdm_rx_resampling(s_os, conf);

[peak_gain, peak_idx] = max(abs(r));

delay = peak_idx - impulse_idx;

fprintf('Resampling peak gain: %.6f\n', peak_gain);
fprintf('Resampling delay: %d baseband samples\n', delay);

assert(peak_gain > 0);

assert(delay == 0, ...
    'Unexpected resampling delay.');

disp('PASS: Resampling sample alignment');


%% Test 3: Frequency response measurements

L = 4096;
t = (0:L-1).' / B;

frequencies = B * [-0.49 -0.4 -0.2 0 0.2 0.4 0.49];

guard = 256;

idx = (guard+1):(L-guard);

gains = zeros(size(frequencies));

fprintf('\nResampling frequency response:\n');

for i = 1:numel(frequencies)

    f = frequencies(i);

    s = exp(1j * 2*pi*f*t);

    s_os = ofdm_tx_resampling(s, conf);

    r = ofdm_rx_resampling(s_os, conf);

    % Estimate complex gain
    H = sum(conj(s(idx)).*r(idx)) ...
        / sum(abs(s(idx)).^2);

    gains(i) = H;

    residual = norm(r(idx) - H*s(idx)) ...
               / norm(r(idx));

    fprintf(['f = %7.1f Hz | Gain = %8.4f dB' ...
             ' | Residual = %.6f\n'], ...
        f, 20*log10(abs(H)), residual);

    assert(isfinite(H) && abs(H) > eps);
    assert(isfinite(residual));

end

disp('DONE: Frequency response measured');


%% Test 4: Complete OFDM audio chain

normalizations = {'unitary', 'standard'};

for N = [256 512]

    for i = 1:numel(normalizations)

        overrides = struct();

        overrides.ofdm.ncarrier = N;
        overrides.ofdm.cplen = N/2;
        overrides.ofdm.n_data_symbols = 10;

        overrides.ofdm.fft_normalization = ...
            normalizations{i};

        cfg = default_config(overrides);

        C = cfg.ofdm.cplen;
        Nt = cfg.ofdm.n_training_symbols;

        normalization = cfg.ofdm.fft_normalization;

        scheme = cfg.modulation.scheme;

        %% Transmitter: OFDM baseband

        bits = randi([0 1], cfg.nbits, 1);

        symbols = map_bits(bits, scheme);

        A_data = reshape(symbols, N, []);

        A_train = generate_training(cfg);

        A = [A_train, A_data];

        s = ofdm_modulate(A, C, normalization);

        %% Add guards for filter transients

        pad = N;

        s_padded = [
            zeros(pad, 1);
            s;
            zeros(pad, 1)
        ];

        %% Audio transmitter

        s_os = ofdm_tx_resampling(s_padded, cfg);

        x = upconvert(s_os, cfg.f_c, cfg.f_s);

        % Ensure valid audio amplitude
        x = cfg.audio.peak_limit * x / max(abs(x));

        %% Ideal audio channel

        y = x;

        %% Audio receiver

        r_os = downconvert(y, cfg.f_c, cfg.f_s);

        cutoff = 0.75 * cfg.ofdm.bandwidth;

        r_os = ofdmlowpass(r_os, cfg, cutoff);

        r = ofdm_rx_resampling(r_os, cfg);

        %% Remove guards

        assert(numel(r) == numel(s_padded));

        r = r(pad+1 : pad+numel(s));

        %% OFDM receiver

        Z = ofdm_demodulate(r, N, C, normalization);

        Z_train = Z(:, 1:Nt);
        Z_data = Z(:, Nt+1:end);

        H0 = estimate_channel( ...
            Z_train, A_train, ...
            cfg.channel_estimation.method);

        H = track_phase( ...
            Z_data, H0, cfg.phase_tracking);

        A_hat = equalize_channel( ...
            Z_data, H, cfg.equalization);

        bits_hat = demap_bits(A_hat(:), scheme);

        %% Performance metrics

        ber = mean(bits ~= bits_hat);

        evm = norm(A_hat(:) - A_data(:)) ...
              / norm(A_data(:));

        fprintf(['N = %d | FFT = %s | BER = %.6f' ...
                 ' | EVM = %.4f %%\n'], ...
            N, normalization, ber, 100*evm);

        assert(ber < 0.01, ...
            'Excessive BER in ideal audio chain.');

    end

end

disp('PASS: Complete OFDM audio chain');

disp('All resampling tests passed.');
