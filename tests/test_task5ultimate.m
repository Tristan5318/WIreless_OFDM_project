clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

rng(910001);

fprintf('\nTASK5ULTIMATE DIGITAL TESTS\n');

%% Exhaustive constellation tests

for m = [8 10 12]

    M = 2^m;

    labels = dec2bin(0:M-1,m)-'0';

    bits = reshape(labels.',[],1);

    A = task4.map(bits,m,M);

    b = task4.demap(A,m);

    assert(isequal(double(b(:)),double(bits(:))));

    assert(numel(unique(A(:)))==M);

    assert(abs(mean(abs(A(:)).^2)-1)<1e-12);

    % Gain-aware demapping.
    g = 0.25*exp(1j*0.7);

    b = task4.demap(g*A,m,g);

    assert(isequal(double(b(:)),double(bits(:))));

    % Gray adjacency along the I axis.
    mask = abs(imag(A(:))-imag(A(1)))<1e-12;

    ids = find(mask);

    [~,order] = sort(real(A(ids)));

    ids = ids(order);

    hamming = sum( ...
        labels(ids(1:end-1),:) ~= ...
        labels(ids(2:end),:),2);

    assert(all(hamming==1));

    % Gray adjacency along the Q axis.
    mask = abs(real(A(:))-real(A(1)))<1e-12;

    ids = find(mask);

    [~,order] = sort(imag(A(ids)));

    ids = ids(order);

    hamming = sum( ...
        labels(ids(1:end-1),:) ~= ...
        labels(ids(2:end),:),2);

    assert(all(hamming==1));

    fprintf('PASS: %d-QAM exhaustive mapping and demapping\n',M);

end

%% Mixed modulation test

q = repmat([0;1;2;4;6;8;10;12],8,1);

Nd = 20;

bits = randi([0 1],sum(q)*Nd,1);

A = task4.map(bits,q,Nd);

g = (0.5+rand(size(A))).* ...
    exp(1j*rand(size(A)));

b = task4.demap(A.*g,q,g);

assert(isequal(double(b(:)),double(bits(:))));

fprintf('PASS: mixed modulation up to 4096-QAM\n');

%% OFDM integration tests

[~,C,J,~,~] = task5ultimate.reference();

P = C;

P(end+1) = task5ultimate.pick( ...
    J,'J256_N512_C0_P64');

P(end+1) = task5ultimate.make( ...
    C,'Test1024',512,0,1,64,10,49152);

P(end+1) = task5ultimate.make( ...
    C,'Test4096',512,0,1,64,12,49152);

P(end+1) = task5ultimate.make( ...
    C,'Test4096_N256',256,8,1,64,12,49152);

P(end+1) = task5ultimate.make( ...
    C,'Test4096_N1024',1024,24,1,64,12,49152);

q = 8*ones(512,1);

q(1:64) = 6;
q(65:256) = 10;
q(257:384) = 12;

P(end+1) = task5ultimate.make( ...
    C,'TestMixedUltimate',512,24,1,64,q,49152);


% TASK5ULTIMATE_CP_DIAGNOSTIC

P(end+1) = task5ultimate.make( ...
    C,'Test1024_N512_CP24',512,24,1,64,10,49152);

P(end+1) = task5ultimate.make( ...
    C,'Test1024_N1024_CP24',1024,24,1,64,10,49152);

P(end+1) = task5ultimate.make( ...
    C,'Test4096_N512_CP24',512,24,1,64,12,49152);

P(end+1) = task5ultimate.make( ...
    C,'Test4096_N512_CP64',512,64,1,64,12,49152);

P(end+1) = task5ultimate.make( ...
    C,'Test4096_N256_CP24',256,24,1,64,12,49152);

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

    A = td.A_data(active,:);
    Ah = rd.A_hat(active,:);

    evm = 100*norm(Ah(:)-A(:))/norm(A(:));

    fprintf(['LOOPBACK: %s | BER=%.6f %% ' ...
        '| EVM=%.4f %% | Eta=%.6f\n'], ...
        char(P(k).name),100*ber,evm,P(k).eta);

    if p.C >= 24

        % Functional test: no bit errors allowed.
        assert(ber==0, ...
            'Guarded digital loopback failed.');

        fprintf('  PASS: strict functional test\n');

    else

        % Stress test: residual filtering distortion may
        % cause errors for very dense constellations.
        %
        % Diagnostic limits, not physical BER targets.

        assert(isfinite(ber) && isfinite(evm), ...
            'Non-finite loopback metrics.');

        assert(ber < 0.001, ...
            'Excessive BER in short-CP digital stress test.');

        assert(evm < 2, ...
            'Excessive EVM in short-CP digital stress test.');

        if ber == 0

            fprintf('  PASS: short-CP stress test, zero errors\n');

        else

            fprintf(['  STRESS RESULT: %d bit errors ' ...
                'out of %d bits\n'], ...
                sum(double(b(:))~=double(bits(:))), ...
                numel(bits));

            fprintf('  Within digital stress-test limits\n');

        end

    end

end

fprintf('\nALL TASK5ULTIMATE TESTS PASSED\n');

fprintf('No physical audio was played.\n');