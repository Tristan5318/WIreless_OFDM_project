
function S = remove_cp(S_cp, cp_len)
% REMOVE_CP Remove the cyclic prefix from each block.
%
% S_cp   : (N + cp_len) x L matrix
% cp_len : Cyclic prefix length
% S      : N x L time-domain matrix

validateattributes(S_cp, {'numeric'}, ...
    {'2d', 'finite', 'nonempty'});

validateattributes(cp_len, {'numeric'}, ...
    {'scalar', 'real', 'finite', 'integer', ...
    'nonnegative', '<', size(S_cp, 1)});

%% Remove cyclic prefix

S = S_cp(cp_len + 1:end, :);

end
