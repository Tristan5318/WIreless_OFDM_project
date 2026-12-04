
function conf = default_config(overrides)
% DEFAULT_CONFIG Build and validate the system configuration.
%
% Usage:
%   conf = default_config();
%   conf = default_config(overrides);

    if nargin == 0
        overrides = struct();
    end

    %% 1. Default parameters

    % Transmission system
    conf.audiosystem = 'emulator';
    conf.emulator_idx = 1;
    conf.emulator_snr = 100;

    % Audio parameters
    conf.f_s = 48000;
    conf.f_c = 8000;
    conf.bitsps = 16;

    conf.audio.peak_limit = 0.8;
    conf.audio.pad_seconds = 1;

    % Single-carrier preamble
    conf.sc.f_sym = 1000;
    conf.sc.nsyms = 500;
    conf.sc.rolloff = 0.22;
    conf.sc.pulse_span_half = 20;
    conf.sc.seed = 42;

    % OFDM parameters
    conf.ofdm.bandwidth = 2000;
    conf.ofdm.ncarrier = 512;
    conf.ofdm.cplen = 256;
    conf.ofdm.n_data_symbols = 50;
    conf.ofdm.n_training_symbols = 1;
    conf.ofdm.training_seed = 123;

    % FFT normalization
    % Supported: 'unitary', 'standard'
    conf.ofdm.fft_normalization = 'unitary';

    % Modulation
    conf.modulation.scheme = 'QPSK';

    % Channel estimation
    conf.channel_estimation.method = 'ls';

    % Equalization
    conf.equalization.method = 'zf';
    conf.equalization.min_gain = 1e-10;

    % Phase tracking
    conf.phase_tracking.method = 'none';

    % Frame synchronization
    conf.frame_sync.method = 'correlation';
    conf.frame_sync.min_score = 0.3;

    % Debugging and reproducibility
    conf.debug.level = 'summary';
    conf.experiment.seed = 1;

    %% 2. Apply user overrides

    conf = merge_config(conf, overrides);

    %% 3. Validate configuration

    validate_config(conf);

    %% 4. Derived parameters

    spec = modulation_spec(conf.modulation.scheme);

    N = conf.ofdm.ncarrier;
    C = conf.ofdm.cplen;
    Nd = conf.ofdm.n_data_symbols;
    Nt = conf.ofdm.n_training_symbols;
    B = conf.ofdm.bandwidth;

    % Modulation
    conf.modulation_order = spec.bits_per_symbol;

    % Baseline: all subcarriers carry data
    conf.ofdm.data_idx = (1:N).';

    K = numel(conf.ofdm.data_idx);

    conf.nbits = K * Nd * conf.modulation_order;

    % OFDM sampling and dimensions
    conf.ofdm.spacing = B / N;
    conf.ofdm.os_factor = conf.f_s / B;

    conf.ofdm.block_samples = N + C;
    conf.ofdm.total_bb_samples = (N + C) * (Nt + Nd);

    % Preamble oversampling
    conf.sc.os_factor = conf.f_s / conf.sc.f_sym;

    conf.sc.txpulse_length = ...
        conf.sc.pulse_span_half * conf.sc.os_factor;

    conf.sc.txpulse = rrc( ...
        conf.sc.os_factor, ...
        conf.sc.rolloff, ...
        conf.sc.txpulse_length);

end


%% Local helper: recursive configuration merge

function base = merge_config(base, overrides)

    assert(isstruct(overrides) && isscalar(overrides), ...
        'Overrides must be a scalar structure.');

    fields = fieldnames(overrides);

    for i = 1:numel(fields)

        name = fields{i};

        if ~isfield(base, name)
            error('Unknown configuration field: %s', name);
        end

        if isstruct(base.(name))
            base.(name) = merge_config( ...
                base.(name), overrides.(name));
        else
            base.(name) = overrides.(name);
        end

    end

end


%% Local helper: configuration validation

