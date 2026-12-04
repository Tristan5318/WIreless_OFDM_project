clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

[~,T] = task5ultimate.collect();

[d,source] = task5ultimate.latest('validation');

V = d.Q;

folder = source;

f = figure('Name','Complete throughput frontier');

tiledlayout(1,2);

metricNames = {
    'Eta'
    'CorrectBitEtaWithPadding'
};

titles = {
    'Nominal spectral efficiency'
    'Correct-bit efficiency with padding'
};

for k = 1:2

    nexttile;

    hold on;
    grid on;

    metric = metricNames{k};

    x = T.(metric);
    y = T.WorstBER_percent;

    valid = isfinite(x) & isfinite(y);

    scatter(x(valid),y(valid),35,'filled', ...
        'DisplayName','Screening candidates');

    x = V.(metric);
    y = V.WorstBER_percent;

    valid = V.Received==V.Trials & ...
        isfinite(x) & isfinite(y);

    scatter(x(valid),y(valid),70,'d', ...
        'LineWidth',1.5, ...
        'DisplayName','Independent validation');

    ids = find(valid);

    if ~isempty(ids)

        [~,order] = sortrows( ...
            [y(ids),-x(ids)],[1 2]);

        ids = ids(order);

        frontier = [];
        best = -Inf;

        for j = 1:numel(ids)

            idx = ids(j);

            if x(idx)>best

                frontier(end+1) = idx;

                best = x(idx);

            end

        end

        plot(x(frontier),y(frontier),'-o', ...
            'LineWidth',1.5, ...
            'DisplayName','Validated Pareto frontier');

    end

    yline(1,'--r','1%', ...
        'HandleVisibility','off');

    yline(10,'--','10%', ...
        'HandleVisibility','off');

    xlabel('Efficiency [bit/s/Hz]');
    ylabel('Worst trial BER [%]');

    title(titles{k});

    legend('Location','best');

end

savefig(f,fullfile(folder,'complete_frontier.fig'));

exportgraphics(f,fullfile(folder, ...
    'complete_frontier.png'),'Resolution',200);

writetable(T,fullfile(folder, ...
    'complete_screening_summary.csv'));

fprintf('\nGlobal frontier saved in:\n%s\n',folder);