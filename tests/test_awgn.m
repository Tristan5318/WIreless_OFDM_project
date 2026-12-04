
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

L = 100000;

%% Test 1: Noise-free signal

x = randn(L,1);

y = add_awgn(x, Inf);

assert(isequal(x,y));

disp('PASS: Noise-free channel');


%% Test 2: Real AWGN

for snr_db = [-5 0 10 20]

    [y, info] = add_awgn(x, snr_db);

    assert(isreal(y));

    assert(abs(info.measured_snr_db ...
        - snr_db) < 0.15);

    assert(isequal(size(x),size(y)));

end

disp('PASS: Real AWGN and target SNR');


%% Test 3: Complex AWGN

x = randn(L,1) + 1j*randn(L,1);

[y, info] = add_awgn(x, 15);

noise = y-x;

assert(abs(info.measured_snr_db-15) < 0.15);

power_ratio = var(real(noise)) ...
    / var(imag(noise));

assert(abs(power_ratio-1) < 0.03);

disp('PASS: Complex AWGN');


%% Test 4: Independent reference power

x = ones(L,1);

reference_power = 0.5;

[y, info] = add_awgn(x, 10, reference_power);

assert(abs(info.measured_snr_db-10) < 0.15);

disp('PASS: Custom reference power');


%% Test 5: Reproducibility

rng(42);
y1 = add_awgn(x,10);

rng(42);
y2 = add_awgn(x,10);

assert(isequal(y1,y2));

disp('PASS: Reproducible noise');


disp('All AWGN tests passed.');
