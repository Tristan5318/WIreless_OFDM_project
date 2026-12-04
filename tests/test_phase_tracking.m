
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

rng(1);

tol = 1e-12;


%% Test 1: Static tracking with variable dimensions

for N = [16 127 256 512]

    for L = [1 5 50]

        H0 = randn(N, 1) + 1j*randn(N, 1);

        Z = randn(N, L) + 1j*randn(N, L);

        [H, info] = track_phase(Z, H0);

        assert(isequal(size(H), [N L]));

        assert(isequal(H, repmat(H0, 1, L)));

        assert(isequal(info.phase, angle(H)));

    end

end

disp('PASS: Static phase tracking');


%% Test 2: Equalizer integration

N = 64;
L = 20;

A = randn(N, L) + 1j*randn(N, L);

H0 = exp(1j * rand(N, 1));

Z = H0 .* A;

conf = default_config();

H = track_phase(Z, H0, conf.phase_tracking);

A_hat = equalize_channel(Z, H, conf.equalization);

assert(max(abs(A_hat(:) - A(:))) < tol);

disp('PASS: Phase tracker and equalizer integration');


%% Test 3: Invalid dimensions

rejected = false;

try

    track_phase(ones(64, 10), ones(32, 1));

catch

    rejected = true;

end

assert(rejected);

disp('PASS: Invalid channel dimensions rejected');


%% Test 4: Viterbi-Viterbi on a static channel

options.method = 'viterbi_viterbi';

N = 128;
L = 20;

bits = randi([0 1], 2*N*L, 1);

A = reshape(map_bits(bits, 'QPSK'), N, L);

H0 = (0.5 + rand(N, 1)) .* ...
    exp(1j * (2*pi*rand(N, 1) - pi));

Z = H0 .* A;

[H, info] = track_phase(Z, H0, options);

H_expected = repmat(H0, 1, L);

assert(max(abs(H(:) - H_expected(:))) < tol);

assert(max(abs(info.phase_increment(:))) < tol);

disp('PASS: Viterbi-Viterbi on static channel');


%% Test 5: Independent phase drift per subcarrier

N = 128;
L = 50;

bits = randi([0 1], 2*N*L, 1);

A = reshape(map_bits(bits, 'QPSK'), N, L);

% Initial channel estimate

initial_phase = 2*pi*rand(N, 1) - pi;

magnitude = 0.5 + rand(N, 1);

H0 = magnitude .* exp(1j*initial_phase);

% Different phase drift for every subcarrier.
% Positive and negative rotations.

phase_rate = linspace(-0.2, 0.2, N).';

% True channel evolution

phase_true = initial_phase ...
           + phase_rate * (1:L);

H_true = magnitude .* exp(1j*phase_true);

% Ideal time-varying frequency-domain channel

Z = H_true .* A;


%% Without phase tracking

options_none.method = 'none';

H_none = track_phase(Z, H0, options_none);

A_none = equalize_channel(Z, H_none);

bits_none = demap_bits(A_none(:), 'QPSK');

ber_none = compute_ber(bits, bits_none);


%% With Viterbi-Viterbi

options_vv.method = 'viterbi_viterbi';

[H_vv, info_vv] = track_phase( ...
    Z, H0, options_vv);

A_vv = equalize_channel(Z, H_vv);

bits_vv = demap_bits(A_vv(:), 'QPSK');

ber_vv = compute_ber(bits, bits_vv);


%% Verify channel reconstruction

channel_error = max(abs(H_vv(:) - H_true(:)));

phase_error = max(abs( ...
    info_vv.unwrapped_phase(:) - phase_true(:)));

fprintf('\nTime-varying channel:\n');

fprintf('BER without tracking: %.6f %%\n', ...
    100*ber_none);

fprintf('BER with tracking: %.6f %%\n', ...
    100*ber_vv);

fprintf('Maximum channel error: %.3e\n', ...
    channel_error);

fprintf('Maximum phase error: %.3e rad\n', ...
    phase_error);

assert(ber_none > 0.1);

assert(ber_vv == 0);

assert(channel_error < tol);

