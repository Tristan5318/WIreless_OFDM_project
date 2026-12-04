
function ofdm_samples = ofdm_rx_resampling(ofdm_samples_os, conf)
% OFDM_RX_RESAMPLING Convert audio-rate baseband
% samples to the native OFDM sampling rate.
%
% Inputs:
%   ofdm_samples_os : Complex vector at conf.f_s
%   conf            : System configuration
%
% Output:
%   ofdm_samples    : Complex column vector
%                     at conf.ofdm.bandwidth

    validateattributes(ofdm_samples_os, {'numeric'}, ...
        {'vector', 'finite', 'nonempty'});

    ofdm_samples_os = ofdm_samples_os(:);

    %% Downsampling

    if conf.ofdm.os_factor > 1

        ofdm_samples = resample( ...
            ofdm_samples_os, ...
            conf.ofdm.bandwidth, ...
            conf.f_s);

    else

        ofdm_samples = ofdm_samples_os;

    end

end