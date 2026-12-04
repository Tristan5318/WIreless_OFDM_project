
function symbols = map_bits(bits, scheme)
% MAP_BITS Map binary data to constellation symbols.
%
% Input:
%   bits    : Binary vector, length L
%   scheme  : Modulation scheme
%
% Output:
%   symbols : Column vector, length L/q
%
% q = number of bits per symbol.

spec = modulation_spec(scheme);
q = spec.bits_per_symbol;

%% Validate input

validateattributes(bits, {'numeric', 'logical'}, ...
    {'vector', 'real', 'finite', 'nonempty'});

bits = double(bits(:));

assert(all(bits == 0 | bits == 1), ...
    'Input must contain only binary values.');

assert(mod(numel(bits), q) == 0, ...
    'Bit count must be a multiple of bits per symbol.');

%% Group bits

groups = reshape(bits, q, []).';

%% Find corresponding constellation points

[valid, idx] = ismember(groups, spec.labels, 'rows');

assert(all(valid), 'Invalid bit labels.');

symbols = spec.points(idx);
symbols = symbols(:);

end
