%% ANECHOIC CHAMBER - ACOUSTIC CHANNEL MEASUREMENTS
%
% Interactive physical channel characterization.
% Uses the existing task4 OFDM transmitter and receiver.
%
% Same transmitted waveform for all measurement conditions.
% No modification of existing MATLAB functions.

clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

cd(root);
addpath(genpath(root));

%% ==========================================
% CONFIGURATION
% ===========================================

cfg = struct();

cfg.playback_scale = 0.30;
cfg.n_trials = 3;
cfg.seed = 980001;

cfg.fs = 48000;
cfg.bitsps = 16;

cfg.pad_seconds = 1;
cfg.pdp_threshold_dB = -25;

cfg.environment = 'anechoic_chamber';

% Change this label if performing a comparison in another room.

cfg.speaker = input('Speaker model [optional]: ','s');
cfg.microphone = input('Microphone model [optional]: ','s');
cfg.notes = input('Setup notes [optional]: ','s');

%% OFDM channel sounding profile

o = struct();

o.N = 1024;
o.C = 64;
o.Nd = 12;
o.Nt = 2;

o.scheme = 'QPSK';

o.preamble_symbols = 500;
o.preamble_rate = 1000;
o.preamble_shift_hz = 0;

o.estimator = 'ls';
o.equalizer = 'zf';
o.tracker = 'none';
o.gain_tracking = false;

p = task4.profile(o);

B = p.conf.ofdm.bandwidth;

assert(p.conf.f_s == cfg.fs);

%% Generate one fixed reference waveform

rng(cfg.seed);

b = randi([0 1],p.nbits,1);

[tx,td] = task4.tx(b,p);

tx = tx(:);

signal = cfg.playback_scale*tx;

pad = zeros(round(cfg.pad_seconds*cfg.fs),1);

playback = [pad;signal;pad];

% Left audio channel, as in the original framework.

playback = [playback zeros(size(playback))];

assert(max(abs(playback(:)))<1);

a = struct();

a.name = 'ANECHOIC_QPSK_REFERENCE';
a.kind = 'extended';
a.p = p;
a.conf = p.conf;
a.nbits = p.nbits;
a.T = p.T;
a.eta = p.eta;

%% Results folder

stamp = char(datetime('now', ...
    'Format','yyyyMMdd_HHmmss_SSS'));

folder = fullfile(root,'experiments','results', ...
    ['task5_anechoic_' stamp]);

captureFolder = fullfile(folder,'captures');

figureFolder = fullfile(folder,'figures');

mkdir(captureFolder);
mkdir(figureFolder);

save(fullfile(folder,'experiment_config.mat'), ...
    'cfg','p','a','b','td','tx','playback');

%% Display configuration

fprintf('\n====================================\n');
fprintf('ANECHOIC CHANNEL CHARACTERIZATION\n');
fprintf('====================================\n');

fprintf('FFT size: %d\n',p.N);
fprintf('CP: %d samples\n',p.C);
fprintf('CP duration: %.2f ms\n',1000*p.C/B);
fprintf('Training blocks: %d\n',p.Nt);
fprintf('Data blocks: %d\n',p.Nd);
fprintf('Bandwidth: %.0f Hz\n',B);
fprintf('Delay resolution: %.3f ms\n',1000/B);
fprintf('Payload: %d bits\n',p.nbits);
fprintf('Frame duration: %.3f s\n',p.T);
fprintf('Playback duration: %.3f s\n', ...
    size(playback,1)/cfg.fs);
fprintf('Playback peak: %.4f\n', ...
    max(abs(playback(:))));
fprintf('Results: %s\n',folder);

fprintf('\nUse fixed audio gains and disable audio enhancements.\n');
fprintf('Keep the same waveform and playback scale.\n');
fprintf('Confirm comfortable playback volume.\n');

T = table();

conditionID = 0;

%% ==========================================
% INTERACTIVE MEASUREMENT LOOP
% ===========================================

