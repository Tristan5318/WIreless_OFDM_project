function [A,C,J,cfg,folder] = reference()

root = fileparts(fileparts(mfilename('fullpath')));

files = dir(fullfile(root,'experiments','results', ...
    'task5_plus_joint_*','joint_state.mat'));

assert(~isempty(files),'Joint experiment not found.');

[~,k] = max([files.datenum]);

folder = files(k).folder;

d = load(fullfile(folder,files(k).name));

J = reshape(d.P,1,[]);

[A,C,~,~] = task5plus.reference();

cfg = d.cfg;

assert(abs(cfg.playback_scale-0.30)<1e-12);

cfg.target_ber = 0.01;

cfg.condition = 'ultimate_static_reference';

cfg.notes = [ ...
    'Same geometry and audio settings as joint optimization. ' ...
    'Actual physical distance must be documented.'];

end