function p = profile(o)
%PROFILE Extended TX/RX profile, separate from legacy configuration.
% q: bits per carrier, natural FFT order; 0 = inactive.

if nargin==0, o=struct(); end

p=struct('N',512,'C',32,'Nd',50,'Nt',1,'scheme','QPSK', ...
    'q',[],'preamble_symbols',500,'preamble_rate',1000, ...
    'preamble_shift_hz',0,'tracker','none','estimator','ls', ...
    'delay_window',[-2 32],'equalizer','zf', ...
    'gain_tracking',false,'channel_id',3, ...
    'min_gain',1e-10,'noise_var',NaN);

for k=fieldnames(o).'
    name=k{1};
    assert(isfield(p,name),'Unknown profile field: %s',name);
    p.(name)=o.(name);
end

validateattributes(p.N,{'numeric'},{'scalar','integer','positive'});
validateattributes(p.C,{'numeric'},{'scalar','integer','>=',0,'<=',p.N});
validateattributes(p.Nd,{'numeric'},{'scalar','integer','positive'});
validateattributes(p.Nt,{'numeric'},{'scalar','integer','positive'});
validateattributes(p.channel_id,{'numeric'},{'scalar','integer','>=',1,'<=',5});
validateattributes(p.min_gain,{'numeric'},{'scalar','real','finite','positive'});
validateattributes(p.preamble_shift_hz,{'numeric'}, ...
    {'scalar','real','finite','nonnegative'});

assert(ismember(string(p.tracker),["none","vv","predictive"]));
assert(ismember(string(p.estimator),["ls","delay_ls"]));
assert(ismember(string(p.equalizer),["zf","mmse"]));

if isempty(p.q)
    s=task4.constellation(p.scheme);
    p.q=repmat(s.q,p.N,1);
else
    p.q=p.q(:);
end

assert(numel(p.q)==p.N && ...
    all(ismember(p.q,[0 1 2 4 6])) && any(p.q>0), ...
    'Invalid bit allocation');

assert(islogical(p.gain_tracking)&&isscalar(p.gain_tracking));

if ~strcmp(p.tracker,'none') || p.gain_tracking
    assert(all(p.q(p.q>0)==2), ...
        'Phase/gain trackers require QPSK payload');
end

if strcmp(p.estimator,'delay_ls')
    validateattributes(p.delay_window,{'numeric'}, ...
        {'vector','numel',2,'integer','finite'});
    assert(p.delay_window(1)<=p.delay_window(2) && ...
        diff(p.delay_window)<p.N);
end

% Legacy configuration validates physical geometry.
% Extended modulation and training are owned by this profile.

a=struct();
a.audiosystem='emulator';
a.emulator_idx=p.channel_id;
a.emulator_snr=100;
a.ofdm.ncarrier=p.N;
a.ofdm.cplen=p.C;
a.ofdm.n_data_symbols=p.Nd;
a.modulation.scheme='QPSK';
a.sc.nsyms=p.preamble_symbols;
a.sc.f_sym=p.preamble_rate;
a.phase_tracking.method='none';
a.debug.level='full';

p.conf=default_config(a);

B=p.conf.ofdm.bandwidth;

assert(p.preamble_shift_hz + ...
    p.preamble_rate*(1+p.conf.sc.rolloff)/2 <= B/2, ...
    'Preamble outside nominal bandwidth');

p.nbits=sum(p.q)*p.Nd;

p.bb_samples=(p.N+p.C)*(p.Nt+p.Nd);

p.audio_samples=p.bb_samples*p.conf.ofdm.os_factor;

p.preamble_samples=numel(task4.preamble(p));

p.T=(p.preamble_samples+p.audio_samples)/p.conf.f_s;

p.eta=p.nbits/(B*p.T);

end
