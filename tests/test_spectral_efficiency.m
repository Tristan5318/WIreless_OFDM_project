
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

tol = 1e-10;

conf = default_config();

m = compute_spectral_efficiency(conf);


%% Test 1: Known default configuration

assert(abs(m.T_useful - 0.256) < tol);

assert(abs(m.T_cp - 0.128) < tol);

assert(abs(m.T_preamble - 0.540) < tol);

assert(abs(m.T_frame - 20.124) < tol);

assert(m.nbits == 51200);

assert(abs(m.eta_ideal - 2) < tol);

assert(abs(m.eta_ofdm - 4/3) < tol);

assert(abs(m.eta_frame ...
    - 51200/(20.124*2000)) < tol);

disp('PASS: Default spectral efficiency');


%% Test 2: Overhead consistency

total_fraction = m.payload_fraction ...
               + m.cp_fraction ...
               + m.training_fraction ...
               + m.preamble_fraction;

assert(abs(total_fraction - 1) < tol);

assert(m.eta_frame <= m.eta_ofdm);

assert(m.eta_ofdm <= m.eta_ideal);

assert(m.eta_with_padding <= m.eta_frame);

disp('PASS: Overhead consistency');


%% Test 3: Reduced cyclic prefix

overrides = struct();

overrides.ofdm.cplen = 32;

cfg = default_config(overrides);

m_short = compute_spectral_efficiency(cfg);

assert(m_short.eta_frame > m.eta_frame);

assert(m_short.T_frame < m.T_frame);

assert(m_short.nbits == m.nbits);

disp('PASS: Reduced CP improves efficiency');


%% Test 4: Variable frame dimensions

for N = [128 256 512]

    for Nd = [5 20 50]

        for scheme = {'BPSK', 'QPSK'}

            overrides = struct();

            overrides.ofdm.ncarrier = N;
            overrides.ofdm.cplen = N/4;
            overrides.ofdm.n_data_symbols = Nd;

            overrides.modulation.scheme = scheme{1};

            cfg = default_config(overrides);

            metrics = compute_spectral_efficiency(cfg);

            assert(metrics.nbits == cfg.nbits);

            assert(metrics.eta_frame > 0);

            assert(metrics.eta_frame ...
                <= cfg.modulation_order);

            assert(abs(metrics.bitrate_frame ...
                - cfg.nbits/metrics.T_frame) < tol);

        end

    end

end

disp('PASS: Variable system dimensions');


%% Test 5: Verify actual transmitted duration

overrides = struct();

overrides.ofdm.ncarrier = 128;
overrides.ofdm.cplen = 32;
overrides.ofdm.n_data_symbols = 5;

cfg = default_config(overrides);

metrics = compute_spectral_efficiency(cfg);

bits = randi([0 1], cfg.nbits, 1);

txsignal = txofdm(bits, cfg);

actual_duration = numel(txsignal)/cfg.f_s;

assert(abs(metrics.T_frame ...
    - actual_duration) < tol);

disp('PASS: Actual transmitter duration');


%% Display default results

fprintf('\nDEFAULT CONFIGURATION\n');

fprintf('Frame duration: %.6f s\n', m.T_frame);

fprintf('Payload bitrate: %.4f bit/s\n', ...
    m.bitrate_frame);

fprintf('Ideal efficiency: %.6f bit/s/Hz\n', ...
    m.eta_ideal);

fprintf('OFDM efficiency: %.6f bit/s/Hz\n', ...
    m.eta_ofdm);

fprintf('Frame efficiency: %.6f bit/s/Hz\n', ...
    m.eta_frame);

fprintf('Efficiency with padding: %.6f bit/s/Hz\n', ...
    m.eta_with_padding);

fprintf('Overhead: %.4f %%\n', ...
    100*m.overhead_fraction);

fprintf('\nREDUCED CP CONFIGURATION\n');

fprintf('CP duration: %.4f ms\n', ...
    1000*m_short.T_cp);

fprintf('Frame efficiency: %.6f bit/s/Hz\n', ...
    m_short.eta_frame);

fprintf('Relative improvement: %.4f %%\n', ...
    100*(m_short.eta_frame/m.eta_frame - 1));

fprintf('\n');

disp('All spectral efficiency tests passed.');
