
function r = downconvert(x, fc, fs)
% DOWNCONVERT Convert passband to complex baseband.
%
% Inputs:
%   x  : Real or complex passband vector
%   fc : Carrier frequency [Hz]
%   fs : Sampling frequency [Hz]
%
% Output:
%   r  : Complex column vector before lowpass filtering
%
% Real inputs support physical audio recordings.
% Complex inputs support complex-valued channel emulators.
%
% The factor 2 preserves the original real-passband
% mixer convention.

%% Validate inputs

validateattributes(x, {'numeric'}, ...
    {'vector', 'finite', 'nonempty'});

validateattributes(fs, {'numeric'}, ...
    {'scalar', 'real', 'finite', 'positive'});

validateattributes(fc, {'numeric'}, ...
    {'scalar', 'real', 'finite', ...
    'positive', '<', fs/2});

x = double(x(:));

%% Time vector

t = (0:numel(x)-1).' / fs;

%% Complex mixing

carrier = exp(-1j * 2*pi*fc*t);

r = 2 * x .* carrier;

end
