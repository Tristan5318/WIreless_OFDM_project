function H=track(Z,H0,p)
%TRACK Static, independent VV or predictive common-phase tracking.

switch p.tracker

    case 'none'

        H=repmat(H0,1,size(Z,2));

    case 'vv'

        H=track_phase(Z,H0, ...
            struct('method','viterbi_viterbi'));

    case 'predictive'

        H=complex(zeros(size(Z)));

        phase=0;
        rate=0;

        active=p.q>0 & abs(H0)>=p.min_gain;

        for n=1:size(Z,2)

            valid=active & abs(Z(:,n))>p.min_gain;

            predicted=phase+rate;

            if any(valid)

                z=Z(valid,n)./H0(valid);

                % Pool fourth-power phase observations.

                c=mean(-exp(4j*(angle(z)-predicted)));

                if abs(c)>0.1

                    innovation=angle(c)/4;

                    current=predicted+innovation;

                    rate=0.65*rate+0.35*(current-phase);

                else

                    current=predicted;

                end

            else

                current=predicted;

            end

            phase=current;

            H(:,n)=H0.*exp(1j*phase);

        end

    otherwise

        error('task4:Tracker','Unknown tracker');

end

% Blind common amplitude tracking for QPSK.

if isfield(p,'gain_tracking') && p.gain_tracking

    active=p.q>0 & ...
        abs(H0)>=max(abs(H0))*0.1 & ...
        abs(H0)>=p.min_gain;

    if any(active)

        g=median(abs(Z(active,:))./abs(H0(active)),1);

        g=max(g,1e-3);

        H=H.*g;

    end

end

end
