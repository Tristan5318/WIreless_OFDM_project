
function [Z, info] = ofdm_demodulate(r, N, cp_len, normalization)
% OFDM_DEMODULATE Recover frequency-domain symbols
% from a serialized OFDM baseband signal.
%
% Inputs:
%   r             : Synchronized OFDM baseband vector
%   N             : Number of subcarriers
%   cp_len        : Cyclic prefix length
%   normalization : 'unitary' (default) or 'standard'
%
% Outputs:
%   Z    : N x L frequency-domain matrix
%   info : Optional intermediate signals and diagnostics

%% Default parameters

if nargin < 4
    normalization = 'unitary';
end

%% Validate inputs

validateattributes(r, {'numeric'}, ...
    {'vector', 'finite', 'nonempty'});

validateattributes(N, {'numeric'}, ...
    {'scalar', 'real', 'finite', ...
    'integer', 'positive'});

validateattributes(cp_len, {'numeric'}, ...
    {'scalar', 'real', 'finite', 'integer', ...
    'nonnegative', '<=', N});

r = r(:);

block_len = N + cp_len;

assert(mod(numel(r), block_len) == 0, ...
    'Signal length is not a multiple of OFDM block length.');

%% Select FFT normalization

normalization = lower(string(normalization));

switch normalization

    case "unitary"

        scale = 1 / sqrt(N);

    case "standard"

        scale = 1;

    otherwise

        error('Unsupported FFT normalization.');

end

%% Deserialize OFDM blocks

R_cp = reshape(r, block_len, []);

%% Remove cyclic prefix

R = remove_cp(R_cp, cp_len);

%% FFT along the subcarrier dimension

Z = scale * fft(R, [], 1);

%% Optional diagnostics

if nargout > 1

    info.normalization = normalization;
    info.scale = scale;

    info.n_subcarriers = N;
    info.n_blocks = size(Z, 2);
    info.cp_len = cp_len;

    info.cp_blocks = R_cp;
    info.time_blocks = R;

    info.time_power = mean(abs(R).^2, 1);
    info.frequency_power = mean(abs(Z).^2, 1);

end

end