while true

    fprintf('\n====================================\n');
    fprintf('NEW MEASUREMENT CONDITION\n');
    fprintf('====================================\n');

    label = input( ...
        'Condition name [empty to finish]: ','s');

    if isempty(strtrim(label))
        break;
    end

    distance = str2double(input( ...
        'Speaker-microphone distance [m]: ','s'));

    if ~isfinite(distance) || distance<=0
        fprintf('Invalid distance. Try again.\n');
        continue;
    end

    angle_deg = str2double(input( ...
        'Rotation angle [deg, optional]: ','s'));

    notes = input('Condition notes [optional]: ','s');

    conditionID = conditionID+1;

    condition = struct();

    condition.id = conditionID;
    condition.label = label;
    condition.distance_m = distance;
    condition.angle_deg = angle_deg;
    condition.notes = notes;

    safeLabel = regexprep(label,'[^a-zA-Z0-9_-]','_');

    fprintf('\nCondition: %s\n',label);
    fprintf('Distance: %.3f m\n',distance);
    fprintf('Angle: %.1f deg\n',angle_deg);
    fprintf('Trials: %d\n',cfg.n_trials);

    input('Position the equipment and press ENTER.','s');

    %% Repeat physical acquisition

    for trial = 1:cfg.n_trials

        fprintf('\nTrial %d/%d\n',trial,cfg.n_trials);

        name = sprintf('condition_%02d_%s_trial_%02d', ...
            conditionID,safeLabel,trial);

        capturePath = fullfile(captureFolder,[name '.mat']);

        received = false;
        clipped = NaN;

        ber = NaN;
        evm = NaN;
        gain_dB = NaN;
        delaySpan_ms = NaN;
        rmsDelay_ms = NaN;
        coherence = NaN;
        phaseDrift_deg = NaN;
        syncScore = NaN;
        rxPeak = NaN;
        backgroundRMS = NaN;

        failure = "";

        x = [];

        %% Physical audio acquisition

        try

            x = capture_audio(playback,cfg);

            rxPeak = max(abs(x));

            clipped = double(rxPeak>=0.999);

            nBackground = min(numel(x), ...
                round(0.25*cfg.fs));

            backgroundRMS = sqrt(mean( ...
                x(1:nBackground).^2));

            % Save raw waveform BEFORE decoding.

            save(capturePath, ...
                'x','a','b','td','p','cfg', ...
                'condition','trial','rxPeak', ...
                'backgroundRMS','clipped');

            fprintf('RX peak: %.5f\n',rxPeak);
            fprintf('Background RMS: %.6f\n',backgroundRMS);

            %% Ordinary deployable receiver

            [bhat,rd] = task4.rx(x,p);

            assert(numel(bhat)==numel(b), ...
                'Decoded payload length mismatch.');

            ber = 100*mean( ...
                double(bhat(:))~=double(b(:)));

            A = td.A_data;

            Z = rd.Z_data;

            Ah = rd.A_hat;

            assert(isequal(size(A),size(Z)));

            evm = 100*norm(Ah(:)-A(:))/norm(A(:));

            syncScore = rd.sync_relative_peak;

            received = true;

            %% ==================================
            % DATA-AIDED CHANNEL CHARACTERIZATION
            %
            % Known payload used ONLY for analysis.
            % It is not used in ordinary decoding.
            % ===================================

            Hinitial = rd.H0(:);

            Hblocks = Z./A;

            % Average effective frequency response.

            H = sum(Z.*conj(A),2)./ ...
                max(sum(abs(A).^2,2),eps);

            %% Relative effective channel gain

            gain_dB = 20*log10(max( ...
                sqrt(mean(abs(H).^2)),eps));

            %% Channel impulse response / PDP

            h = ifft(H);

            [~,peakIndex] = max(abs(h));

            % Align the strongest path to delay zero.
            % Absolute propagation time is not measured.

            hAligned = fftshift( ...
                circshift(h,1-peakIndex));

            tau_ms = 1000* ...
                (-p.N/2:p.N/2-1)'/B;

            powerDelay = abs(hAligned).^2;

            powerDelay = powerDelay/max(powerDelay);

            pdp_dB = 10*log10( ...
                max(powerDelay,1e-12));

            significant = ...
                pdp_dB>=cfg.pdp_threshold_dB;

            delaySpan_ms = ...
                max(tau_ms(significant))- ...
                min(tau_ms(significant));

            weights = powerDelay(significant);

            delays = tau_ms(significant);

            weights = weights/sum(weights);

            meanDelay = sum(weights.*delays);

            rmsDelay_ms = sqrt(sum( ...
                weights.*(delays-meanDelay).^2));

            %% Temporal channel evolution

            common = sum(conj(H).*Hblocks,1)/ ...
                max(sum(abs(H).^2),eps);

            commonGain_dB = 20*log10( ...
                max(abs(common),eps));

            commonPhase_deg = ...
                unwrap(angle(common))*180/pi;

            commonPhase_deg = ...
                commonPhase_deg-commonPhase_deg(1);

            phaseDrift_deg = ...
                commonPhase_deg(end);

            H1 = Hblocks(:,1:end-1);
            H2 = Hblocks(:,2:end);

            coh = abs(sum(conj(H1).*H2,1))./ ...
                max(sqrt(sum(abs(H1).^2,1).* ...
                sum(abs(H2).^2,1)),eps);

            coherence = mean(coh);

            f_Hz = (-p.N/2:p.N/2-1)'*B/p.N;

            blockTime_s = ...
                (0:p.Nd-1)*(p.N+p.C)/B;

            %% Save derived channel information

            save(capturePath, ...
                'H','Hinitial','Hblocks', ...
                'h','hAligned','tau_ms','pdp_dB', ...
                'f_Hz','commonGain_dB', ...
                'commonPhase_deg','coh', ...
                'blockTime_s','ber','evm', ...
                'gain_dB','delaySpan_ms', ...
                'rmsDelay_ms','coherence', ...
                'syncScore','rd','-append');

            fprintf('BER: %.5f %%\n',ber);
            fprintf('EVM: %.3f %%\n',evm);
            fprintf('Effective gain: %.3f dB\n',gain_dB);
            fprintf('Delay span: %.3f ms\n',delaySpan_ms);
            fprintf('RMS delay spread: %.3f ms\n',rmsDelay_ms);
            fprintf('Coherence: %.6f\n',coherence);
            fprintf('Phase drift: %.3f deg\n',phaseDrift_deg);

            if clipped
                fprintf('WARNING: Digital clipping detected.\n');
            end

        catch ME

            failure = string(ME.message);

            fprintf('Measurement error: %s\n',ME.message);

        end

        %% Store trial statistics

        row = table( ...
            conditionID,string(label), ...
            distance,angle_deg,trial, ...
            received,clipped,ber,evm, ...
            gain_dB,delaySpan_ms,rmsDelay_ms, ...
            coherence,phaseDrift_deg, ...
            syncScore,rxPeak,backgroundRMS, ...
            failure, ...
            'VariableNames',{ ...
            'ConditionID','Condition', ...
            'Distance_m','Angle_deg','Trial', ...
            'Received','Clipped','BER_percent', ...
            'EVM_percent','Gain_dB', ...
            'DelaySpan_ms','RMSDelay_ms', ...
            'Coherence','PhaseDrift_deg', ...
            'SyncScore','RXPeak','BackgroundRMS', ...
            'Failure'});

        if isempty(T)
            T = row;
        else
            T = [T;row];
        end

        % Save immediately to prevent losing results.

        writetable(T,fullfile(folder,'trials.csv'));

        save(fullfile(folder,'measurement_state.mat'), ...
            'T','cfg','p','a');

        %% Diagnostic figures

        if received && isfinite(delaySpan_ms)

            try

                fig = figure('Name',name, ...
                    'Position',[100 100 1200 800]);

                tiledlayout(2,3);

                % 1. Channel frequency response

                nexttile;

                plot(f_Hz, ...
                    20*log10(max(abs(fftshift(H)),eps)), ...
                    'LineWidth',1.4);

                hold on;

                plot(f_Hz, ...
                    20*log10(max(abs(fftshift(Hinitial)),eps)), ...
                    '--');

                xlabel('Baseband frequency [Hz]');
                ylabel('Effective gain [dB]');
                title('Channel frequency response');
                legend('Data-aided','Initial LS');
                grid on;

                % 2. Relative power delay profile

                nexttile;

                plot(tau_ms,pdp_dB,'LineWidth',1.4);

                hold on;

                yline(cfg.pdp_threshold_dB,'--r');

                xlim([-20 50]);
                ylim([-70 5]);

                xlabel('Relative delay [ms]');
                ylabel('Normalized PDP [dB]');
                title('Power delay profile');
                grid on;

                % 3. Channel magnitude over time

                nexttile;

                imagesc(blockTime_s,f_Hz, ...
                    20*log10(max( ...
                    abs(fftshift(Hblocks,1)),eps)));

                axis xy;

                colorbar;

                xlabel('Time [s]');
                ylabel('Frequency [Hz]');
                title('Channel evolution [dB]');

                % 4. Common phase evolution

                nexttile;

                plot(blockTime_s,commonPhase_deg, ...
                    'o-','LineWidth',1.4);

                xlabel('Time [s]');
                ylabel('Relative phase [deg]');
                title('Common phase');
                grid on;

                % 5. Common amplitude evolution

                nexttile;

                plot(blockTime_s,commonGain_dB, ...
                    'o-','LineWidth',1.4);

                xlabel('Time [s]');
                ylabel('Relative gain [dB]');
                title('Common amplitude');
                grid on;

                % 6. Received QPSK constellation

                nexttile;

                plot(real(Ah(:)),imag(Ah(:)),'.');

                hold on;

                ideal = unique(A(:));

                plot(real(ideal),imag(ideal), ...
                    'rx','MarkerSize',12,'LineWidth',2);

                axis equal;

                xlabel('In-phase');
                ylabel('Quadrature');

                title(sprintf('BER %.3f%% | EVM %.2f%%', ...
                    ber,evm));

                grid on;

                sgtitle(sprintf('%s | %.2f m | %.1f deg', ...
                    label,distance,angle_deg), ...
                    'Interpreter','none');

                exportgraphics(fig, ...
                    fullfile(figureFolder,[name '.png']), ...
                    'Resolution',160);

                savefig(fig, ...
                    fullfile(figureFolder,[name '.fig']));

                drawnow;

                if trial<cfg.n_trials
                    close(fig);
                end

            catch ME

                fprintf('Figure warning: %s\n',ME.message);

            end

        end

    end

    %% Update summary after each condition

    S = summarize_conditions(T);

    writetable(S,fullfile(folder,'summary.csv'));

    save(fullfile(folder,'measurement_state.mat'), ...
        'S','-append');

    fprintf('\nCURRENT MEASUREMENT SUMMARY\n');

    disp(S);

    fprintf('\nMove equipment for the next condition.\n');
    fprintf('Enter an empty condition name to finish.\n');

