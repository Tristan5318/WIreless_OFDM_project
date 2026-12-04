function P = load_profiles(s)
%LOAD_PROFILES Load A0, A, B, C and intermediate D.

if nargin == 0
    s = task5.settings();
end

file = s.profiles_file;

assert(isfile(file), ...
    'Task 4 profile file not found: %s',file);

d = load(file);

assert(isfield(d,'task5_profiles'), ...
    'Missing task5_profiles structure.');

assert(numel(d.task5_profiles) == 3, ...
    'Expected three Task 4 selected profiles.');

%% A0 - Original project configuration

c = default_config();

c.audiosystem = 'audio';
c.debug.level = 'full';
c.phase_tracking.method = 'none';

m = compute_spectral_efficiency(c);

P(1) = struct( ...
    'name',"A0_Original", ...
    'kind','legacy', ...
    'options',struct(), ...
    'p',struct(), ...
    'conf',c, ...
    'nbits',c.nbits, ...
    'eta',m.eta_frame, ...
    'T',c.nbits/(c.ofdm.bandwidth*m.eta_frame));

%% A, B, C - Previously selected configurations

names = [
    "A_Baseline"
    "B_Robust"
    "C_HighEfficiency"
];

for k = 1:3

    P(k+1) = task5.make_extended( ...
        names(k), ...
        d.task5_profiles(k).options);

    if isfield(d.task5_profiles,'status')

        fprintf('%s: %s\n', ...
            char(names(k)), ...
            char(d.task5_profiles(k).status));

    end

end

%% D - Intermediate 16-QAM profile

% Preserve the high-efficiency profile geometry
% and estimator, changing the modulation and Nd.
% This profile is a new candidate, not yet validated.

o = P(4).options;

o.scheme = '16-QAM';

% Let task4.profile derive the allocation.
o.q = [];

o.tracker = 'none';
o.gain_tracking = false;

payload = P(4).nbits;

o.Nd = payload/(4*o.N);

assert(o.Nd == round(o.Nd), ...
    'Intermediate profile payload is incompatible.');

P(5) = task5.make_extended('D_Intermediate16QAM',o);

%% Consistency checks

assert(all([P(2:5).nbits] == P(2).nbits), ...
    'Matched-payload profiles must carry equal bits.');

for k = 1:numel(P)

    assert(P(k).conf.f_s == s.fs, ...
        'Unexpected audio sampling rate.');

    assert(P(k).conf.bitsps == s.bits, ...
        'Unexpected audio bit depth.');

end

fprintf('\nAvailable Task 5 profiles:\n');

for k = 1:numel(P)

    fprintf('%s | Bits=%d | T=%.4f s | Eta=%.6f\n', ...
        char(P(k).name), ...
        P(k).nbits, ...
        P(k).T, ...
        P(k).eta);

end

end
