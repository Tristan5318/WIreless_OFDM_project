clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

[~,C,J,cfg,source] = task5ultimate.reference();

[probe,probeFolder] = task5ultimate.latest('probe');

cal512 = task5ultimate.calibrate(source,512);

cal1024 = task5ultimate.calibrate(source,1024);

%% Select promising 1024-QAM geometry from probe

Q = probe.Q;

idx = find(startsWith(string(Q.Profile),"U1024_") & ...
    Q.Received==Q.Trials & ...
    isfinite(Q.WorstBER_percent));

assert(~isempty(idx), ...
    'No decoded 1024-QAM candidates.');

qualified = idx(Q.Pass10(idx));

if ~isempty(qualified)

    [~,j] = max(Q.Eta(qualified));

    chosen = qualified(j);

else

    [~,j] = min(Q.WorstBER_percent(idx));

    chosen = idx(j);

end

base = task5ultimate.pick( ...
    probe.P,Q.Profile(chosen));

N = base.p.N;
cp = base.p.C;

if N==512

    cal = cal512;

else

    cal = cal1024;

end

fprintf('\nSELECTED HIGH-ORDER GEOMETRY\n');

fprintf('N=%d | CP=%d\n',N,cp);

P = C([]);

%% --------------------------------------------------------
% PART A: TARGET 1 PERCENT
%
% Add 256-QAM only to the best 64-QAM subcarriers.
% Use small increments to explore the boundary.
% ---------------------------------------------------------

for fraction = [0.025 0.05 0.10 0.20]

    q = task5ultimate.allocation( ...
        cal1024,6,8,fraction);

    name = sprintf('R64_256_N1024_H%d',sum(q==8));

    P(end+1) = task5ultimate.make( ...
        C,name,1024,24,1,64,q,49152);

end

% Protect weakest frequencies while increasing the
% modulation on the best ones.

nProtect = round(0.05*1024);

q = task5ultimate.allocation( ...
    cal1024,6,8,0.10,nProtect,4);

P(end+1) = task5ultimate.make( ...
    C,'R16_64_256_Protected', ...
    1024,24,1,64,q,49152);

%% --------------------------------------------------------
% PART B: TARGET 10 PERCENT
%
% Explore intermediate 256/1024-QAM allocations.
% ---------------------------------------------------------

for fraction = [0.125 0.25 0.50 0.75 0.875]

    q = task5ultimate.allocation( ...
        cal,8,10,fraction);

    name = sprintf('M256_1024_N%d_C%d_H%d', ...
        N,cp,sum(q==10));

    P(end+1) = task5ultimate.make( ...
        C,name,N,cp,1,64,q,49152);

end

%% --------------------------------------------------------
% PART C: EXPLORE THE 1024/4096-QAM REGION
% ---------------------------------------------------------

if Q.Pass10(chosen)

    fractions = [0.25 0.50 0.75];

else

    % Even when uniform 1024-QAM fails, measure one
    % more aggressive mixed point for the frontier.
    fractions = 0.50;

end

for fraction = fractions

    q = task5ultimate.allocation( ...
        cal,10,12,fraction);

    name = sprintf('M1024_4096_N%d_C%d_H%d', ...
        N,cp,sum(q==12));

    P(end+1) = task5ultimate.make( ...
        C,name,N,cp,1,64,q,49152);

end

%% --------------------------------------------------------
% PART D: PAYLOAD LENGTH EXPERIMENT
%
% 122880 bits is divisible by 6,8,10,12 times either
% 512 or 1024 subcarriers.
% ---------------------------------------------------------

for m = [8 10 12]

    name = sprintf('LONG_U%d_N%d_C%d', ...
        2^m,N,cp);

    P(end+1) = task5ultimate.make( ...
        C,name,N,cp,1,64,m,122880);

end

%% Matched short-payload 256-QAM comparison

P(end+1) = task5ultimate.make( ...
    C,sprintf('MATCH_U256_N%d_C%d',N,cp), ...
    N,cp,1,64,8,49152);

%% Run physical screening

seeds = 930000+(1:2);

meta = struct();

meta.cal512 = cal512;
meta.cal1024 = cal1024;
meta.probe_source = probeFolder;
meta.calibration_source = source;

[R,S,folder,Q] = task5ultimate.execute( ...
    P,cfg,seeds,'screen',meta);

%% Calibration figure

f = figure('Name','Subcarrier quality calibration');

tiledlayout(2,2);

for k = 1:2

    if k==1
        c = cal512;
    else
        c = cal1024;
    end

    freq = (-c.N/2:c.N/2-1)*2000/c.N;

    nexttile;

    plot(freq,fftshift(c.relative_gain_dB));

    xlabel('Baseband frequency [Hz]');
    ylabel('Relative channel gain [dB]');

    title(sprintf('CFR, N=%d',c.N));

    grid on;

    nexttile;

    plot(freq,fftshift(c.quality_dB));

    xlabel('Baseband frequency [Hz]');
    ylabel('Effective quality [dB]');

    title(sprintf('EVM-based quality, N=%d',c.N));

    grid on;

end

savefig(f,fullfile(folder,'quality_calibration.fig'));

exportgraphics(f,fullfile(folder, ...
    'quality_calibration.png'),'Resolution',180);

%% Plot all measured mixed allocations

f = figure('Name','Ultimate mixed bit allocations');

tiledlayout(2,1);

for k = 1:2

    if k==1
        n = 512;
    else
        n = 1024;
    end

    nexttile;

    hold on;

    for j = 1:numel(P)

        p = P(j).p;

        if p.N~=n || numel(unique(p.q))<2
            continue;
        end

        freq = (-n/2:n/2-1)*2000/n;

        stairs(freq,fftshift(p.q), ...
            'DisplayName',char(P(j).name));

    end

    xlabel('Baseband frequency [Hz]');
    ylabel('Bits per subcarrier');

    title(sprintf('Mixed allocations, N=%d',n));

    ylim([0 13]);

    grid on;

    if ~isempty(findobj(gca,'Type','Stair'))

        legend('Location','best','Interpreter','none');

    end

end

savefig(f,fullfile(folder,'mixed_allocations.fig'));

exportgraphics(f,fullfile(folder, ...
    'mixed_allocations.png'),'Resolution',180);

winopen(folder);