function validate_config(conf)

    N = conf.ofdm.ncarrier;
    C = conf.ofdm.cplen;
    B = conf.ofdm.bandwidth;
    Fs = conf.f_s;
    fc = conf.f_c;
    Rp = conf.sc.f_sym;

    % Sampling rates and signal dimensions
    positive_integer(N);
    positive_integer(B);
    positive_integer(Fs);
    positive_integer(Rp);
    positive_integer(conf.ofdm.n_data_symbols);
    positive_integer(conf.sc.nsyms);
    positive_integer(conf.sc.pulse_span_half);

    validateattributes(C, {'numeric'}, ...
        {'scalar', 'real', 'finite', 'integer', ...
         'nonnegative', '<=', N});

    assert(isequal(conf.ofdm.n_training_symbols, 1), ...
        'Baseline supports one training block.');

    % Resampler compatibility
    assert(mod(Fs, B) == 0, ...
        'Audio rate must be a multiple of OFDM bandwidth.');

    assert(mod(Fs, Rp) == 0, ...
        'Audio rate must be a multiple of preamble symbol rate.');

    % Preamble filter
    validateattributes(conf.sc.rolloff, {'numeric'}, ...
        {'scalar', 'real', 'finite', '>=', 0, '<=', 1});

    alpha = conf.sc.rolloff;

    if alpha > 0

        ratio = (Fs / Rp) / (4 * alpha);

        assert(ratio ~= floor(ratio), ...
            'Unsupported RRC parameters: singular denominator.');

    end

    % Frequency placement and filtering
    validateattributes(fc, {'numeric'}, ...
        {'scalar', 'real', 'finite', 'positive'});

    cutoff = 0.75 * B;
    preamble_bw = Rp * (1 + alpha) / 2;

    assert(preamble_bw < cutoff, ...
        'Receiver lowpass is too narrow for the preamble.');

    assert(fc > cutoff && fc + cutoff < Fs / 2, ...
        'Carrier frequency incompatible with sampling rate.');

    % Channel emulator
    validateattributes(conf.emulator_idx, {'numeric'}, ...
        {'scalar', 'integer', '>=', 1, '<=', 5});

    validateattributes(conf.emulator_snr, {'numeric'}, ...
        {'scalar', 'real', 'finite'});

    % Audio settings
    assert(ismember(conf.bitsps, [8 16 24]), ...
        'Unsupported audio bit depth.');

    validateattributes(conf.audio.peak_limit, {'numeric'}, ...
        {'scalar', 'real', 'finite', '>', 0, '<=', 1});

    validateattributes(conf.audio.pad_seconds, {'numeric'}, ...
        {'scalar', 'real', 'finite', 'nonnegative'});

    % Algorithm parameters
    validateattributes(conf.frame_sync.min_score, {'numeric'}, ...
        {'scalar', 'real', 'finite', '>=', 0, '<=', 1});

    validateattributes(conf.equalization.min_gain, {'numeric'}, ...
        {'scalar', 'real', 'finite', 'positive'});

    check_choice(conf.audiosystem, ...
        ["emulator", "audio"]);

    check_choice(conf.ofdm.fft_normalization, ...
        ["unitary", "standard"]);

    check_choice(conf.channel_estimation.method, "ls");

    check_choice(conf.equalization.method, "zf");

    check_choice(conf.frame_sync.method, "correlation");

    check_choice(conf.phase_tracking.method, ...
        ["none", "viterbi_viterbi"]);

    check_choice(conf.debug.level, ...
        ["none", "summary", "full"]);

    % Modulation compatibility
    spec = modulation_spec(conf.modulation.scheme);

    if strcmp(conf.phase_tracking.method, 'viterbi_viterbi')

        assert(spec.name == "QPSK", ...
            'This phase tracker requires QPSK.');

    end

    % Reproducibility
    seeds = {conf.sc.seed, conf.ofdm.training_seed, ...
             conf.experiment.seed};

    for i = 1:numel(seeds)

        validateattributes(seeds{i}, {'numeric'}, ...
            {'scalar', 'real', 'finite', 'integer', ...
             'nonnegative', '<=', 2^32 - 1});

    end

end


%% Local helper: positive integer validation

function positive_integer(value)

    validateattributes(value, {'numeric'}, ...
        {'scalar', 'real', 'finite', 'integer', 'positive'});

end


%% Local helper: configuration option validation

function check_choice(value, allowed)

    valid_text = (ischar(value) && isrow(value)) || ...
                 (isstring(value) && isscalar(value));

    assert(valid_text, 'Expected a method name.');

    assert(any(string(value) == allowed), ...
        'Unsupported configuration option.');

end