assert(phase_error < tol);

disp('PASS: Independent phase drift tracking');


%% Test 6: Zero-valued observations

N_zero = 16;
L_zero = 10;

H0_zero = exp(1j*rand(N_zero, 1));

Z_zero = zeros(N_zero, L_zero);

[H_zero, info_zero] = track_phase( ...
    Z_zero, H0_zero, options_vv);

expected = repmat(H0_zero, 1, L_zero);

assert(max(abs(H_zero(:) - expected(:))) < tol);

assert(all(isfinite(H_zero(:))));

assert(~any(info_zero.update_mask(:)));

disp('PASS: Zero-valued observations');


%% Test 7: Phase ambiguity and cycle slip

% A sudden phase jump of 60 degrees exceeds
% the unambiguous tracking interval of +/-45 deg.

A_slip = map_bits([0; 0], 'QPSK');

H0_slip = 1;

true_jump = pi/3;

H_true_slip = exp(1j * true_jump);

Z_slip = H_true_slip * A_slip;

[H_slip, info_slip] = track_phase( ...
    Z_slip, H0_slip, options_vv);

estimated_jump = info_slip.phase_increment;

A_hat_slip = equalize_channel(Z_slip, H_slip);

bits_slip = demap_bits(A_hat_slip, 'QPSK');

ber_slip = compute_ber([0; 0], bits_slip);

fprintf('\nCycle slip test:\n');

fprintf('True phase jump: %.2f deg\n', ...
    rad2deg(true_jump));

fprintf('Estimated phase jump: %.2f deg\n', ...
    rad2deg(estimated_jump));

fprintf('BER after cycle slip: %.2f %%\n', ...
    100*ber_slip);

assert(abs(estimated_jump + pi/6) < tol);

assert(ber_slip == 0.5);

disp('PASS: Expected phase ambiguity demonstrated');


%% Test 8: Configurable tracking method

overrides = struct();

overrides.phase_tracking.method = ...
    'viterbi_viterbi';

conf_vv = default_config(overrides);

assert(strcmp(conf_vv.phase_tracking.method, ...
    'viterbi_viterbi'));

% Current implementation is QPSK-specific.

overrides.modulation.scheme = 'BPSK';

rejected = false;

try

    default_config(overrides);

catch

    rejected = true;

end

assert(rejected);

disp('PASS: Tracking configuration compatibility');


%% Final result

fprintf('\n');

disp('All phase tracking tests passed.');


%% Optional diagnostic plots

show_plots = true;

if show_plots

    figure('Name', 'Viterbi-Viterbi Phase Tracking');

    tiledlayout(2, 2);


    %% Phase evolution

    nexttile;

    carriers = [1 32 64 96 128];

    plot(0:L, ...
        rad2deg([initial_phase(carriers), ...
        phase_true(carriers, :)]).', ...
        'LineWidth', 1.5);

    hold on;

    plot(1:L, ...
        rad2deg( ...
        info_vv.unwrapped_phase(carriers, :)).', ...
        '--');

    xlabel('OFDM block index');
    ylabel('Unwrapped phase [deg]');

    title('True and tracked phase');

    grid on;


    %% Phase estimation error

    nexttile;

    phase_error_matrix = angle( ...
        H_vv .* conj(H_true));

    imagesc(rad2deg(phase_error_matrix));

    colorbar;

    xlabel('OFDM block index');
    ylabel('Subcarrier index');

    title('Phase estimation error [deg]');


    %% Without tracking

    nexttile;

    plot(real(A_none(:)), ...
         imag(A_none(:)), '.');

    axis equal;
    grid on;

    xlabel('In-phase');
    ylabel('Quadrature');

    title(sprintf( ...
        'Without tracking: BER %.2f %%', ...
        100*ber_none));


    %% With tracking

    nexttile;

    plot(real(A_vv(:)), ...
         imag(A_vv(:)), '.');

    axis equal;
    grid on;

    xlabel('In-phase');
    ylabel('Quadrature');

    title(sprintf( ...
        'With tracking: BER %.2f %%', ...
        100*ber_vv));

end
