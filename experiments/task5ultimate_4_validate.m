clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

[A,C,J,cfg,~] = task5ultimate.reference();

[Candidates,T] = task5ultimate.collect();

disp(T);

%% Include previously validated references and the
% two winners from joint optimization.

P = A;

P(end+1) = task5ultimate.pick( ...
    J,'U64_N1024_C24_T1_P125');

P(end+1) = task5ultimate.pick( ...
    J,'U256_N512_C8_T1_P125');

P(end+1) = task5ultimate.pick( ...
    J,'J64_N1024_C16_P64');

P(end+1) = task5ultimate.pick( ...
    J,'J256_N512_C0_P64');

%% Select two strongest candidates for each threshold

selected = strings(0,1);

for target = [1 10]

    if target==1

        idx = find(T.Pass1);

    else

        idx = find(T.Pass10);

    end

    if isempty(idx)
        continue;
    end

    [~,order] = sort(T.Eta(idx),'descend');

    idx = idx(order);

    idx = idx(1:min(2,numel(idx)));

    selected = [selected;T.Profile(idx)];

end

%% Include optimum for correct-bit efficiency with padding

idx = find(T.Pass10);

if ~isempty(idx)

    [~,j] = max(T.CorrectBitEtaWithPadding(idx));

    selected(end+1) = T.Profile(idx(j));

end

selected = unique(selected,'stable');

for k = 1:numel(selected)

    if any(string({P.name})==selected(k))
        continue;
    end

    P(end+1) = task5ultimate.pick( ...
        Candidates,selected(k));

end

%% Independent validation with new payload seeds

seeds = 950000+(1:5);

meta = struct();

meta.screening = T;
meta.selected = selected;

[R,S,folder,V] = task5ultimate.execute( ...
    P,cfg,seeds,'validation',meta);

%% Final selection for both BER targets and three metrics

metrics = {
    'Eta'
    'CorrectBitEta'
    'CorrectBitEtaWithPadding'
};

rows = {};

for target = [1 10]

    if target==1

        valid = find(V.Pass1);

    else

        valid = find(V.Pass10);

    end

    fprintf('\nFINAL VALIDATION TARGET %g %%\n',target);

    if isempty(valid)

        fprintf('No qualified profile.\n');
        continue;

    end

    for k = 1:numel(metrics)

        metric = metrics{k};

        [~,j] = max(V.(metric)(valid));

        idx = valid(j);

        fprintf('\nMaximum %s\n',metric);

        disp(V(idx,:));

        rows(end+1,:) = {
            target
            string(metric)
            V.Profile(idx)
            V.(metric)(idx)
            V.BER_percent(idx)
            V.WorstBER_percent(idx)
        }';

    end

end

Winners = cell2table(rows,'VariableNames',{
    'BERTarget_percent'
    'Objective'
    'Profile'
    'Efficiency'
    'MeanBER_percent'
    'WorstBER_percent'
});

disp(Winners);

writetable(T,fullfile(folder, ...
    'all_screening_candidates.csv'));

writetable(Winners,fullfile(folder, ...
    'final_winners.csv'));

save(fullfile(folder,'ultimate_final.mat'), ...
    'P','cfg','R','S','V','Winners', ...
    'T','selected','seeds');

fprintf('\nULTIMATE VALIDATION COMPLETED\n');

winopen(folder);