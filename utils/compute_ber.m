
function [ber, n_errors, info] = compute_ber(txbits, rxbits)
% COMPUTE_BER Compute bit error rate.
%
% txbits   : Transmitted binary vector
% rxbits   : Received binary vector
% ber      : Bit error rate
% n_errors : Number of incorrect bits
% info     : Optional error diagnostics

%% Validate inputs

validateattributes(txbits, {'numeric', 'logical'}, ...
    {'vector', 'real', 'finite', 'nonempty'});

validateattributes(rxbits, {'numeric', 'logical'}, ...
    {'vector', 'real', 'finite', 'nonempty'});

txbits = txbits(:);
rxbits = rxbits(:);

assert(all(txbits == 0 | txbits == 1), ...
    'Transmitted bits must be binary.');

assert(all(rxbits == 0 | rxbits == 1), ...
    'Received bits must be binary.');

assert(numel(txbits) == numel(rxbits), ...
    'Transmitted and received lengths must match.');

%% Compute bit errors

error_mask = txbits ~= rxbits;

n_errors = nnz(error_mask);

n_bits = numel(txbits);

ber = n_errors / n_bits;

%% Optional diagnostics

if nargout > 2

    info.n_bits = n_bits;
    info.n_errors = n_errors;

    info.error_mask = error_mask;
    info.error_indices = find(error_mask);

    info.ber = ber;

end

end
