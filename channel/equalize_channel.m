
function [A_hat, info] = equalize_channel(Z, H, options)
% EQUALIZE_CHANNEL Compensate the frequency-domain channel.
%
% Z       : N x L received symbols
% H       : N x 1 or N x L channel estimates
% options : Equalization settings
% A_hat   : N x L equalized symbols
% info    : Optional diagnostics

%% Default options

if nargin < 3
    options = struct();
end

if ~isfield(options, 'method')
    options.method = 'zf';
end

if ~isfield(options, 'min_gain')
    options.min_gain = 1e-10;
end

%% Validate inputs

validateattributes(Z, {'numeric'}, ...
    {'2d', 'finite', 'nonempty'});

validateattributes(H, {'numeric'}, ...
    {'2d', 'finite', 'nonempty'});

validateattributes(options.min_gain, {'numeric'}, ...
    {'scalar', 'real', 'finite', 'positive'});

N = size(Z, 1);
L = size(Z, 2);

assert(size(H, 1) == N, ...
    'Invalid number of channel subcarriers.');

assert(size(H, 2) == 1 || size(H, 2) == L, ...
    'Channel must have one or L columns.');

%% Expand static channel if necessary

if size(H, 2) == 1
    H = repmat(H, 1, L);
end

%% Equalization

switch lower(string(options.method))

    case "zf"

        valid = abs(H) >= options.min_gain;

        A_hat = zeros(size(Z));

        A_hat(valid) = Z(valid) ./ H(valid);

    otherwise

        error('Unsupported equalization method.');

end

%% Optional diagnostics

if nargout > 1

    info.method = options.method;

    info.valid_mask = valid;
    info.invalid_mask = ~valid;

    info.n_invalid = nnz(~valid);

    info.invalid_fraction = nnz(~valid) / numel(Z);

    info.channel_magnitude = abs(H);

    info.noise_amplification = inf(size(H));

    info.noise_amplification(valid) = ...
        1 ./ abs(H(valid));

end

end
