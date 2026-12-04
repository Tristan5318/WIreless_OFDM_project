
function A_train = generate_training(conf)
% GENERATE_TRAINING Generate reproducible known OFDM symbols.
%
% Output:
%   A_train : N x Nt frequency-domain matrix

N = conf.ofdm.ncarrier;
Nt = conf.ofdm.n_training_symbols;

scheme = 'QPSK';
spec = modulation_spec(scheme);

%% Independent random stream

stream = RandStream('mt19937ar', ...
    'Seed', conf.ofdm.training_seed);

%% Generate known bits

nbits = N * Nt * spec.bits_per_symbol;

bits = randi(stream, [0 1], nbits, 1);

%% Mapping and OFDM arrangement

symbols = map_bits(bits, scheme);

A_train = reshape(symbols, N, Nt);

end
