clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

cfg = task5.settings();

P = task5.load_profiles(cfg);

% Use fixed geometry, audio devices and system volume.
% A0 has the original payload.
% A, B, C and D have identical payloads.

seeds = 720000+(1:cfg.n_trials);

[R,S,folder] = task5.compare( ...
    P,cfg,seeds,'comparison');

feasible = S(S.AllPass,:);

if isempty(feasible)

    fprintf('\nNo profile meets the target in every trial.\n');

else

    [~,idx] = max(feasible.Eta);

    fprintf('\nBest feasible tested profile:\n');

    disp(feasible(idx,:));

end
