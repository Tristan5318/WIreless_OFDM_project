
function [p, info] = generate_preamble(conf)
% GENERATE_PREAMBLE Generate a reproducible BPSK preamble.
%
% conf : Shared system configuration
% p    : Baseband column vector at conf.f_s
% info : Optional generation diagnostics

%% Configuration

Np = conf.sc.nsyms;
R = conf.sc.os_factor;

pulse = conf.sc.txpulse(:);

%% Independent random stream

stream = RandStream('mt19937ar', ...
    'Seed', conf.sc.seed);

%% Generate known BPSK symbols

bits = randi(stream, [0 1], Np, 1);

symbols = map_bits(bits, 'BPSK');

%% Upsampling by zero insertion

u = zeros(Np * R, 1);

u(1:R:end) = symbols;

%% Pulse shaping

p = conv(u, pulse, 'full');

%% Optional diagnostics

if nargout > 1

    info.bits = bits;
    info.symbols = symbols;

    info.upsampled = u;
    info.pulse = pulse;

    info.group_delay = (numel(pulse)-1)/2;

    info.n_symbols = Np;
    info.n_samples = numel(p);

    info.sampling_rate = conf.f_s;

    info.power = mean(abs(p).^2);

end

end