end

%% ==========================================
% FINAL COMPARISON
% ===========================================

if isempty(T)

    fprintf('No measurements collected.\n');

else

    S = summarize_conditions(T);

    writetable(S,fullfile(folder,'summary.csv'));

    save(fullfile(folder,'measurement_state.mat'), ...
        'T','S','cfg','p','a');

    fprintf('\nFINAL SUMMARY\n');

    disp(S);

    valid = T.Received & T.Clipped==0 & ...
        isfinite(T.DelaySpan_ms);

    if any(valid)

        fig = figure('Name','Anechoic comparison', ...
            'Position',[100 100 1100 750]);

        tiledlayout(2,2);

        nexttile;

        hold on;

        colors = lines(height(S));

        for k = 1:height(S)

            i = find(valid & ...
                T.ConditionID==S.ConditionID(k),1);

            if isempty(i)
                continue;
            end

            safeLabel = regexprep( ...
                char(T.Condition(i)), ...
                '[^a-zA-Z0-9_-]','_');

            name = sprintf( ...
                'condition_%02d_%s_trial_%02d', ...
                T.ConditionID(i),safeLabel,T.Trial(i));

            d = load(fullfile(captureFolder, ...
                [name '.mat']));

            plot(d.f_Hz,20*log10(max( ...
                abs(fftshift(d.H)),eps)), ...
                'Color',colors(k,:), ...
                'LineWidth',1.3, ...
                'DisplayName',char(S.Condition(k)));

        end

        xlabel('Baseband frequency [Hz]');
        ylabel('Effective gain [dB]');
        title('Representative channel frequency responses');
        legend('Location','best','Interpreter','none');
        grid on;

        nexttile;

        bar(S.RelativeGain_dB);

        xticks(1:height(S));
        xticklabels(S.Condition);
        xtickangle(30);

        ylabel('Gain relative to first condition [dB]');
        title('Relative channel attenuation');
        grid on;

        nexttile;

        bar([S.MeanDelaySpan_ms S.MeanRMSDelay_ms]);

        xticks(1:height(S));
        xticklabels(S.Condition);
        xtickangle(30);

        ylabel('Delay [ms]');
        legend('Thresholded span','RMS spread');
        title('Temporal dispersion');
        grid on;

        nexttile;

        bar(S.MeanEVM_percent);

        xticks(1:height(S));
        xticklabels(S.Condition);
        xtickangle(30);

        ylabel('EVM [%]');
        title('Received signal quality');
        grid on;

        exportgraphics(fig, ...
            fullfile(folder,'comparison.png'), ...
            'Resolution',180);

        savefig(fig,fullfile(folder,'comparison.fig'));

    end

