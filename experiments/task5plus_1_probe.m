clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

[~,C,cfg,~] = task5plus.reference();

P = C;

P(end+1) = task5plus.make( ...
    C,'U256_N512_C24_T1_P125', ...
    512,24,1,125,8,49152);

P(end+1) = task5plus.make( ...
    C,'U256_N512_C24_T2_P125', ...
    512,24,2,125,8,49152);

cfg.n_trials = 2;

seeds = 830000+(1:cfg.n_trials);

fprintf('\nFIRST PHYSICAL 256-QAM PROBE\n');

fprintf('Profiles: %d\n',numel(P));

fprintf('Recordings: %d\n', ...
    numel(P)*numel(seeds));

fprintf('\nConfirm unchanged geometry and comfortable volume.\n');

input('Press ENTER to start.','s');

[R,S,folder] = task5.compare( ...
    P,cfg,seeds,'plus_probe');

Q = task5plus.report(S,folder);

save(fullfile(folder,'plus_probe_state.mat'), ...
    'P','cfg','R','S','Q');

fprintf('\nPROBE COMPLETED\n%s\n',folder);