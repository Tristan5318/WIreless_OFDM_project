clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

rng(820001);

fprintf('\nTASK5PLUS DIGITAL TESTS\n');

%% Test all 256 constellation labels

labels = dec2bin(0:255,8)-'0';

bits = reshape(labels.',[],1);

A = task4.map(bits,8,256);

b = task4.demap(A,8,ones(size(A)));

assert(isequal(double(b(:)),double(bits(:))));
assert(numel(unique(A(:))) == 256);
assert(abs(mean(abs(A(:)).^2)-1)<1e-12);

fprintf('PASS: 256-QAM mapping and normalization\n');

%% Gray adjacency verification

dist = abs(A(:)-A(:).');

dmin = 2/sqrt(170);

[ii,jj] = find(abs(dist-dmin)<1e-10);

hamming = sum(labels(ii,:)~=labels(jj,:),2);

assert(all(hamming==1));

fprintf('PASS: Gray adjacency\n');

%% Gain-aware demapping

g = 0.3*exp(1j*0.7);

b = task4.demap(g*A,8,g);

assert(isequal(double(b(:)),double(bits(:))));

fprintf('PASS: gain-aware 256-QAM demapping\n');

%% Mixed mapping

q = repmat([2;4;6;8;0],8,1);

Nd = 12;

bits = randi([0 1],sum(q)*Nd,1);

A = task4.map(bits,q,Nd);

g = 0.5+0.5*rand(size(A));

b = task4.demap(A.*g,q,g);

assert(isequal(double(b(:)),double(bits(:))));

fprintf('PASS: mixed modulation mapping\n');

%% Physical-profile digital loopbacks

[~,C,~,~] = task5plus.reference();

P = C;

P(end+1) = task5plus.make( ...
    C,'Test256',512,24,1,125,8,49152);

P(end+1) = task5plus.make( ...
    C,'Test256_N256',256,24,1,125,8,49152);

P(end+1) = task5plus.make( ...
    C,'Test256_N1024',1024,24,1,125,8,49152);

q = 6*ones(512,1);

q(1:64) = 4;
q(65:256) = 8;

P(end+1) = task5plus.make( ...
    C,'TestMixed',512,24,1,125,q,49152);

for k = 1:numel(P)

    p = P(k).p;

    bits = randi([0 1],p.nbits,1);

    [tx,td] = task4.tx(bits,p);

    fs = p.conf.f_s;

    x = [zeros(fs,1);tx(:);zeros(fs,1)];

    [b,rd] = task4.rx(x,p);

    assert(numel(b)==numel(bits));

    ber = mean(double(b(:))~=double(bits(:)));

    active = p.q>0;

    ah = rd.A_hat(active,:);
    aa = td.A_data(active,:);

    evm = 100*norm(ah(:)-aa(:))/norm(aa(:));

    assert(ber==0,'Digital loopback failed.');

    fprintf('PASS: %s | BER=%.5f %% | EVM=%.4f %% | Eta=%.6f\n', ...
        char(P(k).name),100*ber,evm,P(k).eta);

end

fprintf('\nALL TASK5PLUS TESTS PASSED\n');
fprintf('No physical audio was played.\n');