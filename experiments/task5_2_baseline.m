clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

cfg = task5.settings();

P = task5.load_profiles(cfg);

% Initial physical test: one transmission.
% Increase to 3 or 5 after audio setup is confirmed.

n_trials = 5;
seeds = 711000+(1:n_trials);

fprintf('\nOriginal QPSK baseline on physical audio.\n');

fprintf('Confirm low speaker volume before running.\n');

[R,S,folder] = task5.compare( ...
    P(1),cfg,seeds,'baseline');

if ~S.AllPass

    fprintf('\nBaseline not qualified yet.\n');

    fprintf('Inspect synchronization, clipping and BER.\n');

    fprintf('Adjust setup before comparing profiles.\n');

end
