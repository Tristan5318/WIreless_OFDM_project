
function x = upconvert(s, fc, fs)
% UPCONVERT Convert complex baseband to real passband.
%
% s  : Complex baseband vector
% fc : Carrier frequency [Hz]
% fs : Sampling frequency [Hz]
% x  : Real passband column vector

%% Validate inputs

validateattributes(s, {'numeric'}, ...
    {'vector', 'finite', 'nonempty'});

validateattributes(fs, {'numeric'}, ...
    {'scalar', 'real', 'finite', 'positive'});

validateattributes(fc, {'numeric'}, ...
    {'scalar', 'real', 'finite', ...
    'positive', '<', fs/2});

s = double(s(:));

%% Time vector

t = (0:numel(s)-1).' / fs;

%% Complex mixing

carrier = exp(1j * 2*pi*fc*t);

%% Convert to real passband

x = real(s .* carrier);

end
