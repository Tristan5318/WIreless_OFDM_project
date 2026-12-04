clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

[~,C,~,cfg,~] = task5ultimate.reference();

[d,source] = task5ultimate.latest('screen');

P = C([]);

%% Find mixed candidates nearest each BER threshold

for target = [1 10]

    candidates = [];

    for k = 1:height(d.Q)

        if d.Q.Received(k)~=d.Q.Trials(k)
            continue;
        end

        a = task5ultimate.pick( ...
            d.P,d.Q.Profile(k));

        u = unique(a.p.q);

        % Refine ordinary two-order allocations only.
        if numel(u)~=2
            continue;
        end

        if target==1

            wanted = isequal(u(:),[6;8]);

        else

            wanted = isequal(u(:),[8;10]) || ...
                     isequal(u(:),[10;12]);

        end

        if wanted && isfinite(d.Q.WorstBER_percent(k))

            candidates(end+1) = k;

        end

    end

    if isempty(candidates)
        continue;
    end

    distance = abs( ...
        d.Q.WorstBER_percent(candidates)-target);

    [~,j] = min(distance);

    idx = candidates(j);

    a = task5ultimate.pick(d.P,d.Q.Profile(idx));

    p = a.p;

    N = p.N;

    if N==512

        cal = d.meta.cal512;

    else

        cal = d.meta.cal1024;

    end

    qLow = min(p.q);
    qHigh = max(p.q);

    fraction = mean(p.q==qHigh);

    if target==1

        delta = 0.025;

    else

        delta = 0.0625;

    end

    for f = [fraction-delta fraction+delta]

        f = min(1,max(0,f));

        q = task5ultimate.allocation( ...
            cal,qLow,qHigh,f);

        name = sprintf('REF%d_Q%d_%d_N%d_H%d', ...
            target,qLow,qHigh,N,sum(q==qHigh));

        if any(string({P.name})==string(name))
            continue;
        end

        P(end+1) = task5ultimate.make( ...
            C,name,N,p.C,p.Nt, ...
            p.preamble_symbols,q,49152);

    end

end

assert(~isempty(P),'No refinement candidates found.');

%% New physical recordings

seeds = 940000+(1:3);

meta = struct('screen_source',source);

[R,S,folder,Q] = task5ultimate.execute( ...
    P,cfg,seeds,'refine',meta);

winopen(folder);