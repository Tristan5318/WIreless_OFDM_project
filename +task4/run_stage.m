function [results,details]=run_stage(stage,trials)
%RUN_STAGE Reproducible Task 4 experiments.

if nargin<2
    trials=3;
end

validateattributes(trials,{'numeric'}, ...
    {'scalar','integer','positive'});

profiles={};

names={};

switch lower(char(stage))

    %% TASK 4.1 - CP optimization

    case 'cp'

        for C=[0 1 2 4 8 12 16 20 22 23 24 32 256]

            put(sprintf('CP=%d',C),struct('C',C));

        end

        snrs=[Inf 15 5 0 -5];


    %% TASK 4.2 - Numerology

    case 'numerology'

        % Constant payload of 51200 bits.

        for id=[2 3]

            for N=[128 256 512 1024]

                for C=[0 24 32 64]

                    o=struct('N',N,'C',C, ...
                        'Nd',25600/N,'channel_id',id);

                    if id==2
                        o.tracker='vv';
                    end

                    put(sprintf('ID%d N%d CP%d',id,N,C),o);

                end

            end

        end

        snrs=[Inf 5];


    %% TASK 4.3 - Higher-order QAM

    case 'qam'

        % Exactly 49152 bits for every modulation.

        for q=[2 4 6]

            o=struct('q',q*ones(512,1), ...
                'Nd',49152/(512*q));

            put(sprintf('%d-QAM',2^q),o);

        end

        snrs=[Inf 20 15 10 5 0];


    %% TASK 4.4 - Channel estimation and equalization

    case 'estimation'

        for Nt=[1 2 4]

            for e={'ls','delay_ls'}

                o=struct('Nt',Nt, ...
                    'scheme','16-QAM', ...
                    'Nd',25, ...
                    'estimator',e{1}, ...
                    'delay_window',[-2 32]);

                put(sprintf('Nt%d %s ZF',Nt,e{1}),o);

                if Nt>=2

                    o.equalizer='mmse';

                    put(sprintf('Nt%d %s MMSE',Nt,e{1}),o);

                end

            end

        end

        % ID5: common amplitude tracking.

        for g=[false true]

            o=struct('channel_id',5, ...
                'C',256,'gain_tracking',g);

            put(sprintf('ID5 gain tracking %d',g),o);

        end

        snrs=[Inf 15 10 5];


    %% TASK 4.5 - Predictive phase tracking

    case 'tracking'

        for N=[256 512 1024]

            for m={'none','vv','predictive'}

                o=struct('N',N,'C',32, ...
                    'Nd',25600/N,'channel_id',2, ...
                    'tracker',m{1});

                put(sprintf('N%d %s',N,m{1}),o);

            end

        end

        snrs=[Inf 15];


    %% TASK 4.6 - Adaptive allocation

    case 'allocation'

        % Independent calibration and shifted preamble.
        % The normal detection threshold remains unchanged.

        common=struct( ...
            'channel_id',4, ...
            'C',256, ...
            'Nt',4, ...
            'Nd',50, ...
            'preamble_symbols',125, ...
            'preamble_rate',250, ...
            'preamble_shift_hz',750);

        cal=task4.profile(common);

        [x,~,~,~]=task4.capture(cal,15,90001);

        try

            [~,rd]=task4.rx(x,cal);

        catch ME

            if any(strcmp(ME.identifier, ...
                {'frame_sync:NoDetection', ...
                 'extract_frame:IncompleteFrame'}))

                fprintf('ID4 calibration failed: %s\n',ME.message);

                fprintf('Inspect shifted preamble.\n');

            end

            rethrow(ME);

        end

        qmask=task4.allocation(rd.H0,rd.noise_var,'qpsk');

        qadapt=task4.allocation(rd.H0,rd.noise_var,'adaptive');

        fprintf('Active carriers: %d\n',nnz(qmask));

        fprintf('Adaptive bits per block: %d\n',sum(qadapt));

        assert(any(qmask>0)&&any(qadapt>0), ...
            'No usable calibrated carriers');

        folder=fullfile( ...
            fileparts(fileparts(mfilename('fullpath'))), ...
            'experiments','results');

        if ~exist(folder,'dir')
            mkdir(folder);
        end

        stamp=char(datetime('now', ...
            'Format','yyyyMMdd_HHmmss_SSS'));

        H_cal=rd.H0;

        noise_var=rd.noise_var;

        calibration_seed=90001;

        save(fullfile(folder, ...
            ['task4_calibration_' stamp '.mat']), ...
            'cal','H_cal','noise_var','qmask','qadapt', ...
            'calibration_seed');

        put('Original centered preamble', ...
            struct('channel_id',4,'C',256));

        put('Shifted preamble all QPSK',common);

        o=common;

        o.q=qmask;

        put('Shifted masked QPSK',o);

        o.q=qadapt;

        put('Shifted adaptive loading',o);

        snrs=[Inf 15 10 5];


    %% TASK 4.7 - Frame overhead

    case 'overhead'

        for np=[125 250 500]

            for Nt=[1 2 4]

                o=struct('preamble_symbols',np,'Nt',Nt);

                put(sprintf('Preamble%d Nt%d',np,Nt),o);

            end

        end

        snrs=[Inf 15 5 0];

    otherwise

        error('task4:Stage','Unknown experiment %s',stage);

end


%% Run common experiment engine

[results,details]=task4.sweep( ...
    profiles,names,snrs,trials, ...
    ['task4_' char(stage)]);

disp(results);


%% Select best tested feasible profiles

ids=unique(results.ChannelID).';

for id=ids

    for snr=snrs

        m=results.ChannelID==id & ...
            results.ExternalSNR_dB==snr & results.Pass;

        if any(m)

            t=results(m,:);

            [~,k]=max(t.Eta);

            disp(t(k,:));

        else

            fprintf('No feasible profile for ID%d SNR=%g dB\n', ...
                id,snr);

        end

    end

end


%% Diagnostic plots

figure('Name',['Task 4 - ' char(stage)]);

tiledlayout(2,2);

for k=1:4

    nexttile;

    hold on;

    for j=1:numel(snrs)

        sel=results.ExternalSNR_dB==snrs(j);

        switch k

            case 1

                y=results.BER_percent(sel);
                label='BER [%]';

            case 2

                y=results.EVM_percent(sel);
                label='Gain-corrected RMS EVM [%]';

            case 3

                y=100*(1-results.Received(sel)./ ...
                    results.Trials(sel));

                label='Frame failures [%]';

            case 4

                y=results.CorrectBitEta(sel);
                label='Correct bit/s/Hz';

        end

        scatter(results.Eta(sel),y,30,'filled', ...
            'DisplayName',sprintf('SNR %g dB',snrs(j)));

    end

    if k==1

        yline(1,'--r','Target','HandleVisibility','off');

    end

    xlabel('Nominal bit/s/Hz');

    ylabel(label);

    grid on;

    legend('Location','best');

end

sgtitle(['Task 4 - ' char(stage)]);


%% Nested profile registration

    function put(name,o)

        profiles{end+1}=task4.profile(o);

        names{end+1}=name;

    end

end
