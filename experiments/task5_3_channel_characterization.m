clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

results_dir = fullfile(root,'experiments','results');

% Use the latest baseline experiment.
% No new acoustic transmission is required.

folders = dir(fullfile(results_dir,'task5_baseline_*'));

folders = folders([folders.isdir]);

assert(~isempty(folders), ...
    'Run task5_2_baseline first.');

[~,idx] = max([folders.datenum]);

folder = fullfile(folders(idx).folder, ...
    folders(idx).name);

files = dir(fullfile(folder,'captures','*.mat'));

assert(~isempty(files),'No baseline captures found.');

channels = {};

for k = 1:numel(files)

    file = fullfile(files(k).folder,files(k).name);

    ch = task5.characterize(file);

    if ~isempty(ch)

        channels{end+1,1} = ch;

    end

end

assert(~isempty(channels), ...
    'No baseline capture could be synchronized.');

save(fullfile(folder,'channel_characterization.mat'), ...
    'channels');

%% Representative decoded capture

ch = channels{1};

f = figure('Name','Task 5 - Real channel');

tiledlayout(2,3);

nexttile;

plot(ch.frequency_hz,ch.CFR_dB);

xlabel('Baseband frequency [Hz]');
ylabel('Magnitude [dB]');
title('Effective channel CFR');
grid on;


nexttile;

plot(ch.delay_ms,ch.PDP_dB);

hold on;

yline(-25,'--r');

xlabel('Relative delay [ms]');
ylabel('Relative power [dB]');
title('Training-derived PDP');
grid on;


nexttile;

imagesc(ch.time_s,ch.frequency_hz, ...
    20*log10(max(abs(fftshift(ch.Hdata,1)),eps)));

axis xy;

colorbar;

xlabel('Data time [s]');
ylabel('Baseband frequency [Hz]');
title('Data-aided time-varying CFR');


nexttile;

plot(ch.time_s,ch.gain_relative_dB);

xlabel('Data time [s]');
ylabel('Relative gain [dB]');
title('Common gain variation');
grid on;


nexttile;

plot(ch.time_s,ch.phase_relative_rad*180/pi);

xlabel('Data time [s]');
ylabel('Phase [degrees]');
title('Common phase variation');
grid on;


nexttile;

plot(ch.time_s(2:end),ch.interblock_coherence);

xlabel('Data time [s]');
ylabel('Coherence');
title('Adjacent-block coherence');
ylim([0 1.05]);
grid on;

savefig(f,fullfile(folder,'channel_characterization.fig'));

exportgraphics(f, ...
    fullfile(folder,'channel_characterization.png'), ...
    'Resolution',180);

fprintf('\nCharacterization saved in:\n%s\n',folder);
