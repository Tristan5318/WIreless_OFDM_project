function [R,S,folder] = compare(P,cfg,seeds,tag)
%COMPARE Perform real acoustic profile comparison.
%
% Randomized profile order per trial.
% Same seed and matched payload for A/B/C/D.
% Every raw recording is saved before decoding.

assert(~isempty(P));

assert(numel(unique(string({P.name})))==numel(P), ...
    'Profile names must be unique.');

assert(~isempty(seeds));

root = fileparts(fileparts(mfilename('fullpath')));

stamp = char(datetime('now', ...
    'Format','yyyyMMdd_HHmmss_SSS'));

tag = regexprep(char(tag),'[^a-zA-Z0-9_-]','_');

folder = fullfile(root,'experiments','results', ...
    ['task5_' tag '_' stamp]);

capture_dir = fullfile(folder,'captures');

mkdir(capture_dir);

save(fullfile(folder,'experiment_config.mat'), ...
    'P','cfg','seeds','tag');

fprintf('\n====================================\n');

fprintf('REAL ACOUSTIC EXPERIMENT\n');

fprintf('Condition: %s\n',char(cfg.condition));

fprintf('Notes: %s\n',char(cfg.notes));

fprintf('Digital playback scale: %.3f\n', ...
    cfg.playback_scale);

fprintf('Number of recordings: %d\n', ...
    numel(P)*numel(seeds));

fprintf('Results: %s\n',folder);

fprintf('====================================\n');

rows = struct([]);

%% Individual capture loop

for t = 1:numel(seeds)

    seed = seeds(t);

    % Randomize ordering independently of payload.

    stream = RandStream('mt19937ar', ...
        'Seed',seed+1000000);

    order = randperm(stream,numel(P));

    for j = 1:numel(order)

        a = P(order(j));

        fprintf('\nTrial %d/%d | %s\n', ...
            t,numel(seeds),char(a.name));

        %% Generate payload and waveform

        rng(seed,'twister');

        b = randi([0 1],a.nbits,1);

        [tx,td] = task5.transmit(a,b);

        %% Physical playback and capture

        [x,ai] = task5.audio_capture(tx,cfg);

        %% SAVE BEFORE RECEIVER EXECUTION

        filename = sprintf( ...
            'trial_%03d_%s',t,char(a.name));

        file = fullfile(capture_dir, ...
            [filename '.mat']);

        save(file, ...
            'x','b','tx','td','a','cfg', ...
            'ai','seed','t','-v7');

        fprintf('Raw capture saved: %s\n',file);

        if cfg.save_wav

            audiowrite(fullfile(capture_dir, ...
                [filename '_rx.wav']), ...
                x,cfg.fs,'BitsPerSample',24);

        end

        %% Decode

        [r,~] = task5.evaluate( ...
            x,b,td,a,cfg.target_ber);

        %% Additional experimental metadata

        r.Profile = a.name;

        r.Trial = t;

        r.Seed = seed;

        r.Condition = string(cfg.condition);

        r.PlaybackScale = cfg.playback_scale;

        r.TXPeak = ai.tx_peak;

        r.RXPeak = ai.rx_peak;

        r.RXRMS = ai.rx_rms;

        r.BackgroundRMS = ai.background_rms;

        r.ClipFraction = ai.clip_fraction;

        r.ClipSuspected = ai.clip_suspected;

        r.Recorded_s = ai.recorded_s;

        r.Playback_s = ai.playback_s;

        r.EtaWithPadding = ...
            a.nbits/(a.conf.ofdm.bandwidth*ai.playback_s);

        if r.Received

            r.CorrectBitEtaWithPadding = ...
                r.EtaWithPadding* ...
                (1-r.BitErrors/r.PayloadBits);

        else

            r.CorrectBitEtaWithPadding = 0;

        end

        % A clipped capture does not qualify.
        r.Pass = r.Pass && ~ai.clip_suspected;

        r.CaptureFile = string(file);

        save(file,'r','-append');

        if isempty(rows)
    rows = r;
else
    rows(end+1) = r;
