
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

tol = 1e-12;

normalizations = {'unitary', 'standard'};

%% Test 1: Known cyclic prefix

S = [
    1  5;
    2  6;
    3  7;
    4  8
];

expected = [
    3  7;
    4  8;
    1  5;
    2  6;
    3  7;
    4  8
];

S_cp = add_cp(S, 2);

assert(isequal(S_cp, expected));
assert(isequal(remove_cp(S_cp, 2), S));

disp('PASS: Known cyclic prefix');


%% Test 2: Zero and full-length cyclic prefix

assert(isequal(add_cp(S, 0), S));
assert(isequal(remove_cp(S, 0), S));

assert(isequal(add_cp(S, 4), [S; S]));
assert(isequal(remove_cp([S; S], 4), S));

disp('PASS: Cyclic prefix edge cases');


%% Test 3: Known IFFT and serialization

A = [
    2  0;
    0  2;
    0  0;
    0  0
];

expected_unitary = [
    1;
    1;
    1;
    1;
    1;
    -1j;
    1;
    1j;
    -1;
    -1j
];

expected_standard = expected_unitary / sqrt(4);

s_uni = ofdm_modulate(A, 1, 'unitary');
s_std = ofdm_modulate(A, 1, 'standard');

assert(max(abs(s_uni - expected_unitary)) < tol);
assert(max(abs(s_std - expected_standard)) < tol);

disp('PASS: Known IFFT and serialization');


%% Test 4: Round-trip with variable dimensions

for i = 1:numel(normalizations)

    normalization = normalizations{i};

    for N = [16 64 127 256 512]

        for C = unique([0 floor(N/4) floor(N/2) N])

            for L = [1 3 10]

                A = randn(N, L) + 1j * randn(N, L);

                [s, txinfo] = ofdm_modulate( ...
                    A, C, normalization);

                [Z, rxinfo] = ofdm_demodulate( ...
                    s, N, C, normalization);

                % Check dimensions
                assert(isequal(size(s), [(N+C)*L, 1]));
                assert(isequal(size(Z), [N, L]));

                % Check numerical reconstruction
                assert(max(abs(Z(:) - A(:))) < tol);

                % Check diagnostics
                assert(rxinfo.n_blocks == L);
                assert(txinfo.n_blocks == L);

                assert(isequal( ...
                    txinfo.cp_blocks, rxinfo.cp_blocks));

                assert(txinfo.normalization == ...
                       rxinfo.normalization);

                assert(abs(txinfo.scale * ...
                           rxinfo.scale - 1) < tol);

            end

        end

    end

end

disp('PASS: OFDM round-trip and variable dimensions');


%% Test 5: Energy and normalization

for N = [16 127 256 512]

    L = 10;
    C = floor(N/4);

    A = randn(N, L) + 1j * randn(N, L);

    [s_uni, info_uni] = ofdm_modulate(A, C, 'unitary');
    [s_std, info_std] = ofdm_modulate(A, C, 'standard');

    energy_freq = sum(abs(A).^2, 1);

    energy_uni = sum(abs(info_uni.time_blocks).^2, 1);
    energy_std = sum(abs(info_std.time_blocks).^2, 1);

    % Unitary: E_time = E_frequency
    relative_error = abs(energy_freq - energy_uni) ...
                     ./ energy_freq;

    assert(max(relative_error) < tol);

    % Standard: E_time = E_frequency / N
    expected_energy = energy_freq / N;

    relative_error = abs(expected_energy - energy_std) ...
                     ./ expected_energy;

    assert(max(relative_error) < tol);

    % Relationship between the two implementations
    assert(max(abs(s_uni - sqrt(N)*s_std)) < tol);

end

disp('PASS: FFT normalization and energy scaling');


%% Test 6: Complete bit-to-bit baseband chain

schemes = {'BPSK', 'QPSK'};

N = 256;
C = 64;
L = 20;

for i = 1:numel(schemes)

    scheme = schemes{i};
    spec = modulation_spec(scheme);

    for j = 1:numel(normalizations)

        normalization = normalizations{j};

        bits = randi([0 1], ...
            N * L * spec.bits_per_symbol, 1);

        % Transmitter
        symbols = map_bits(bits, scheme);

        A = reshape(symbols, N, L);

        s = ofdm_modulate(A, C, normalization);

        % Ideal channel
        r = s;

        % Receiver
        Z = ofdm_demodulate(r, N, C, normalization);

        bits_hat = demap_bits(Z(:), scheme);

        assert(isequal(bits, bits_hat));

    end

end

disp('PASS: Complete baseband bit-to-bit chain');


%% Test 7: Invalid signal length

rejected = false;

try
    ofdm_demodulate(ones(100, 1), 64, 16);
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid signal length rejected');


%% Test 8: Invalid cyclic prefix

rejected = false;

try
    add_cp(ones(16, 2), 17);
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid cyclic prefix rejected');


%% Test 9: Default normalization and API compatibility

N = 64;
C = 16;
L = 5;

A = randn(N, L) + 1j * randn(N, L);

s_default = ofdm_modulate(A, C);
s_explicit = ofdm_modulate(A, C, 'unitary');

assert(max(abs(s_default - s_explicit)) < tol);

Z_default = ofdm_demodulate(s_default, N, C);

Z_explicit = ofdm_demodulate( ...
    s_default, N, C, 'unitary');

assert(max(abs(Z_default(:) - Z_explicit(:))) < tol);
assert(max(abs(Z_default(:) - A(:))) < tol);

disp('PASS: Default normalization and API compatibility');


%% Test 10: Configuration integration

conf = default_config();

assert(strcmp(conf.ofdm.fft_normalization, 'unitary'));

overrides = struct();
overrides.ofdm.fft_normalization = 'standard';

conf = default_config(overrides);

assert(strcmp(conf.ofdm.fft_normalization, 'standard'));

N = conf.ofdm.ncarrier;
C = conf.ofdm.cplen;
L = conf.ofdm.n_data_symbols;

A = randn(N, L) + 1j * randn(N, L);

s = ofdm_modulate(A, C, ...
    conf.ofdm.fft_normalization);

Z = ofdm_demodulate(s, N, C, ...
    conf.ofdm.fft_normalization);

assert(max(abs(Z(:) - A(:))) < tol);

disp('PASS: Configuration integration');


%% Test 11: Invalid normalization

rejected = false;

try
    ofdm_modulate(A, C, 'invalid');
catch
    rejected = true;
end

assert(rejected);

rejected = false;

try
    ofdm_demodulate(s, N, C, 'invalid');
catch
    rejected = true;
end

assert(rejected);

rejected = false;

try

    overrides = struct();
    overrides.ofdm.fft_normalization = 'invalid';

    default_config(overrides);

catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid normalization rejected');


%% Final result

disp('All OFDM tests passed.');
