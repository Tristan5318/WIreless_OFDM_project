
function [s, info] = ofdm_modulate(A, cp_len, normalization)
% OFDM_MODULATE Convert frequency-domain symbols
% into a serialized OFDM baseband signal.
%
% Inputs:
%   A             : N x L frequency-domain matrix
%   cp_len        : Cyclic prefix length
%   normalization : 'unitary' (default) or 'standard'
%
% Outputs:
%   s    : (N + cp_len)*L x 1 complex vector
%   info : Optional intermediate signals and diagnostics

%% Default parameters

if nargin < 3
    normalization = 'unitary';
end

%% Validate input

validateattributes(A, {'numeric'}, ...
    {'2d', 'finite', 'nonempty'});

N = size(A, 1);

%% Select IFFT normalization

normalization = lower(string(normalization));

switch normalization

    case "unitary"

        scale = sqrt(N);

    case "standard"

        scale = 1;

    otherwise

        error('Unsupported FFT normalization.');

end

%% IFFT along the subcarrier dimension

S = scale * ifft(A, [], 1);

%% Add cyclic prefix

S_cp = add_cp(S, cp_len);

%% Serialize OFDM blocks

s = S_cp(:);

%% Optional diagnostics

if nargout > 1

    info.normalization = normalization;
    info.scale = scale;

    info.n_subcarriers = N;
    info.n_blocks = size(A, 2);
    info.cp_len = cp_len;

    info.time_blocks = S;
    info.cp_blocks = S_cp;

    info.frequency_power = mean(abs(A).^2, 1);
    info.time_power = mean(abs(S).^2, 1);

end

end
