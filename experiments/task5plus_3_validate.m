clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

[A,C,cfg,~] = task5plus.reference();

%% Load latest completed screening

files = dir(fullfile(root,'experiments','results', ...
    'task5_plus_screen_*','plus_screen_state.mat'));

assert(~isempty(files), ...
    'Run task5plus_2_screen first.');

[~,j] = max([files.datenum]);

source = fullfile(files(j).folder,files(j).name);

d = load(source);

Q = d.Q;

%% Preselect the winner for each target

selected = strings(1,2);

targets = [1 10];

for k = 1:2

    if targets(k)==1
        idx = find(Q.Pass1);
    else
        idx = find(Q.Pass10);
    end

    if isempty(idx)

        fprintf('No screening winner for BER < %g %%.\n', ...
            targets(k));

        selected(k) = "";

    else

        [~,j] = max(Q.Eta(idx));

        row = idx(j);

        selected(k) = string(Q.Profile(row));

        fprintf('\nSelected for BER < %g %%:\n',targets(k));

        disp(Q(row,:));

    end
end

%% Include both validated reference profiles

P = [A C];

for k = 1:numel(selected)

    if strlength(selected(k))==0
        continue;
    end

    already = any(arrayfun(@(a) ...
        string(a.name)==selected(k),P));

    if already
        continue;
    end

    j = find(arrayfun(@(a) ...
        string(a.name)==selected(k),d.P),1);

    assert(~isempty(j));

    P(end+1) = d.P(j);

end

%% Independent physical validation

cfg.n_trials = 5;

seeds = 850000+(1:cfg.n_trials);

fprintf('\nFINAL INDEPENDENT PHYSICAL VALIDATION\n');

fprintf('Profiles: %d\n',numel(P));

fprintf('Recordings: %d\n', ...
    numel(P)*numel(seeds));

input('Press ENTER to start.','s');

[R,S,folder] = task5.compare( ...
    P,cfg,seeds,'plus_validation');

V = task5plus.report(S,folder);

%% Verify each preselected candidate

for k = 1:2

    fprintf('\nVALIDATION OF SCREENING WINNER: %g %%\n', ...
        targets(k));

    if strlength(selected(k))==0

        fprintf('No candidate was selected.\n');
        continue;

    end

    idx = find(string(V.Profile)==selected(k),1);

    assert(~isempty(idx));

    if targets(k)==1
        passed = V.Pass1(idx);
    else
        passed = V.Pass10(idx);
    end

    disp(V(idx,:));

    if passed

        fprintf('INDEPENDENT VALIDATION PASSED\n');

    else

        fprintf('INDEPENDENT VALIDATION FAILED\n');

    end

end

%% Save final validated candidates

mask1 = V.Pass1;
mask10 = V.Pass10;

winner1 = V([],:);
winner10 = V([],:);

ids = find(mask1);

if ~isempty(ids)
    [~,j] = max(V.Eta(ids));
    winner1 = V(ids(j),:);
end

ids = find(mask10);

if ~isempty(ids)
    [~,j] = max(V.Eta(ids));
    winner10 = V(ids(j),:);
end

fprintf('\nBEST VALIDATED PROFILE: BER < 1 %%\n');
disp(winner1);

fprintf('\nBEST VALIDATED PROFILE: BER < 10 %%\n');
disp(winner10);

save(fullfile(folder,'final_winners.mat'), ...
    'winner1','winner10','selected','targets', ...
    'P','cfg','V','R','S','source','seeds');

fprintf('\nFINAL VALIDATION COMPLETED\n%s\n',folder);