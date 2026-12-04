clear;
clc;

root=fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

rng(2);


%% Test 1: Original transceiver regression

c=default_config();

c.debug.level='full';

b=randi([0 1],c.nbits,1);

x=txofdm(b,c);

np=round(c.f_s*c.audio.pad_seconds);

y=[zeros(np,1);x;zeros(np,1)];

bh=rxofdm(y,c);

assert(isequal(b,bh(:)));

disp('PASS: Legacy default transceiver');


%% Test 2: All modulation schemes

for q=[1 2 4 6]

    o=struct('N',128,'C',32,'Nd',8,'Nt',2, ...
        'q',q*ones(128,1));

    p=task4.profile(o);

    check(p);

end


%% Test 3: Mixed modulation and shifted preamble

o=struct('N',128,'C',32,'Nd',8,'Nt',2, ...
    'q',repmat([0;2;4;6],32,1), ...
    'preamble_symbols',125, ...
    'preamble_rate',250, ...
    'preamble_shift_hz',750);

p=task4.profile(o);

check(p);

disp('PASS: Mixed loading and shifted preamble loopback');


%% Test 4: Baseline efficiency consistency

p=task4.profile(struct('C',256));

m=compute_spectral_efficiency(default_config());

assert(abs(p.eta-m.eta_frame)<1e-10);

disp('PASS: Baseline spectral efficiency consistency');

disp('All Task 4 integration tests passed.');


%% Local integration helper

function check(p)

    b=randi([0 1],p.nbits,1);

    [x,td]=task4.tx(b,p);

    assert(isreal(x));

    assert(abs(max(abs(x))-p.conf.audio.peak_limit)<1e-10);

    assert(abs(numel(x)/p.conf.f_s-p.T)<1e-10);

    np=round(p.conf.f_s*p.conf.audio.pad_seconds);

    [bh,rd]=task4.rx([zeros(np,1);x;zeros(np,1)],p);

    assert(isequal(b,bh), ...
        'Extended audio loopback BER is not zero');

    a=p.q>0;

    A=td.A_data(a,:);

    Ah=rd.A_hat(a,:);

    fprintf('PASS: Loopback N=%d Nt=%d max q=%d EVM=%.4f %%\n', ...
        p.N,p.Nt,max(p.q), ...
        100*norm(A(:)-Ah(:))/norm(A(:)));

end
