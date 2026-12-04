function [R,S,folder,Q] = execute(P,cfg,seeds,tag,meta)

if nargin<5
    meta = struct();
end

names = string({P.name});

assert(numel(unique(names))==numel(names), ...
    'Duplicate profile names.');

cfg.n_trials = numel(seeds);

assert(abs(cfg.playback_scale-0.30)<1e-12);

rows = {};

for k = 1:numel(P)

    p = P(k).p;

    rows(end+1,:) = {
        string(P(k).name)
        p.N
        p.C
        p.Nt
        p.preamble_symbols
        sum(p.q==0)
        sum(p.q==2)
        sum(p.q==4)
        sum(p.q==6)
        sum(p.q==8)
        sum(p.q==10)
        sum(p.q==12)
        p.Nd
        P(k).nbits
        P(k).T
        P(k).eta
    }';

end

Design = cell2table(rows,'VariableNames',{
    'Profile'
    'N'
    'CP'
    'Training'
    'Preamble'
    'Inactive'
    'QPSK'
    'QAM16'
    'QAM64'
    'QAM256'
    'QAM1024'
    'QAM4096'
    'DataBlocks'
    'PayloadBits'
    'Frame_s'
    'Eta'
});

disp(Design);

fprintf('\nULTIMATE EXPERIMENT: %s\n',char(tag));

fprintf('Profiles: %d\n',numel(P));

fprintf('Trials per profile: %d\n',numel(seeds));

fprintf('Physical recordings: %d\n', ...
    numel(P)*numel(seeds));

fprintf('Keep geometry and audio settings unchanged.\n');

input('Confirm comfortable volume. Press ENTER.','s');

fulltag = ['ultimate_' char(tag)];

[R,S,folder] = task5.compare( ...
    P,cfg,seeds,fulltag);

writetable(Design,fullfile(folder,'candidate_design.csv'));

% Save before the plotting/report stage.
save(fullfile(folder,'experiment_state.mat'), ...
    'P','cfg','seeds','R','S','Design','meta');

Q = task5plus.report(S,folder);

save(fullfile(folder,'stage_state.mat'), ...
    'P','cfg','seeds','R','S','Q','Design','meta');

fprintf('\nCOMPLETED: %s\n',folder);

end