
function [y, info] = add_awgn(x, snr_db, reference_power)
% ADD_AWGN Add white Gaussian noise to a signal.
%
% Supports real and complex signals.
%
% snr_db = Inf disables additive noise.
%
% reference_power optionally specifies the signal
% power used to define the SNR.

%% Validate inputs

validateattributes(x, {'numeric'}, ...
    {'vector', 'finite', 'nonempty'});

validateattributes(snr_db, {'numeric'}, ...
    {'scalar', 'real', 'nonnan'});

assert(snr_db > -Inf, 'Invalid SNR.');

x = double(x);

%% Reference signal power

if nargin < 3
    reference_power = mean(abs(x).^2);
end

validateattributes(reference_power, ...
    {'numeric'}, ...
    {'scalar', 'real', 'finite', 'positive'});

%% Noise power

noise_power = reference_power ...
    * 10^(-snr_db/10);

%% Generate noise

if isinf(snr_db)

    noise = zeros(size(x));

elseif isreal(x)

    noise = sqrt(noise_power) ...
        * randn(size(x));

else

    noise = sqrt(noise_power/2) ...
        * (randn(size(x)) ...
        + 1j*randn(size(x)));

end

%% Add noise

y = x + noise;

%% Optional diagnostics

if nargout > 1

    info.reference_power = reference_power;

    info.target_snr_db = snr_db;

    info.target_noise_power = noise_power;

    info.measured_noise_power = ...
        mean(abs(noise).^2);

    info.measured_snr_db = 10*log10( ...
        reference_power ...
        / info.measured_noise_power);

end

end