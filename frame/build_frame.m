
function [frame, layout, info] = build_frame(p, s_ofdm)
% BUILD_FRAME Assemble a complete baseband frame.
%
% p      : Preamble at audio sampling rate
% s_ofdm : OFDM training and data at audio sampling rate
%
% frame  : Power-balanced complex baseband frame
% layout : Frame segment positions and lengths
% info   : Optional power diagnostics

%% Validate inputs

validateattributes(p, {'numeric'}, ...
    {'vector', 'finite', 'nonempty'});

validateattributes(s_ofdm, {'numeric'}, ...
    {'vector', 'finite', 'nonempty'});

p = double(p(:));
s_ofdm = double(s_ofdm(:));

%% Calculate average powers

P_preamble = mean(abs(p).^2);

P_ofdm = mean(abs(s_ofdm).^2);

assert(isfinite(P_preamble) && P_preamble > 0, ...
    'Preamble must have finite nonzero power.');

assert(isfinite(P_ofdm) && P_ofdm > 0, ...
    'OFDM signal must have finite nonzero power.');

%% Power balancing

gain_preamble = 1 / sqrt(P_preamble);

gain_ofdm = 1 / sqrt(P_ofdm);

p_balanced = gain_preamble * p;

ofdm_balanced = gain_ofdm * s_ofdm;

%% Concatenation

frame = [p_balanced; ofdm_balanced];

%% Frame layout

layout.preamble_start = 1;
layout.preamble_length = numel(p);

layout.preamble_end = numel(p);

layout.ofdm_start = numel(p) + 1;
layout.ofdm_length = numel(s_ofdm);

layout.ofdm_end = numel(frame);

layout.total_length = numel(frame);

%% Optional diagnostics

if nargout > 2

    info.preamble_power_before = P_preamble;
    info.ofdm_power_before = P_ofdm;

    info.preamble_gain = gain_preamble;
    info.ofdm_gain = gain_ofdm;

    info.preamble_power_after = ...
        mean(abs(p_balanced).^2);

    info.ofdm_power_after = ...
        mean(abs(ofdm_balanced).^2);

    info.frame_power = mean(abs(frame).^2);

    info.peak = max(abs(frame));

    info.papr_db = 10*log10( ...
        info.peak^2 / info.frame_power);

end

end
