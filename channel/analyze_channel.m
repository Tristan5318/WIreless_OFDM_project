
function metrics = analyze_channel(H, bandwidth, block_period)
% ANALYZE_CHANNEL Compute frequency, delay and time-domain
% characteristics of an estimated OFDM channel.
%
% Inputs:
%   H            : N x L channel estimates, natural FFT order
%   bandwidth    : OFDM baseband sampling rate [Hz]
%   block_period : Time between OFDM blocks [s]
%
% Output:
%   metrics      : Channel characterization structure
%
% Frequency and delay outputs use centered axes.

    %% Validate inputs

    validateattributes(H, {'numeric'}, ...
        {'2d', 'finite', 'nonempty'});

    validateattributes(bandwidth, {'numeric'}, ...
        {'scalar', 'real', 'finite', 'positive'});

    validateattributes(block_period, {'numeric'}, ...
        {'scalar', 'real', 'finite', 'positive'});

    N = size(H, 1);
    L = size(H, 2);

    assert(any(abs(H(:)) > 0), ...
        'Channel must have nonzero energy.');

    %% 1. Physical axes

    bins = (-floor(N/2):ceil(N/2)-1).';

    metrics.frequency_hz = bins * bandwidth/N;

    metrics.delay_s = bins / bandwidth;

    metrics.time_s = (0:L-1) * block_period;

    %% 2. Channel frequency response

    H_centered = fftshift(H, 1);

    metrics.cfr = H_centered;

    metrics.cfr_db = ...
        20*log10(max(abs(H_centered), eps));

    metrics.mean_gain_db = ...
        10*log10(max( ...
        mean(abs(H_centered).^2, 2), eps));

    %% 3. Channel impulse response

    h = ifft(H, [], 1);

    metrics.cir = fftshift(h, 1);

    %% 4. Power delay profile

    metrics.pdp = mean(abs(metrics.cir).^2, 2);

    peak_power = max(metrics.pdp);

    metrics.pdp_db = 10*log10(max( ...
        metrics.pdp / peak_power, eps));

    %% 5. Channel phase evolution

    metrics.phase = angle(H_centered);

    metrics.unwrapped_phase = ...
        unwrap(metrics.phase, [], 2);

    % Principal phase difference between blocks

    metrics.phase_increment = angle( ...
        H_centered(:,2:end) .* ...
        conj(H_centered(:,1:end-1)));

    %% 6. Channel magnitude evolution

    metrics.magnitude = abs(H_centered);

    metrics.magnitude_std = ...
        std(metrics.magnitude, 0, 2);

    %% 7. General diagnostics

    metrics.n_subcarriers = N;
    metrics.n_blocks = L;

    metrics.bandwidth = bandwidth;
    metrics.block_period = block_period;

    metrics.delay_resolution = 1 / bandwidth;

end
