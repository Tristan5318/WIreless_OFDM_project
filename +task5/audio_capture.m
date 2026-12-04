function [x,info] = audio_capture(tx,s)
%AUDIO_CAPTURE Physical playback and mono recording.
%
% No emulator is used.
% Never normalizes individual recordings.

tx = tx(:);

assert(isreal(tx) && all(isfinite(tx)));

validateattributes(s.playback_scale,{'numeric'}, ...
    {'scalar','real','finite','positive','<=',1});

validateattributes(s.pad_s,{'numeric'}, ...
    {'scalar','real','finite','nonnegative'});

assert(s.record_lead_s >= 0.5);
assert(s.record_tail_s >= 0);

assert(ismember(s.output_channels,[1 2]));

fs = s.fs;

np = round(s.pad_s*fs);

wave = [
    zeros(np,1)
    s.playback_scale*tx
    zeros(np,1)
];

assert(max(abs(wave)) <= 1, ...
    'Playback would digitally clip.');

if s.output_channels == 2

    playback = [wave zeros(size(wave))];

else

    playback = wave;

end

%% Create audio objects

if s.input_device == -1

    rec = audiorecorder(fs,s.bits,1);

else

    rec = audiorecorder( ...
        fs,s.bits,1,s.input_device);

end

if s.output_device == -1

    player = audioplayer(playback,fs,s.bits);

else

    player = audioplayer( ...
        playback,fs,s.bits,s.output_device);

end

cleanup = onCleanup(@() safe_stop(rec,player));

%% Capture

fprintf('Recording and playing %.3f seconds of audio...\n', ...
    numel(wave)/fs);

record(rec);

pause(s.record_lead_s);

playblocking(player);

pause(s.record_tail_s);

stop(rec);

x = getaudiodata(rec,'double');

x = x(:);

assert(~isempty(x) && all(isfinite(x)), ...
    'No valid audio samples were recorded.');

assert(numel(x) >= numel(tx), ...
    'Recording is unexpectedly short.');

%% Capture diagnostics

info = struct();

info.fs = fs;
info.playback_scale = s.playback_scale;

info.tx_peak = max(abs(wave));
info.rx_peak = max(abs(x));

info.rx_rms = sqrt(mean(abs(x).^2));

info.clip_fraction = mean(abs(x)>=0.99);

info.clip_suspected = any(abs(x)>=0.99);

info.recorded_s = numel(x)/fs;

info.playback_s = numel(wave)/fs;

info.frame_s = numel(tx)/fs;

% Approximate ambient noise measurement from the
% recording lead interval, before playback starts.
n0 = min(numel(x),round(0.25*fs));

background = x(1:n0);

background = background-mean(background);

info.background_rms = sqrt(mean(background.^2));

info.timestamp = char(datetime('now'));

fprintf('TX peak: %.4f | RX peak: %.4f\n', ...
    info.tx_peak,info.rx_peak);

fprintf('Background RMS: %.6f\n',info.background_rms);

if info.clip_suspected

    warning('task5:Clipping', ...
        'Possible digital input clipping detected.');

end

clear cleanup;

end


function safe_stop(rec,player)

try
    stop(player);
catch
end

try
    stop(rec);
catch
end

end
