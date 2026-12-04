function [x,bits,txd,noiseinfo]=capture(p,snr_db,seed)
%CAPTURE Reproducible payload, emulator and external AWGN.

rng(seed,'twister');

bits=randi([0 1],p.nbits,1);

[tx,txd]=task4.tx(bits,p);

np=round(p.conf.audio.pad_seconds*p.conf.f_s);

raw=[zeros(np,1);tx;zeros(np,1)];

c=p.conf;

c.ofdm.n_training_symbols=p.Nt;

c.ofdm.total_bb_samples=p.bb_samples;

c.nbits=p.nbits;

c.ofdm.data_idx=find(p.q>0);

if numel(unique(p.q(p.q>0)))==1

    c.modulation_order=max(p.q);

    switch c.modulation_order

        case 1, c.modulation.scheme='BPSK';

        case 2, c.modulation.scheme='QPSK';

        case 4, c.modulation.scheme='16-QAM';

        case 6, c.modulation.scheme='64-QAM';

    end

end

rng(seed+10000,'twister');

clean=channel_emulator(raw,c);

clean=clean(:);

ref=sum(abs(clean).^2)/numel(tx);

rng(seed+20000,'twister');

[x,noiseinfo]=add_awgn(clean,snr_db,ref);

end
