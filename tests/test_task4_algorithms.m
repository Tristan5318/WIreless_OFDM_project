clear;
clc;

root=fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

rng(1);

tol=1e-10;


%% Test 1: Gray mapping and average energy

for q=[1 2 4 6]

    s=task4.constellation(q);

    assert(numel(unique(s.points))==2^q);

    assert(abs(mean(abs(s.points).^2)-1)<tol);

    bits=reshape(s.labels.',[],1);

    A=task4.map(bits,q*ones(2^q,1),1);

    assert(max(abs(A-s.points))<tol);

    assert(isequal(bits, ...
        task4.demap(A,q*ones(2^q,1))));

    D=abs(s.points-s.points.');

    D(D==0)=Inf;

    dmin=min(D(:));

    [i,j]=find(abs(D-dmin)<tol);

    assert(all(sum(s.labels(i,:)~=s.labels(j,:),2)==1));

end

s=task4.constellation('QPSK');

assert(max(abs(s.points- ...
    [1+1j;-1+1j;1-1j;-1-1j]/sqrt(2)))<tol);

disp('PASS: Gray mapping, energy, legacy QPSK');


%% Test 2: Mixed allocation

q=[0;1;2;4;6;0;2];

b=randi([0 1],sum(q)*9,1);

A=task4.map(b,q,9);

assert(all(A(q==0,:)==0,'all'));

assert(isequal(b,task4.demap(A,q)));

disp('PASS: Mixed allocation');


%% Test 3: Channel estimation

N=64;

h=zeros(N,1);

h(1)=1;

h(6)=.3j;

H=fft(h);

T=task4.map( ...
    randi([0 1],2*N*4,1),2*ones(N,1),4);

Z=H.*T;

p=struct('estimator','ls','delay_window',[-2 10]);

[Hhat,nv]=task4.estimate(Z,T,p);

assert(max(abs(Hhat-H))<tol&&nv<tol);

p.estimator='delay_ls';

[Hhat,nv]=task4.estimate(Z,T,p);

assert(max(abs(Hhat-H))<tol&&nv<tol);

[~,nv]=task4.estimate(Z(:,1),T(:,1),p);

assert(isnan(nv));

disp('PASS: LS, delay support and identifiable noise variance');


%% Test 4: Gain-aware MMSE and ZF

q=6*ones(N,1);

b=randi([0 1],sum(q)*4,1);

A=task4.map(b,q,4);

Hmat=repmat(H,1,4);

Z=Hmat.*A;

p=struct('equalizer','mmse', ...
    'min_gain',1e-10,'noise_var',.4);

[U,g,Ahat]=task4.equalize(Z,Hmat,p,NaN);

assert(isequal(b,task4.demap(U,q,g)));

assert(max(abs(Ahat(:)-A(:)))<tol);

p.equalizer='zf';

[U,g]=task4.equalize(Z,Hmat,p,NaN);

assert(isequal(b,task4.demap(U,q,g)));

disp('PASS: ZF and gain-aware MMSE');


%% Test 5: Predictive phase tracking

q=2*ones(N,1);

L=50;

b=randi([0 1],sum(q)*L,1);

A=task4.map(b,q,L);

phi=cumsum(linspace(.02,1.1,L));

Z=H.*exp(1j*phi).*A;

p=struct('tracker','predictive','q',q,'min_gain',1e-10);

Hp=task4.track(Z,H,p);

assert(max(abs(Hp-H.*exp(1j*phi)),[],'all')<tol);

p.tracker='vv';

Hv=task4.track(Z,H,p);

assert(any(abs(Hv-H.*exp(1j*phi))>1e-3,'all'));

disp('PASS: Predictive tracking under its common-phase model');


%% Test 6: Amplitude tracking

p.tracker='none';

p.gain_tracking=true;

gtrue=linspace(.4,2,L);

Z=H.*gtrue.*A;

Hg=task4.track(Z,H,p);

assert(max(abs(Hg-H.*gtrue),[],'all')<tol);

disp('PASS: Common amplitude tracking');


%% Test 7: Adaptive allocation

q=task4.allocation([1;1e-4;.3],.001,'adaptive');

assert(q(1)==6 && q(2)==0 && q(3)==4);

disp('PASS: Calibration-based allocation');


%% Test 8: Invalid constellation

rejected=false;

try

    task4.constellation('8PSK');

catch

    rejected=true;

end

assert(rejected);

disp('PASS: Unsupported constellation rejected');

disp('All Task 4 algorithm tests passed.');
