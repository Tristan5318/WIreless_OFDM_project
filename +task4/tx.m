function [x,d]=tx(bits,p)
%TX Extended OFDM transmitter.
% Frame: preamble, full-band training, mixed-allocation data.

A=task4.map(bits,p.q,p.Nd);

T=task4.training(p);

s=ofdm_modulate([T A],p.C, ...
    p.conf.ofdm.fft_normalization);

s=ofdm_tx_resampling(s,p.conf);
s=s(:);

v=task4.preamble(p);

assert(numel(s)==p.audio_samples && ...
    numel(v)==p.preamble_samples);

% Equal RMS between preamble and OFDM sections.

v=v/sqrt(mean(abs(v).^2));

s=s/sqrt(mean(abs(s).^2));

x=upconvert([v;s],p.conf.f_c,p.conf.f_s);

x=x(:);

x=x*p.conf.audio.peak_limit/max(abs(x));

d=struct('A_data',A,'A_train',T, ...
    'duration',numel(x)/p.conf.f_s);

end
