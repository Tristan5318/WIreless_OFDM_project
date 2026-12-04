function [P,T] = collect()

[~,C,J,~,jointFolder] = task5ultimate.reference();

P = C([]);

rows = {};

% Include previous joint optimization and all new stages.

sources = {};

sources{end+1} = load( ...
    fullfile(jointFolder,'joint_state.mat'));

for tag = ["probe","screen","refine"]

    [d,~] = task5ultimate.latest(tag,false);

    if ~isempty(d)
        sources{end+1} = d;
    end

end

for j = 1:numel(sources)

    d = sources{j};

    for k = 1:height(d.Q)

        name = string(d.Q.Profile(k));

        a = task5ultimate.pick(d.P,name);

        if ~any(string({P.name})==name)

            P(end+1) = a;

        end

        rows(end+1,:) = {
            name
            d.Q.Eta(k)
            d.Q.CorrectBitEta(k)
            d.Q.CorrectBitEtaWithPadding(k)
            d.Q.BER_percent(k)
            d.Q.WorstBER_percent(k)
            d.Q.Pass1(k)
            d.Q.Pass10(k)
        }';

    end

end

T0 = cell2table(rows,'VariableNames',{
    'Profile'
    'Eta'
    'CorrectBitEta'
    'CorrectBitEtaWithPadding'
    'BER_percent'
    'WorstBER_percent'
    'Pass1'
    'Pass10'
});

%% Merge repeated profiles conservatively
%
% A repeated candidate passes only if it passed in every
% screening session where it was measured.

names = unique(T0.Profile,'stable');

rows = {};

for k = 1:numel(names)

    q = T0(T0.Profile==names(k),:);

    rows(end+1,:) = {
        names(k)
        q.Eta(1)
        min(q.CorrectBitEta)
        min(q.CorrectBitEtaWithPadding)
        mean(q.BER_percent,'omitnan')
        max(q.WorstBER_percent,[],'omitnan')
        all(q.Pass1)
        all(q.Pass10)
        height(q)
    }';

end

T = cell2table(rows,'VariableNames',{
    'Profile'
    'Eta'
    'CorrectBitEta'
    'CorrectBitEtaWithPadding'
    'MeanSessionBER_percent'
    'WorstBER_percent'
    'Pass1'
    'Pass10'
    'ScreeningSessions'
});

T = sortrows(T,'Eta','descend');

end