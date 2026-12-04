
function [s_ofdm, info] = extract_frame(r, start_idx, layout)
% EXTRACT_FRAME Extract the OFDM portion of a received frame.
%
% Inputs:
%   r         : Received baseband vector at audio rate
%   start_idx : Estimated preamble start
%   layout    : Expected frame segment lengths
%
% Outputs:
%   s_ofdm : Extracted OFDM signal at audio rate
%   info   : Optional extraction diagnostics

%% Validate inputs

validateattributes(r, {'numeric'}, ...
    {'vector', 'finite', 'nonempty'});

validateattributes(start_idx, {'numeric'}, ...
    {'scalar', 'real', 'finite', ...
    'integer', 'positive'});

validateattributes(layout.preamble_length, {'numeric'}, ...
    {'scalar', 'real', 'finite', ...
    'integer', 'positive'});

validateattributes(layout.ofdm_length, {'numeric'}, ...
    {'scalar', 'real', 'finite', ...
    'integer', 'positive'});

r = r(:);

%% Calculate absolute sample indices

preamble_start = start_idx;

preamble_end = start_idx ...
    + layout.preamble_length - 1;

ofdm_start = preamble_end + 1;

ofdm_end = ofdm_start ...
    + layout.ofdm_length - 1;

%% Check recording boundaries

if ofdm_end > numel(r)

    error('extract_frame:IncompleteFrame', ...
        ['Incomplete received frame. ' ...
        'Expected end: %d, recording length: %d.'], ...
        ofdm_end, numel(r));

end

%% Extract OFDM portion

s_ofdm = r(ofdm_start:ofdm_end);

%% Optional diagnostics

if nargout > 1

    info.preamble_start = preamble_start;
    info.preamble_end = preamble_end;

    info.ofdm_start = ofdm_start;
    info.ofdm_end = ofdm_end;

    info.ofdm_length = numel(s_ofdm);

    info.preamble = r(preamble_start:preamble_end);

    info.preamble_power = mean(abs(info.preamble).^2);

    info.ofdm_power = mean(abs(s_ofdm).^2);

end

end
