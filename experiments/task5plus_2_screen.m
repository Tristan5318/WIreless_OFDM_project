clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

[~,C,cfg,source] = task5plus.reference();

%% Calibration from previous independent training captures

cal = task5plus.calibrate(source);

%% Candidate profiles

P = repmat(C,1,0);

payload = 49152;

for q = [6 8]

    M = 2^q;

    % ---------------------------------------------
    % CP sweep: same numerology, training, preamble.
    % ---------------------------------------------

    for cp = [8 16 24 32 64]

        name = sprintf('U%d_N512_C%d_T1_P125',M,cp);

        if q == 6 && cp == 24

            % Preserve the independently validated reference.
            a = C;

        else

            a = task5plus.make( ...
                C,name,512,cp,1,125,q,payload);

        end

        P(end+1) = a;

    end

    % ---------------------------------------------
    % Numerology sweep.
    % ---------------------------------------------

    for N = [256 1024]

        name = sprintf('U%d_N%d_C24_T1_P125',M,N);

        P(end+1) = task5plus.make( ...
            C,name,N,24,1,125,q,payload);

    end

    % ---------------------------------------------
    % Additional training.
    % ---------------------------------------------

    name = sprintf('U%d_N512_C24_T2_P125',M);

    P(end+1) = task5plus.make( ...
        C,name,512,24,2,125,q,payload);

    % ---------------------------------------------
    % Shorter preamble.
    % ---------------------------------------------

    name = sprintf('U%d_N512_C24_T1_P64',M);

    P(end+1) = task5plus.make( ...
        C,name,512,24,1,64,q,payload);

end

%% Mixed 64/256-QAM candidates

% Allocate 256-QAM to the strongest subcarriers.

for nHigh = [128 256 384]

    q = 6*ones(512,1);

    q(cal.order(end-nHigh+1:end)) = 8;

    name = sprintf('M64_256_High%d',nHigh);

    P(end+1) = task5plus.make( ...
        C,name,512,24,1,125,q,payload);

end

%% Protect the weakest frequencies using 16-QAM

q = 6*ones(512,1);

q(cal.order(1:64)) = 4;

q(cal.order(end-192+1:end)) = 8;

P(end+1) = task5plus.make( ...
    C,'M16_64_256_Protected', ...
    512,24,1,125,q,payload);

%% Display candidate design table

rows = {};

for k = 1:numel(P)

    a = P(k);
    p = a.p;

    rows(end+1,:) = {
        string(a.name)
        p.N
        p.C
        p.Nt
        p.preamble_symbols
        sum(p.q==4)
        sum(p.q==6)
        sum(p.q==8)
        a.nbits
        a.T
        a.eta
    }';

end

Design = cell2table(rows,'VariableNames',{
    'Profile'
    'N'
    'CP'
    'Training'
    'Preamble'
    'Carriers16'
    'Carriers64'
    'Carriers256'
    'PayloadBits'
    'Frame_s'
    'Eta'
});

disp(Design);

%% Physical screening

cfg.n_trials = 2;

seeds = 840000+(1:cfg.n_trials);

fprintf('\nPHYSICAL THROUGHPUT SCREENING\n');

fprintf('Candidates: %d\n',numel(P));

fprintf('Recordings: %d\n', ...
    numel(P)*numel(seeds));

fprintf('\nDo not change geometry, gain or audio settings.\n');

input('Press ENTER to start.','s');

[R,S,folder] = task5.compare( ...
    P,cfg,seeds,'plus_screen');

Q = task5plus.report(S,folder);

writetable(Design,fullfile(folder,'candidate_design.csv'));

%% Save calibration and frequency allocations

f = figure('Name','Adaptive bit loading calibration');

tiledlayout(2,1);

nexttile;

freq = (-256:255)*2000/512;

plot(freq,fftshift(cal.relative_dB));

xlabel('Baseband frequency [Hz]');
ylabel('Relative gain [dB]');

title('Training-based channel calibration');

grid on;

nexttile;

hold on;

for k = 1:numel(P)

    if startsWith(string(P(k).name),"M")

        stairs(freq,fftshift(P(k).p.q), ...
            'DisplayName',char(P(k).name));

    end
end

xlabel('Baseband frequency [Hz]');
ylabel('Bits per subcarrier');

ylim([0 9]);

legend('Location','best','Interpreter','none');

grid on;

savefig(f,fullfile(folder,'allocation.fig'));

exportgraphics(f,fullfile(folder,'allocation.png'), ...
    'Resolution',180);

save(fullfile(folder,'plus_screen_state.mat'), ...
    'P','cfg','R','S','Q','cal','Design','seeds');

fprintf('\nSCREENING COMPLETED\n%s\n',folder);