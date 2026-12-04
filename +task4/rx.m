function [bits,d]=rx(x,p)
%RX Extended receiver. No knowledge of transmitted payload required.

r=downconvert(x(:),p.conf.f_c,p.conf.f_s);

r=ofdmlowpass(r,p.conf,0.75*p.conf.ofdm.bandwidth);

v=task4.preamble(p);

[start,sync]=frame_sync(r,v,p.conf.frame_sync);

first=start+numel(v);

last=first+p.audio_samples-1;

if isempty(start)||first<1||last>numel(r)

    error('extract_frame:IncompleteFrame', ...
        'Incomplete extended frame');

end

bb=ofdm_rx_resampling(r(first:last),p.conf);

assert(numel(bb)==p.bb_samples, ...
    'Unexpected RX resampling length');

Z=ofdm_demodulate(bb,p.N,p.C, ...
    p.conf.ofdm.fft_normalization);

T=task4.training(p);

[H0,nv,e]=task4.estimate(Z(:,1:p.Nt),T,p);

Zd=Z(:,p.Nt+1:end);

H=task4.track(Zd,H0,p);

[U,g,Ahat]=task4.equalize(Zd,H,p,nv);

bits=task4.demap(U,p.q,g);

d=struct('H0',H0,'H_ls',e.H_ls,'H',H, ...
    'Z_data',Zd,'A_hat',Ahat, ...
    'U',U,'gain',g,'noise_var',nv, ...
    'frame_start',start, ...
    'sync_relative_peak', ...
    sync.peak_score/sync.preamble_energy);

end
