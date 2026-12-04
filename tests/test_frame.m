
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

tol = 1e-12;

conf = default_config();


%% Test 1: Reproducible preamble

state_before = rng;

[p1, info1] = generate_preamble(conf);
[p2, info2] = generate_preamble(conf);

state_after = rng;

assert(isequal(p1, p2));

assert(isequal(info1.bits, info2.bits));

assert(isequal(state_before, state_after));

assert(isreal(p1));

disp('PASS: Reproducible preamble');


%% Test 2: Preamble lengths and pulse shaping

for Np = [1 50 127 500]

    for symbol_rate = [500 1000 2000]

        overrides = struct();

        overrides.sc.nsyms = Np;
        overrides.sc.f_sym = symbol_rate;

        cfg = default_config(overrides);

        [p, info] = generate_preamble(cfg);

        R = cfg.sc.os_factor;

        expected_length = Np*R ...
            + numel(cfg.sc.txpulse) - 1;

        assert(isequal(size(p), ...
            [expected_length 1]));

        assert(numel(info.upsampled) == Np*R);

        assert(nnz(info.upsampled) == Np);

        assert(isequal( ...
            info.upsampled(1:R:end), ...
            info.symbols));

        assert(all(isfinite(p)));

    end

end

disp('PASS: Preamble variable dimensions');


%% Test 3: Single-symbol pulse shaping

overrides = struct();
overrides.sc.nsyms = 1;

cfg = default_config(overrides);

[p, info] = generate_preamble(cfg);

Lg = numel(cfg.sc.txpulse);

expected = info.symbols * cfg.sc.txpulse;

assert(max(abs(p(1:Lg) - expected)) < tol);

assert(all(abs(p(Lg+1:end)) < tol));

disp('PASS: Known RRC pulse shaping');


%% Test 4: Power balancing

p = 10 * randn(1000, 1);

s = 0.01 * (randn(4096, 1) ...
    + 1j*randn(4096, 1));

[frame, layout, info] = build_frame(p, s);

assert(abs(info.preamble_power_after - 1) < tol);

assert(abs(info.ofdm_power_after - 1) < tol);

assert(abs(info.frame_power - 1) < tol);

assert(isfinite(info.papr_db));

fprintf('Preamble gain: %.6f\n', ...
    info.preamble_gain);

fprintf('OFDM gain: %.6f\n', ...
    info.ofdm_gain);

disp('PASS: Frame power balancing');


%% Test 5: Frame layout and concatenation

assert(layout.preamble_start == 1);

assert(layout.preamble_length == numel(p));

assert(layout.ofdm_start == numel(p) + 1);

assert(layout.ofdm_length == numel(s));

assert(layout.total_length == numel(p) + numel(s));

p_extracted = frame( ...
    layout.preamble_start:layout.preamble_end);

s_extracted = frame( ...
    layout.ofdm_start:layout.ofdm_end);

assert(max(abs(p_extracted ...
    - info.preamble_gain*p)) < tol);

assert(max(abs(s_extracted ...
    - info.ofdm_gain*s)) < tol);

disp('PASS: Frame layout and concatenation');


%% Test 6: Integration with OFDM transmitter

for N = [128 512]

    for normalization = {'unitary', 'standard'}

        overrides = struct();

        overrides.ofdm.ncarrier = N;
        overrides.ofdm.cplen = N/2;
        overrides.ofdm.n_data_symbols = 5;

        overrides.ofdm.fft_normalization = ...
            normalization{1};

        cfg = default_config(overrides);

        %% Generate payload and training

        bits = randi([0 1], cfg.nbits, 1);

        symbols = map_bits( ...
            bits, cfg.modulation.scheme);

        A_data = reshape(symbols, N, []);

        A_train = generate_training(cfg);

        A = [A_train, A_data];

        %% Generate OFDM signal

        s_bb = ofdm_modulate(A, ...
            cfg.ofdm.cplen, ...
            cfg.ofdm.fft_normalization);

        s_os = ofdm_tx_resampling(s_bb, cfg);

        %% Generate preamble and frame

        p = generate_preamble(cfg);

        [frame, layout, info] = build_frame(p, s_os);

        %% Verify dimensions

        expected_ofdm_length = ...
            cfg.ofdm.total_bb_samples ...
            * cfg.ofdm.os_factor;

        assert(layout.ofdm_length == ...
            expected_ofdm_length);

        assert(layout.total_length == ...
            numel(p) + expected_ofdm_length);

        assert(abs(info.preamble_power_after - 1) < tol);

        assert(abs(info.ofdm_power_after - 1) < tol);

        %% Verify audio amplitude normalization

        x = upconvert(frame, cfg.f_c, cfg.f_s);

        x = cfg.audio.peak_limit * x / max(abs(x));

        assert(isreal(x));

        assert(max(abs(x)) <= ...
            cfg.audio.peak_limit + tol);

        fprintf(['N = %d | FFT = %s | ' ...
                 'Frame = %d samples | ' ...
                 'PAPR = %.2f dB\n'], ...
            N, normalization{1}, ...
            layout.total_length, info.papr_db);

    end

end

disp('PASS: Frame and OFDM transmitter integration');


%% Test 7: Invalid zero-power input

rejected = false;

try
    build_frame(zeros(100, 1), ones(100, 1));
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Zero-power input rejected');


disp('All frame tests passed.');
