
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

%% Test 1: Error-free transmission

bits = [0; 1; 1; 0];

[ber, n_errors] = compute_ber(bits, bits);

assert(ber == 0);
assert(n_errors == 0);

disp('PASS: Error-free transmission');


%% Test 2: All bits incorrect

[ber, n_errors] = compute_ber(bits, 1-bits);

assert(ber == 1);
assert(n_errors == numel(bits));

disp('PASS: All bits incorrect');


%% Test 3: Known bit errors

txbits = [0; 1; 1; 0; 1; 0; 0; 1];

rxbits = [0; 0; 1; 0; 1; 1; 0; 1];

[ber, n_errors, info] = compute_ber(txbits, rxbits);

assert(ber == 0.25);
assert(n_errors == 2);

assert(isequal(info.error_indices, [2; 6]));

disp('PASS: Known bit errors and diagnostics');


%% Test 4: Row and column compatibility

ber = compute_ber(txbits.', rxbits);

assert(ber == 0.25);

disp('PASS: Row and column compatibility');


%% Test 5: Invalid lengths

rejected = false;

try
    compute_ber([0; 1], [0; 1; 1]);
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid lengths rejected');


%% Test 6: Invalid binary values

rejected = false;

try
    compute_ber([0; 1], [0; 2]);
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid binary values rejected');


disp('All BER tests passed.');
