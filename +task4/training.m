function A=training(p)
%TRAINING Reproducible full-band QPSK training.

s=RandStream('mt19937ar', ...
    'Seed',p.conf.ofdm.training_seed);

b=randi(s,[0 1],2*p.N,1);

A=repmat(task4.map(b,2*ones(p.N,1),1),1,p.Nt);

end
