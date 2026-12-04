function s = settings()
%SETTINGS Common acoustic experiment parameters.
%
% Keep these settings fixed when comparing profiles.

s = struct();

% -1 selects the default operating system device.
s.input_device = 1;
s.output_device = 4;

s.fs = 48000;
s.bits = 16;

% 1 = mono playback.
% 2 = stereo playback, left channel only.
s.output_channels = 1;

% Additional digital attenuation applied to the
% already peak-normalized transmitter waveform.
% Start conservatively and adjust only during setup.
s.playback_scale = 0.30;

% Silence surrounding the transmitted frame.
s.pad_s = 1;

% Recording margins around playback.
s.record_lead_s = 0.75;
s.record_tail_s = 0.75;

% Experimental parameters.
s.target_ber = 0.01;
s.n_trials = 5;

% Describe the physical setup before each experiment.
s.condition = 'baseline_50cm';
s.notes = 'Distance 50 cm, static channel, quiet room, not really 50';

% Save diagnostic plots.
s.show_plots = true;

% Optional WAV export, in addition to mandatory MAT files.
s.save_wav = false;

% Known Task 4 result.
root = fileparts(fileparts(mfilename('fullpath')));

s.profiles_file = fullfile( ...
    root,'experiments','results', ...
    'task5_candidate_profiles_20261127_124340_704.mat');

end
