function [results,details]=sweep(profiles,names,snrs,trials,tag)
%SWEEP Common evaluator for any extended profile.

assert(numel(profiles)==numel(names));

N=numel(profiles)*numel(snrs);

rows=cell(N,1);

details=cell(N,1);

k=0;

for i=1:numel(profiles)

    p=profiles{i};

    for j=1:numel(snrs)

        k=k+1;

        nerr=0;
        nbits=0;
        received=0;

        evm=nan(trials,1);
        soft_evm=evm;
        measured=evm;
        trial_ber=evm;
        failure=strings(trials,1);

        for t=1:trials

            [x,b,td,ni]=task4.capture(p,snrs(j),100+t);

            measured(t)=ni.measured_snr_db;

            try

                [bh,rd]=task4.rx(x,p);

            catch ME

                if any(strcmp(ME.identifier, ...
                    {'frame_sync:NoDetection', ...
                     'extract_frame:IncompleteFrame'}))

                    failure(t)=string(ME.message);

                    continue;

                end

                rethrow(ME);

            end

            assert(numel(bh)==numel(b));

            err=nnz(bh~=b);

            nerr=nerr+err;

            nbits=nbits+numel(b);

            received=received+1;

            trial_ber(t)=err/numel(b);

            active=p.q>0;

            a=td.A_data(active,:);

            ah=rd.A_hat(active,:);

            u=rd.U(active,:);

            evm(t)=norm(ah(:)-a(:))/norm(a(:));

            soft_evm(t)=norm(u(:)-a(:))/norm(a(:));

        end

        ber=nerr/nbits;

        pass=received==trials && ber<.01;

        rows{k}=table( ...
            string(names{i}), ...
            p.channel_id,p.N,p.C,p.Nd,p.Nt,nnz(p.q), ...
            p.nbits,snrs(j),mean(measured),p.T,p.eta, ...
            100*ber, ...
            100*sqrt(mean(evm.^2,'omitnan')), ...
            100*sqrt(mean(soft_evm.^2,'omitnan')), ...
            received,trials, ...
            p.eta*(nbits-nerr)/(p.nbits*trials),pass, ...
            'VariableNames',{ ...
            'Profile','ChannelID','N','CP','Nd','Nt', ...
            'ActiveCarriers','PayloadBits', ...
            'ExternalSNR_dB','MeasuredSNR_dB', ...
            'Frame_s','Eta','BER_percent', ...
            'EVM_percent','OutputEVM_percent', ...
            'Received','Trials','CorrectBitEta','Pass'});

        details{k}=struct( ...
            'profile',p, ...
            'trial_ber',trial_ber, ...
            'evm',evm, ...
            'measured_snr',measured, ...
            'failure_reason',failure);

        disp(rows{k});

    end

end

results=vertcat(rows{:});

root=fileparts(fileparts(mfilename('fullpath')));

folder=fullfile(root,'experiments','results');

if ~exist(folder,'dir')
    mkdir(folder);
end

stamp=char(datetime('now', ...
    'Format','yyyyMMdd_HHmmss_SSS'));

file=fullfile(folder,[tag '_' stamp]);

save([file '.mat'], ...
    'results','details','profiles','names','snrs','trials');

writetable(results,[file '.csv']);

fprintf('Saved: %s\n',file);

end
