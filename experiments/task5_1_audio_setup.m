clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

cfg = task5.settings();

fprintf('\nAVAILABLE AUDIO DEVICES\n');

info = audiodevinfo();

fprintf('\nInput devices:\n');

for k = 1:numel(info.input)

    fprintf('ID %d: %s\n', ...
        info.input(k).ID, ...
        info.input(k).Name);

end

fprintf('\nOutput devices:\n');

for k = 1:numel(info.output)

    fprintf('ID %d: %s\n', ...
        info.output(k).ID, ...
        info.output(k).Name);

end

fprintf('\nRequested configuration:\n');

disp(cfg);

input_supported = audiodevinfo( ...
    1,cfg.fs,cfg.bits,1);

output_supported = audiodevinfo( ...
    0,cfg.fs,cfg.bits,cfg.output_channels);

fprintf('Compatible input device ID: %d\n', ...
    input_supported);

fprintf('Compatible output device ID: %d\n', ...
    output_supported);

if input_supported < 0 || output_supported < 0

    warning('No compatible audio device was found.');

end

if cfg.input_device >= 0

    assert(audiodevinfo(1,cfg.input_device, ...
        cfg.fs,cfg.bits,1), ...
        'Selected microphone is incompatible.');

end

if cfg.output_device >= 0

    assert(audiodevinfo(0,cfg.output_device, ...
        cfg.fs,cfg.bits,cfg.output_channels), ...
        'Selected speaker is incompatible.');

end

fprintf('\nNo sound has been played.\n');

fprintf('Configure devices in +task5/settings.m if needed.\n');

fprintf('Use a low initial speaker volume.\n');

fprintf('Disable audio enhancement and AGC when possible.\n');
