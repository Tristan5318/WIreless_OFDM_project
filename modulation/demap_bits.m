
function [bits, info] = demap_bits(symbols, scheme)
% DEMAP_BITS Hard-decision constellation demapping.
%
% Input:
%   symbols : Received symbol vector
%   scheme  : Modulation scheme
%
% Output:
%   bits    : Decoded binary column vector
%   info    : Optional decision diagnostics

spec = modulation_spec(scheme);

%% Validate input

validateattributes(symbols, {'numeric'}, ...
    {'vector', 'finite', 'nonempty'});

symbols = double(symbols(:));

%% Compute squared Euclidean distances

distances = abs(symbols - spec.points.').^2;

%% Nearest-neighbor decision

[min_distance, idx] = min(distances, [], 2);

groups = spec.labels(idx, :);

bits = reshape(groups.', [], 1);

%% Optional diagnostics

if nargout > 1

    sorted_distances = sort(distances, 2);

    info.indices = idx;
    info.decided_symbols = spec.points(idx);

    info.error = symbols - info.decided_symbols;

    info.distance_squared = min_distance;

    info.decision_margin = ...
        sorted_distances(:, 2) - sorted_distances(:, 1);

end

end
