clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

cfg = task5.settings();

P = task5.load_profiles(cfg);

% Run this experiment separately for each physical
% condition. Keep volume and digital scale constant.
%
% Example conditions:
% desk_0p5m
% desk_1m
% desk_2m
% different_orientation
% moderate_background_noise

label = input( ...
    'Enter the physical condition label: ','s');

assert(~isempty(strtrim(label)), ...
    'A condition label is required.');

notes = input( ...
    'Describe distance, orientation, noise and volume: ','s');

cfg.condition = label;

cfg.notes = notes;

% Matched-payload comparison.
% Compare A, B, C and D.

seeds = 730000+(1:cfg.n_trials);

[R,S,folder] = task5.compare( ...
    P(2:5),cfg,seeds,['robustness_' label]);
