
function [rxbits, conf, info] = rxofdm(rxsignal, conf)
% RXOFDM Complete acoustic OFDM receiver.
%
% Inputs:
%   rxsignal : Real or complex passband signal at conf.f_s
%   conf     : Shared system configuration
%
% Outputs:
%   rxbits : Decoded payload bits
%   conf   : Unchanged system configuration
%   info   : Optional receiver diagnostics

    %% Configuration

    N = conf.ofdm.ncarrier;
    C = conf.ofdm.cplen;

    Nt = conf.ofdm.n_training_symbols;
    Nd = conf.ofdm.n_data_symbols;

    scheme = conf.modulation.scheme;
    normalization = conf.ofdm.fft_normalization;

    debug_level = string(conf.debug.level);

    collect_debug = nargout > 2 && debug_level ~= "none";
    collect_full = collect_debug && debug_level == "full";

    %% 1. Validate received audio

    validateattributes(rxsignal, {'numeric'}, ...
        {'vector', 'finite', 'nonempty'});

    rxsignal = double(rxsignal(:));

    %% 2. Downconversion

    r_mixed = downconvert( ...
        rxsignal, conf.f_c, conf.f_s);

    %% 3. Lowpass filtering

    cutoff = 0.75 * conf.ofdm.bandwidth;

    r_filtered = ofdmlowpass(r_mixed, conf, cutoff);

    %% 4. Generate local references

    p = generate_preamble(conf);

    A_train = generate_training(conf);

    %% 5. Reconstruct expected frame layout

    layout.preamble_length = numel(p);

    layout.ofdm_length = ...
        conf.ofdm.total_bb_samples ...
        * conf.ofdm.os_factor;

    %% 6. Frame synchronization

    if collect_debug

        [start_idx, syncinfo] = frame_sync( ...
            r_filtered, p, conf.frame_sync);

    else

        start_idx = frame_sync( ...
            r_filtered, p, conf.frame_sync);

    end

    %% 7. Extract OFDM portion

    r_ofdm = extract_frame( ...
        r_filtered, start_idx, layout);

    %% 8. OFDM resampling

    r_bb = ofdm_rx_resampling(r_ofdm, conf);

    assert(numel(r_bb) == conf.ofdm.total_bb_samples, ...
        'Unexpected received OFDM signal length.');

    %% 9. OFDM demodulation

    Z = ofdm_demodulate(r_bb, N, C, normalization);

    assert(isequal(size(Z), [N, Nt+Nd]), ...
        'Unexpected number of received OFDM blocks.');

    %% 10. Separate training and payload

    Z_train = Z(:, 1:Nt);

    Z_data = Z(:, Nt+1:end);

    %% 11. Channel estimation

    H0 = estimate_channel( ...
        Z_train, A_train, ...
        conf.channel_estimation.method);

    %% 12. Phase tracking

    if collect_full

        [H, phaseinfo] = track_phase( ...
            Z_data, H0, conf.phase_tracking);

    else

        H = track_phase( ...
            Z_data, H0, conf.phase_tracking);

    end

    %% 13. Equalization

    if collect_debug

        [A_hat, eqinfo] = equalize_channel( ...
            Z_data, H, conf.equalization);

    else

        A_hat = equalize_channel( ...
            Z_data, H, conf.equalization);

    end

    %% 14. Demapping

    if collect_full

        [rxbits, demapinfo] = demap_bits( ...
            A_hat(:), scheme);

    else

        rxbits = demap_bits(A_hat(:), scheme);

    end

    assert(numel(rxbits) == conf.nbits, ...
        'Decoded payload length does not match configuration.');

    %% 15. Optional diagnostics

    info = struct();

    if collect_debug

        info.nbits = numel(rxbits);

        info.n_received_samples = numel(rxsignal);

        info.received_power = mean(abs(rxsignal).^2);

        info.received_peak = max(abs(rxsignal));

        info.frame_start = start_idx;

        info.ofdm_start = start_idx ...
            + layout.preamble_length;

        info.ofdm_end = info.ofdm_start ...
            + layout.ofdm_length - 1;

        info.sync_peak = syncinfo.peak_score;

        info.sync_threshold = syncinfo.threshold;

        info.sync_relative_peak = ...
            syncinfo.peak_score / syncinfo.preamble_energy;

        info.H0 = H0;

        info.invalid_equalizer_symbols = ...
            eqinfo.n_invalid;

        info.invalid_equalizer_fraction = ...
            eqinfo.invalid_fraction;

    end

    if collect_full

        info.r_mixed = r_mixed;
        info.r_filtered = r_filtered;

        info.r_ofdm = r_ofdm;
        info.r_bb = r_bb;

        info.Z = Z;
        info.Z_train = Z_train;
        info.Z_data = Z_data;

        info.A_train = A_train;

        info.H = H;
        info.A_hat = A_hat;

        info.sync = syncinfo;
        info.phase_tracking = phaseinfo;
        info.equalization = eqinfo;
        info.demapping = demapinfo;

    end

end
