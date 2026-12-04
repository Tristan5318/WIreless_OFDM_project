
function [H, info] = track_phase(Z, H0, options)
% TRACK_PHASE Track per-subcarrier channel phase.
%
% Z       : N x L received OFDM data symbols
% H0      : N x 1 initial channel estimate
% options : Phase tracking settings
%
% H       : N x L channel estimates
% info    : Optional tracking diagnostics
%
% Supported methods:
%   'none'            : Static channel estimate
%   'viterbi_viterbi' : Fourth-power QPSK phase tracking
%
% The Viterbi-Viterbi method assumes the QPSK
% constellation defined in modulation_spec.m.

    %% Default options

    if nargin < 3
        options = struct();
    end

    if ~isfield(options, 'method')
        options.method = 'none';
    end

    %% Validate inputs

    validateattributes(Z, {'numeric'}, ...
        {'2d', 'finite', 'nonempty'});

    validateattributes(H0, {'numeric'}, ...
        {'column', 'finite', 'nonempty'});

    N = size(Z, 1);
    L = size(Z, 2);

    assert(numel(H0) == N, ...
        'Invalid initial channel dimensions.');

    %% Initial channel parameters

    magnitude = abs(H0);

    initial_phase = angle(H0);

    method = lower(string(options.method));

    collect_debug = nargout > 1;

    if collect_debug

        phase_history = zeros(N, L);

        phase_increment = zeros(N, L);

        update_mask = false(N, L);

    end

    %% Select phase tracking algorithm

    switch method

        case "none"

            H = repmat(H0, 1, L);

            if collect_debug

                phase_history = repmat( ...
                    initial_phase, 1, L);

            end


        case "viterbi_viterbi"

            H = complex(zeros(N, L));

            phase_previous = initial_phase;

            %% Process OFDM blocks sequentially

            for n = 1:L

                z = Z(:, n);

                % Only carriers with a usable phase
                % observation are updated.

                valid = (abs(z) > 0) ...
                      & (magnitude > 0);

                %% Phase relative to previous estimate

                relative_phase = ...
                    angle(z) - phase_previous;

                %% Fourth-power phase detector

                delta = zeros(N, 1);

                delta(valid) = angle( ...
                    -exp(1j * 4 * ...
                    relative_phase(valid))) / 4;

                %% Update phase estimate

                phase_current = ...
                    phase_previous + delta;

                %% Reconstruct complex channel

                H(:, n) = magnitude .* ...
                    exp(1j * phase_current);

                %% Optional diagnostics

                if collect_debug

                    phase_history(:, n) = ...
                        phase_current;

                    phase_increment(:, n) = delta;

                    update_mask(:, n) = valid;

                end

                %% Prepare next iteration

                phase_previous = phase_current;

            end


        otherwise

            error('track_phase:UnsupportedMethod', ...
                'Unsupported phase tracking method.');

    end

    %% Optional diagnostics

    if collect_debug

        info.method = method;

        info.initial_phase = initial_phase;

        info.phase = angle(H);

        info.unwrapped_phase = phase_history;

        info.phase_increment = phase_increment;

        info.magnitude = abs(H);

        info.update_mask = update_mask;

        info.n_subcarriers = N;

        info.n_blocks = L;

    end

end
