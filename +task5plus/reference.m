function [A,C,cfg,folder] = reference()

root = fileparts(fileparts(mfilename('fullpath')));

folder = fullfile(root,'experiments','results', ...
    'task5_ls_validation_20261130_224934_139');

file = fullfile(folder,'experiment_config.mat');

assert(isfile(file),'Validation config not found.');

d = load(file);

ia = find(arrayfun(@(x) ...
    string(x.name) == "A_Baseline",d.P),1);

ic = find(arrayfun(@(x) ...
    string(x.name) == "C_64QAM_LS",d.P),1);

assert(~isempty(ia),'Baseline profile not found.');
assert(~isempty(ic),'64-QAM LS profile not found.');

A = d.P(ia);
C = d.P(ic);

cfg = d.cfg;

assert(abs(cfg.playback_scale-0.30)<1e-12);

cfg.target_ber = 0.01;

cfg.condition = 'static_reference';

cfg.notes = ['Same static geometry as LS validation. ' ...
    'Actual physical distance must be documented.'];

end