end

fprintf('\n====================================\n');
fprintf('MEASUREMENT SESSION COMPLETED\n');
fprintf('====================================\n');
fprintf('Results saved in:\n%s\n',folder);

if ispc
    winopen(folder);
end

%% ==========================================
% LOCAL FUNCTIONS
% ===========================================

function x = capture_audio(playback,cfg)

    player = audioplayer(playback, ...
        cfg.fs,cfg.bitsps);

    recorder = audiorecorder( ...
        cfg.fs,cfg.bitsps,1);

    try

        record(recorder);

        pause(0.5);

        playblocking(player);

        pause(0.5);

        stop(recorder);

        x = getaudiodata(recorder,'double');

        x = x(:);

        assert(~isempty(x),'Empty audio recording.');

    catch ME

        try
            stop(player);
        catch
        end

        try
            stop(recorder);
        catch
        end

        rethrow(ME);

    end

end

function S = summarize_conditions(T)

    ids = unique(T.ConditionID,'stable');

    S = table();

    for k = 1:numel(ids)

        t = T(T.ConditionID==ids(k),:);

        valid = t.Received & ...
            t.Clipped==0 & ...
            isfinite(t.DelaySpan_ms);

        v = t(valid,:);

        row = table( ...
            ids(k),t.Condition(1), ...
            t.Distance_m(1),t.Angle_deg(1), ...
            height(t),sum(t.Received), ...
            sum(t.Clipped==1),height(v), ...
            avg(v.BER_percent), ...
            worst(v.BER_percent), ...
            avg(v.EVM_percent), ...
            avg(v.Gain_dB), ...
            avg(v.DelaySpan_ms), ...
            avg(v.RMSDelay_ms), ...
            avg(v.Coherence), ...
            'VariableNames',{ ...
            'ConditionID','Condition', ...
            'Distance_m','Angle_deg','Trials', ...
            'Received','ClippedTrials','ValidTrials', ...
            'MeanBER_percent','WorstBER_percent', ...
            'MeanEVM_percent','MeanGain_dB', ...
            'MeanDelaySpan_ms','MeanRMSDelay_ms', ...
            'MeanCoherence'});

        if isempty(S)
            S = row;
        else
            S = [S;row];
        end

    end

    ref = find(isfinite(S.MeanGain_dB),1);

    S.RelativeGain_dB = NaN(height(S),1);

    if ~isempty(ref)

        S.RelativeGain_dB = ...
            S.MeanGain_dB-S.MeanGain_dB(ref);

    end

end

function y = avg(x)

    if isempty(x)
        y = NaN;
    else
        y = mean(x,'omitnan');
    end

end

function y = worst(x)

    if isempty(x)
        y = NaN;
    else
        y = max(x);
    end

end