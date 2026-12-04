
function [txsignal, conf, info] = txofdm(txbits, conf)
% TXOFDM Complete acoustic OFDM transmitter.
%
% Inputs:
%   txbits   : Binary payload vector
%   conf     : Shared system configuration
%
% Outputs:
%   txsignal : Real audio signal at conf.f_s
%   conf     : Unchanged system configuration
%   info     : Optional transmitter diagnostics

    %% Configuration

    N = conf.ofdm.ncarrier;
    C = conf.ofdm.cplen;

    Nd = conf.ofdm.n_data_symbols;

    scheme = conf.modulation.scheme;
    normalization = conf.ofdm.fft_normalization;

    debug_level = string(conf.debug.level);

    collect_debug = nargout > 2 && debug_level ~= "none";
    collect_full = collect_debug && debug_level == "full";

    %% 1. Validate payload

    validateattributes(txbits, {'numeric', 'logical'}, ...
        {'vector', 'real', 'finite', 'nonempty'});

    txbits = txbits(:);

    assert(numel(txbits) == conf.nbits, ...
        'Payload length does not match configuration.');

    %% 2. Map payload bits

    symbols = map_bits(txbits, scheme);

    A_data = reshape(symbols, N, Nd);

    %% 3. Generate known training

    A_train = generate_training(conf);

    A = [A_train, A_data];

    %% 4. OFDM modulation

    s_bb = ofdm_modulate(A, C, normalization);

    %% 5. OFDM resampling

    s_os = ofdm_tx_resampling(s_bb, conf);

    s_os = s_os(:);

    assert(numel(s_os) == ...
        conf.ofdm.total_bb_samples * conf.ofdm.os_factor, ...
        'Unexpected OFDM resampling length.');

    %% 6. Generate preamble

    p = generate_preamble(conf);

    %% 7. Assemble frame and balance power

    if collect_debug

        [frame, layout, frameinfo] = build_frame(p, s_os);

    else

        [frame, layout] = build_frame(p, s_os);

    end

    %% 8. Upconversion

    x = upconvert(frame, conf.f_c, conf.f_s);

    %% 9. Audio peak normalization

    peak_before = max(abs(x));

    assert(isfinite(peak_before) && peak_before > 0, ...
        'Invalid transmitter signal peak.');

    audio_gain = conf.audio.peak_limit / peak_before;

    txsignal = audio_gain * x;

    %% 10. Optional diagnostics

    info = struct();

    if collect_debug

        info.layout = layout;

        info.nbits = numel(txbits);

        info.n_samples = numel(txsignal);

        info.duration = numel(txsignal) / conf.f_s;

        info.audio_gain = audio_gain;

        info.peak_before = peak_before;
        info.peak_after = max(abs(txsignal));

        info.audio_power = mean(txsignal.^2);

        info.audio_papr_db = 10*log10( ...
            info.peak_after^2 / info.audio_power);

        info.frame = frameinfo;

    end

    if collect_full

        info.A_train = A_train;
        info.A_data = A_data;
        info.A = A;

        info.s_bb = s_bb;
        info.s_os = s_os;

        info.preamble = p;

        info.frame_bb = frame;

    end

end
