function a = make(template,name,N,C,Nt,Npre,q,payload)
% Create an extended physical-channel profile.
%
% q can be a scalar modulation order in bits/symbol
% or an N-element allocation vector.
%
% Mixed profiles use the closest whole number of data blocks.

if nargin < 8
    payload = 49152;
end

if isscalar(q)
    q = repmat(q,N,1);
else
    q = q(:);
end

assert(numel(q) == N);
assert(all(ismember(q,[0 1 2 4 6 8])));
assert(sum(q)>0);
assert(C >= 0 && C <= N);

Nd = max(1,round(payload/sum(q)));

% Use the validated task4 profile builder for OFDM geometry.
% The new allocation is installed afterwards so the legacy
% profile parser does not need to be changed.

o = template.options;

o.N = N;
o.C = C;
o.Nt = Nt;
o.Nd = Nd;

o.scheme = '64-QAM';

o.q = [];

o.preamble_symbols = Npre;
o.preamble_rate = 1000;
o.preamble_shift_hz = 0;

o.estimator = 'ls';
o.equalizer = 'zf';

o.tracker = 'none';
o.gain_tracking = false;

p = task4.profile(o);

% Install the actual modulation allocation.

p.q = q;
p.nbits = sum(q)*Nd;

if all(q == 2)
    p.scheme = 'QPSK';
elseif all(q == 4)
    p.scheme = '16-QAM';
elseif all(q == 6)
    p.scheme = '64-QAM';
elseif all(q == 8)
    p.scheme = '256-QAM';
else
    p.scheme = 'mixed';
end

p.conf.audiosystem = 'audio';

p.conf.ofdm.n_data_symbols = Nd;
p.conf.ofdm.n_training_symbols = Nt;
p.conf.ofdm.data_idx = find(q>0);

p.conf.ofdm.total_bb_samples = p.bb_samples;
p.conf.nbits = p.nbits;

B = p.conf.ofdm.bandwidth;

p.eta = p.nbits/(B*p.T);

% The extended transceiver uses p.q.
% Legacy modulation metadata is not used for QAM decisions.

a = template;

a.name = string(name);
a.kind = 'extended';

a.options = o;

a.options.scheme = p.scheme;
a.options.q = q;

a.p = p;
a.conf = p.conf;

a.nbits = p.nbits;
a.T = p.T;
a.eta = p.eta;

end