end

        R = struct2table(rows);

        % Incremental save after every recording.
        writetable(R,fullfile(folder,'trials.csv'));

        save(fullfile(folder,'trials.mat'),'R');

        fprintf(['RX=%d | BER=%.5f %% | EVM=%.4f %% | ' ...
            'Sync=%.4f | Pass=%d\n'], ...
            r.Received,r.BER_percent, ...
            r.EVM_percent,r.SyncScore,r.Pass);

        if ~r.Received

            fprintf('Failure: %s\n', ...
                char(r.FailureReason));

        end

    end

end

%% Aggregate results by profile

summary_rows = struct([]);

for k = 1:numel(P)

    a = P(k);

    t = R(R.Profile==a.name,:);

    decoded = t(t.Received,:);

    attempted_bits = sum(t.PayloadBits);

    decoded_bits = sum(decoded.PayloadBits);

    total_errors = sum(decoded.BitErrors);

    correct_bits = decoded_bits-total_errors;

    z = struct();

    z.Profile = a.name;

    z.PayloadBits = a.nbits;

    z.Eta = a.eta;

    z.Frame_s = a.T;

    z.Trials = height(t);

    z.Received = height(decoded);

    z.FrameFailure_percent = ...
        100*(1-height(decoded)/height(t));

    z.ClippedTrials = nnz(t.ClipSuspected);

    if decoded_bits > 0

        z.BER_percent = 100*total_errors/decoded_bits;

        z.WorstBER_percent = max(decoded.BER_percent);

        z.EVM_percent = sqrt(mean( ...
            decoded.EVM_percent.^2,'omitnan'));

    else

        z.BER_percent = NaN;

        z.WorstBER_percent = NaN;

        z.EVM_percent = NaN;

    end

    z.EtaWithPadding = mean(t.EtaWithPadding);

    z.CorrectBitEta = ...
        a.eta*correct_bits/attempted_bits;

    z.CorrectBitEtaWithPadding = ...
        mean(t.CorrectBitEtaWithPadding);

    z.MeanSyncScore = mean(t.SyncScore,'omitnan');

    z.PassedTrials = nnz(t.Pass);

    z.AllPass = ...
        height(t)==numel(seeds) && all(t.Pass);

    if isempty(summary_rows)
    summary_rows = z;
else
    summary_rows(end+1) = z;
end

end

S = struct2table(summary_rows);

writetable(S,fullfile(folder,'summary.csv'));

save(fullfile(folder,'summary.mat'), ...
    'R','S','P','cfg','seeds');

fprintf('\n====================================\n');

fprintf('EXPERIMENT SUMMARY\n');

fprintf('====================================\n');

disp(S);

%% Plots

if cfg.show_plots

    f = figure('Name',['Task 5 - ' tag]);

    tiledlayout(2,2);

    nexttile;

    bar(S.BER_percent);

    hold on;

    yline(100*cfg.target_ber,'--r','Target');

    set(gca,'XTick',1:height(S), ...
        'XTickLabel',cellstr(S.Profile));

    xtickangle(25);

    ylabel('BER [%]');

    title('BER on decoded frames');

    grid on;


    nexttile;

    bar([S.Eta S.CorrectBitEta ...
        S.CorrectBitEtaWithPadding]);

    set(gca,'XTick',1:height(S), ...
        'XTickLabel',cellstr(S.Profile));

    xtickangle(25);

    ylabel('bit/s/Hz');

    legend('Nominal','Correct bits', ...
        'Correct bits with padding', ...
        'Location','best');

    title('Spectral efficiency');

    grid on;


    nexttile;

    bar(S.EVM_percent);

    set(gca,'XTick',1:height(S), ...
        'XTickLabel',cellstr(S.Profile));

    xtickangle(25);

    ylabel('EVM [%]');

    title('Decoded-symbol EVM');

    grid on;


    nexttile;

    bar(100*S.Received./S.Trials);

    set(gca,'XTick',1:height(S), ...
        'XTickLabel',cellstr(S.Profile));

    xtickangle(25);

    ylabel('Frame detection [%]');

    ylim([0 105]);

    title('Reception success');

    grid on;

    sgtitle(['Physical channel - ' char(cfg.condition)], ...
        'Interpreter','none');

    savefig(f,fullfile(folder,'comparison.fig'));

    exportgraphics(f, ...
        fullfile(folder,'comparison.png'), ...
        'Resolution',180);

end

fprintf('\nResults saved in:\n%s\n',folder);

end
