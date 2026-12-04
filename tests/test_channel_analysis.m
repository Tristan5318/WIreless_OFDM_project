
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

tol = 1e-12;

B = 2000;
T = 0.384;


%% Test 1: Ideal channel

N = 512;
L = 50;

H = ones(N, L);

metrics = analyze_channel(H, B, T);

zero_idx = find(metrics.delay_s == 0);

expected_pdp = zeros(N, 1);
expected_pdp(zero_idx) = 1;

assert(max(abs(metrics.pdp - expected_pdp)) < tol);

assert(max(abs(metrics.cfr_db(:))) < tol);

assert(max(abs(metrics.phase_increment(:))) < tol);

disp('PASS: Ideal channel characterization');


%% Test 2: Known multipath channel

N = 128;
L = 10;

h = zeros(N, 1);

h(1) = 1;
h(6) = 0.5;
h(21) = 0.25 * exp(1j*pi/3);

H = repmat(fft(h), 1, L);

metrics = analyze_channel(H, B, T);

expected_cir = repmat(fftshift(h), 1, L);

expected_pdp = abs(fftshift(h)).^2;

assert(max(abs(metrics.cir(:) ...
    - expected_cir(:))) < tol);

assert(max(abs(metrics.pdp ...
    - expected_pdp)) < tol);

disp('PASS: Known multipath CIR and PDP');


%% Test 3: Known path delays

idx = find(metrics.pdp > 1e-10);

detected_delays = metrics.delay_s(idx);

expected_delays = [0; 5; 20] / B;

assert(max(abs(detected_delays ...
    - expected_delays)) < tol);

fprintf('\nDetected path delays [ms]:\n');

disp(1000*detected_delays.');

disp('PASS: Physical delay axis');


%% Test 4: Time-varying channel phase

N = 128;
L = 50;

phase_rate = 0.2;

H0 = ones(N, 1);

H = H0 .* exp(1j*phase_rate*(0:L-1));

metrics = analyze_channel(H, B, T);

expected_phase = repmat( ...
    phase_rate*(0:L-1), N, 1);

assert(max(abs(metrics.unwrapped_phase(:) ...
    - expected_phase(:))) < tol);

assert(max(abs(metrics.phase_increment(:) ...
    - phase_rate)) < tol);

assert(max(abs(metrics.magnitude(:)-1)) < tol);

disp('PASS: Time-varying phase characterization');


%% Test 5: Variable dimensions and sampling rates

for N = [16 127 256 512]

    for L = [1 10 50]

        for B_test = [1000 2000 4000]

            H = ones(N, L);

            metrics = analyze_channel( ...
                H, B_test, T);

            assert(isequal(size(metrics.cfr), [N L]));

            assert(isequal(size(metrics.cir), [N L]));

            assert(isequal(size(metrics.pdp), [N 1]));

            assert(isequal( ...
                size(metrics.phase_increment), ...
                [N L-1]));

            assert(numel(metrics.frequency_hz) == N);

            assert(numel(metrics.delay_s) == N);

            assert(numel(metrics.time_s) == L);

            assert(abs(metrics.delay_resolution ...
                - 1/B_test) < tol);

        end

    end

end

disp('PASS: Variable channel dimensions');


%% Test 6: Centered relative delay

N = 128;

% A circular impulse corresponding to delay -3

h = zeros(N, 1);
h(N-2) = 1;

H = fft(h);

metrics = analyze_channel(H, B, T);

[~, peak_idx] = max(metrics.pdp);

assert(abs(metrics.delay_s(peak_idx) ...
    + 3/B) < tol);

disp('PASS: Centered relative delay');


%% Test 7: Energy consistency

N = 127;
L = 10;

rng(1);

H = randn(N,L) + 1j*randn(N,L);

metrics = analyze_channel(H, B, T);

expected_energy = sum(abs(H(:)).^2)/(N*L);

assert(abs(sum(metrics.pdp) ...
    - expected_energy) < tol);

disp('PASS: Channel energy consistency');


%% Test 8: Invalid bandwidth

rejected = false;

try
    analyze_channel(H, 0, T);
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid bandwidth rejected');


disp('All channel analysis tests passed.');


%% Optional diagnostic plots

N = 512;

h = zeros(N, 1);

h(1) = 1;
h(6) = 0.5;
h(21) = 0.25 * exp(1j*pi/3);

H = repmat(fft(h), 1, 50);

metrics = analyze_channel(H, B, T);

figure('Name', 'Synthetic Channel Characterization');

tiledlayout(2,1);

nexttile;

plot(metrics.frequency_hz, ...
    metrics.mean_gain_db, 'LineWidth', 1.5);

xlabel('Baseband frequency [Hz]');
ylabel('Magnitude [dB]');
title('Frequency response');
grid on;

nexttile;

stem(1000*metrics.delay_s, ...
    metrics.pdp, 'filled');

xlabel('Relative delay [ms]');
ylabel('Power');
title('Power delay profile');

xlim([-5 20]);
grid on;
