
function [start_idx, info] = frame_sync(r, p, options)
% FRAME_SYNC Frame detection using the scaled matched
% filter output, following Topic 2, Section 2.10.
%
% Detection metric:
%   T(k) = abs(p' * r_k)^2 / energy(r_k)
%
% Inputs:
%   r       : Received complex baseband vector
%   p       : Known preamble at the same sampling rate
%   options : Synchronization settings
%
% Outputs:
%   start_idx : Estimated frame start (1-based)
%   info      : Optional synchronization diagnostics

    %% Default options

    if nargin < 3
        options = struct();
    end

    if ~isfield(options, 'method')
        options.method = 'correlation';
    end

    if ~isfield(options, 'min_score')
        options.min_score = 0.3;
    end

    %% Validate inputs

    validateattributes(r, {'numeric'}, ...
        {'vector', 'finite', 'nonempty'});

    validateattributes(p, {'numeric'}, ...
        {'vector', 'finite', 'nonempty'});

    validateattributes(options.min_score, {'numeric'}, ...
        {'scalar', 'real', 'finite', '>=', 0, '<=', 1});

    r = double(r(:));
    p = double(p(:));

    Lr = numel(r);
    Lp = numel(p);

    assert(Lr >= Lp, ...
        'Received signal is shorter than the preamble.');

    Ep = sum(abs(p).^2);

    assert(isfinite(Ep) && Ep > 0, ...
        'Preamble must have finite nonzero energy.');

    %% Detection threshold

    threshold = options.min_score * Ep;

    %% Synchronization method

    method = lower(string(options.method));

    switch method

        case "correlation"

            %% 1. Matched filter output

            nfft = 2^nextpow2(Lr + Lp - 1);

            matched_filter = conj(flipud(p));

            c = ifft( ...
                fft(r, nfft) .* ...
                fft(matched_filter, nfft));

            % Keep complete preamble windows
            correlation = c(Lp:Lr);

            %% 2. Received sliding-window energy

            cumulative_energy = ...
                [0; cumsum(abs(r).^2)];

            Er = cumulative_energy(Lp+1:end) ...
               - cumulative_energy(1:end-Lp);

            Er = max(Er, 0);

            %% 3. Scaled matched filter output
            % Topic 2, Section 2.10:
            % T(k) = |C(k)|^2 / Er(k)

            scores = zeros(size(Er));

            energy_floor = ...
                16 * eps(cumulative_energy(end));

            valid = Er > energy_floor;

            scores(valid) = ...
                abs(correlation(valid)).^2 ...
                ./ Er(valid);

            %% 4. Peak detection

            [peak_score, start_idx] = max(scores);

        otherwise

            error('frame_sync:UnsupportedMethod', ...
                'Unsupported synchronization method.');

    end

    %% Detection validation

    if peak_score <= threshold

        error('frame_sync:NoDetection', ...
            ['Preamble not detected. ' ...
             'Peak score = %.4f, threshold = %.4f.'], ...
            peak_score, threshold);

    end

    %% Optional diagnostics

    if nargout > 1

        info.method = method;

        info.start_idx = start_idx;

        info.peak_score = peak_score;
        info.threshold = threshold;

        info.scores = scores;
        info.correlation = correlation;

        info.received_energy = Er;
        info.preamble_energy = Ep;

        % ML estimate of the scalar preamble channel
        info.estimated_gain = ...
            correlation(start_idx) / Ep;

        info.estimated_phase = ...
            angle(info.estimated_gain);

        info.preamble_length = Lp;
        info.received_length = Lr;

    end

end
