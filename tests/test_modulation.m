
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

%% Test 1: Known QPSK mapping

bits = [0; 0; 0; 1; 1; 0; 1; 1];

expected = [
     1 + 1j;
    -1 + 1j;
     1 - 1j;
    -1 - 1j
] / sqrt(2);

symbols = map_bits(bits, 'QPSK');

assert(max(abs(symbols - expected)) < 1e-12);

disp('PASS: Known QPSK mapping');


%% Test 2: Known BPSK mapping

symbols = map_bits([0; 1], 'BPSK');

assert(isequal(symbols, [1; -1]));

disp('PASS: Known BPSK mapping');


%% Test 3: Round-trip and variable dimensions

schemes = {'BPSK', 'QPSK'};

for i = 1:numel(schemes)

    scheme = schemes{i};
    spec = modulation_spec(scheme);

    for n = [1 10 127 512 10000]

        bits = randi([0 1], ...
            n * spec.bits_per_symbol, 1);

        symbols = map_bits(bits, scheme);
        bits_hat = demap_bits(symbols, scheme);

        assert(isequal(bits, bits_hat));
        assert(isequal(size(symbols), [n 1]));

    end

end

disp('PASS: Round-trip and variable dimensions');


%% Test 4: Perturbed symbols

bits = randi([0 1], 2000, 1);

symbols = map_bits(bits, 'QPSK');

noise = 0.1 * (2 * rand(size(symbols)) - 1) ...
      + 0.1j * (2 * rand(size(symbols)) - 1);

received = symbols + noise;

[bits_hat, info] = demap_bits(received, 'QPSK');

assert(isequal(bits, bits_hat));

assert(max(abs(info.error - noise)) < 1e-12);

assert(all(info.decision_margin > 0));

disp('PASS: Perturbed symbols');


%% Test 5: Ambiguous decision

[~, info] = demap_bits(1j / sqrt(2), 'QPSK');

assert(abs(info.decision_margin) < 1e-12);

disp('PASS: Ambiguous decision detection');


%% Test 6: Invalid bit count

rejected = false;

try
    map_bits([0; 1; 0], 'QPSK');
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid bit count rejected');


%% Test 7: Invalid binary values

rejected = false;

try
    map_bits([0; 2], 'BPSK');
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid binary values rejected');


disp('All modulation tests passed.');
