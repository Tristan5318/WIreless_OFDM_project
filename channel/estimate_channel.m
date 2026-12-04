
function H0 = estimate_channel(Z_train, A_train, method)
% ESTIMATE_CHANNEL Estimate the frequency-domain channel.
%
% Z_train : N x Nt received training symbols
% A_train : N x Nt known training symbols
% method  : 'ls' (default)
% H0      : N x 1 estimated channel response
%
% Assumption: channel is constant during training.

if nargin < 3
    method = 'ls';
end

%% Validate inputs

validateattributes(Z_train, {'numeric'}, ...
    {'2d', 'finite', 'nonempty'});

validateattributes(A_train, {'numeric'}, ...
    {'2d', 'finite', 'nonempty'});

assert(isequal(size(Z_train), size(A_train)), ...
    'Training matrices must have identical dimensions.');

%% Channel estimation

switch lower(string(method))

    case "ls"

        numerator = sum(conj(A_train) .* Z_train, 2);

        denominator = sum(abs(A_train).^2, 2);

        assert(all(denominator > 0), ...
            'Each subcarrier requires nonzero training energy.');

        H0 = numerator ./ denominator;

    otherwise

        error('Unsupported channel estimation method.');

end

end
