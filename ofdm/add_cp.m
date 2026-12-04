
function S_cp = add_cp(S, cp_len)
% ADD_CP Prepend a cyclic prefix to each OFDM block.
%
% S      : N x L time-domain matrix
% cp_len : Cyclic prefix length
% S_cp   : (N + cp_len) x L matrix

validateattributes(S, {'numeric'}, ...
    {'2d', 'finite', 'nonempty'});

N = size(S, 1);

validateattributes(cp_len, {'numeric'}, ...
    {'scalar', 'real', 'finite', 'integer', ...
    'nonnegative', '<=', N});

%% Copy the last cp_len samples

prefix = S(end - cp_len + 1:end, :);

%% Prepend the cyclic prefix

S_cp = [prefix; S];

end
