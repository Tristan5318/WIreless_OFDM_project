function a = make(template,name,N,C,Nt,Npre,q,payload)
% Supports arbitrary mixed allocations up to 4096-QAM.
%
% Actual payload is the closest integer number of OFDM
% data blocks to the requested nominal payload.

if nargin<8
    payload = 49152;
end

if isscalar(q)
    q = repmat(q,N,1);
else
    q = q(:);
end

assert(numel(q)==N);
assert(all(ismember(q,[0 1 2 4 6 8 10 12])));
assert(sum(q)>0);

Nd = max(1,round(payload/sum(q)));

% Construct a backward-compatible geometry with exactly Nd
% data blocks using the existing Task5Plus profile builder.

surrogate_payload = 8*N*Nd;

a = task5plus.make( ...
    template,name,N,C,Nt,Npre,8,surrogate_payload);

p = a.p;

assert(p.Nd==Nd);

% Install the actual allocation.
p.q = q;

p.nbits = sum(q)*Nd;

if all(q==2)

    scheme = 'QPSK';

elseif all(q==4)

    scheme = '16-QAM';

elseif all(q==6)

    scheme = '64-QAM';

elseif all(q==8)

    scheme = '256-QAM';

elseif all(q==10)

    scheme = '1024-QAM';

elseif all(q==12)

    scheme = '4096-QAM';

else

    scheme = 'mixed';

end

p.scheme = scheme;

p.conf.nbits = p.nbits;

p.conf.ofdm.data_idx = find(q>0);

p.conf.ofdm.n_data_symbols = Nd;

p.conf.ofdm.n_training_symbols = Nt;

p.conf.ofdm.total_bb_samples = p.bb_samples;

B = p.conf.ofdm.bandwidth;

p.eta = p.nbits/(B*p.T);

a.p = p;

a.options.q = q;
a.options.scheme = scheme;

a.nbits = p.nbits;
a.T = p.T;
a.eta = p.eta;

a.conf = p.conf;

end