function Q = report(S,folder)
% Evaluate both reliability constraints independently
% of the original task5 Pass flag.

Q = S;

valid = Q.Received == Q.Trials & ...
        Q.Trials > 0 & ...
        Q.ClippedTrials == 0 & ...
        isfinite(Q.WorstBER_percent);

Q.Pass1 = valid & Q.WorstBER_percent < 1;
Q.Pass10 = valid & Q.WorstBER_percent < 10;

disp(Q(:,{
    'Profile'
    'PayloadBits'
    'Eta'
    'CorrectBitEta'
    'CorrectBitEtaWithPadding'
    'BER_percent'
    'WorstBER_percent'
    'EVM_percent'
    'Pass1'
    'Pass10'
}));

for threshold = [1 10]

    if threshold == 1
        mask = Q.Pass1;
    else
        mask = Q.Pass10;
    end

    idx = find(mask);

    fprintf('\nBER TARGET: %g %%\n',threshold);

    if isempty(idx)

        fprintf('No qualified profile.\n');

    else

        [~,j] = max(Q.Eta(idx));
        winner = idx(j);

        disp(Q(winner,:));

    end
end

writetable(Q,fullfile(folder, ...
    'dual_threshold_summary.csv'));

% Pareto plots use worst observed BER, rather than mean BER.

f = figure('Name','Efficiency-reliability tradeoff');

tiledlayout(1,2);

nexttile;

draw_frontier( ...
    Q.Eta,Q.WorstBER_percent,valid);

xlabel('Nominal efficiency [bit/s/Hz]');
ylabel('Worst trial BER [%]');
title('Nominal spectral efficiency');

nexttile;

draw_frontier( ...
    Q.CorrectBitEtaWithPadding, ...
    Q.WorstBER_percent,valid);

xlabel('Correct-bit efficiency with padding [bit/s/Hz]');
ylabel('Worst trial BER [%]');
title('Correct-bit spectral efficiency');

savefig(f,fullfile(folder,'pareto.fig'));

exportgraphics(f,fullfile(folder,'pareto.png'), ...
    'Resolution',180);

save(fullfile(folder,'dual_threshold_results.mat'),'Q');

end

function draw_frontier(x,y,valid)

hold on;
grid on;

idx = valid & isfinite(x) & isfinite(y);

scatter(x(idx),y(idx),40,'filled', ...
    'DisplayName','Measured candidates');

% Keep non-dominated points:
% higher efficiency and lower worst-case BER.

ids = find(idx);

if ~isempty(ids)

    [~,order] = sortrows( ...
        [y(ids),-x(ids)],[1 2]);

    ids = ids(order);

    frontier = [];

    best = -Inf;

    for k = 1:numel(ids)

        j = ids(k);

        if x(j)>best

            frontier(end+1) = j;
            best = x(j);

        end
    end

    plot(x(frontier),y(frontier),'-o', ...
        'LineWidth',1.5, ...
        'DisplayName','Pareto frontier');

end

yline(1,'--r','1%', ...
    'HandleVisibility','off');

yline(10,'--k','10%', ...
    'HandleVisibility','off');

legend('Location','best');

end