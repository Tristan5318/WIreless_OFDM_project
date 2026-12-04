
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

tol = 1e-12;

%% Test 1: Reproducible training

conf = default_config();

state_before = rng;

A1 = generate_training(conf);
A2 = generate_training(conf);

state_after = rng;

assert(isequal(A1, A2));
assert(isequal(state_before, state_after));

assert(isequal(size(A1), ...
    [conf.ofdm.ncarrier, conf.ofdm.n_training_symbols]));

assert(max(abs(abs(A1(:)) - 1)) < tol);

disp('PASS: Reproducible training');


%% Test 2: LS estimation with multiple training blocks

N = 64;
Nt = 3;

A_train = map_bits(randi([0 1], 2*N*Nt, 1), 'QPSK');

A_train = reshape(A_train, N, Nt);

H_true = randn(N, 1) + 1j*randn(N, 1);

Z_train = H_true .* A_train;

H_est = estimate_channel(Z_train, A_train, 'ls');

assert(max(abs(H_est - H_true)) < tol);

disp('PASS: LS channel estimation');


%% Test 3: Static and time-varying equalization

N = 64;
L = 10;

A = randn(N, L) + 1j*randn(N, L);

% Static channel
H = 0.5 + rand(N, 1) + 1j*randn(N, 1);

Z = H .* A;

A_hat = equalize_channel(Z, H);

assert(max(abs(A_hat(:) - A(:))) < tol);

% Time-varying channel
H = 0.5 + rand(N, L) + 1j*randn(N, L);

Z = H .* A;

A_hat = equalize_channel(Z, H);

assert(max(abs(A_hat(:) - A(:))) < tol);

disp('PASS: Static and time-varying equalization');


%% Test 4: Zero and near-zero channel gains

H = [1; 0; 1e-15; 0.5];

Z = ones(4, 2);

[A_hat, info] = equalize_channel(Z, H);

assert(all(isfinite(A_hat(:))));
assert(info.n_invalid == 4);

assert(all(A_hat(2, :) == 0));
assert(all(A_hat(3, :) == 0));

disp('PASS: Deep fade protection');


%% Test 5: Complete multipath OFDM chain

normalizations = {'unitary', 'standard'};
schemes = {'BPSK', 'QPSK'};

% Known synthetic multipath channel
h = [1; 0; 0.5; 0; -0.3];

for N = [64 127 256 512]

    for i = 1:numel(normalizations)

        for j = 1:numel(schemes)

            overrides = struct();

            overrides.ofdm.ncarrier = N;
            overrides.ofdm.cplen = 16;
            overrides.ofdm.n_data_symbols = 10;

            overrides.ofdm.fft_normalization = ...
                normalizations{i};

            overrides.modulation.scheme = schemes{j};

            conf = default_config(overrides);

            C = conf.ofdm.cplen;
            scheme = conf.modulation.scheme;
            normalization = conf.ofdm.fft_normalization;

            %% Transmitter

            bits = randi([0 1], conf.nbits, 1);

            symbols = map_bits(bits, scheme);

            A_data = reshape(symbols, N, []);

            A_train = generate_training(conf);

            A = [A_train, A_data];

            s = ofdm_modulate(A, C, normalization);

            %% Synthetic channel

            r = filter(h, 1, s);

            %% Receiver

            Z = ofdm_demodulate(r, N, C, normalization);

            Z_train = Z(:, 1);
            Z_data = Z(:, 2:end);

            H_est = estimate_channel( ...
                Z_train, A_train, ...
                conf.channel_estimation.method);

            A_hat = equalize_channel( ...
                Z_data, H_est, conf.equalization);

            bits_hat = demap_bits(A_hat(:), scheme);

            %% Verify estimated channel

            H_true = fft(h, N);

            assert(max(abs(H_est - H_true)) < tol);

            %% Verify recovered data

            assert(max(abs(A_hat(:) - A_data(:))) < tol);

            assert(isequal(bits, bits_hat));

        end

    end

end

disp('PASS: Complete multipath OFDM chain');


%% Test 6: Insufficient cyclic prefix

N = 64;
L = 10;

A = randn(N, L) + 1j*randn(N, L);

H_true = fft(h, N);

expected = H_true .* A;

% Sufficient cyclic prefix
s = ofdm_modulate(A, 16);
r = filter(h, 1, s);
Z = ofdm_demodulate(r, N, 16);

assert(max(abs(Z(:) - expected(:))) < tol);

% No cyclic prefix
s = ofdm_modulate(A, 0);
r = filter(h, 1, s);
Z = ofdm_demodulate(r, N, 0);

assert(norm(Z - expected, 'fro') > 1e-6);

disp('PASS: Cyclic prefix necessity');


%% Test 7: Invalid channel dimensions

rejected = false;

try
    equalize_channel(ones(64, 10), ones(32, 1));
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid channel dimensions rejected');


%% Final result

disp('All channel tests passed.');
