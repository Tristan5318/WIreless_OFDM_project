clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

[~,C,J,cfg,source] = task5ultimate.reference();

%% Reference candidates

P = task5ultimate.pick(J,'J64_N1024_C16_P64');

P(end+1) = task5ultimate.pick( ...
    J,'J256_N512_C0_P64');

%% Uniform 1024-QAM and 4096-QAM

geometry = [
    512      0
    512     24
    1024    24
];

for q = [10 12]

    for k = 1:size(geometry,1)

        N = geometry(k,1);
        cp = geometry(k,2);

        name = sprintf('U%d_N%d_C%d_P64', ...
            2^q,N,cp);

        P(end+1) = task5ultimate.make( ...
            C,name,N,cp,1,64,q,49152);

    end

end

%% Aggressive small FFT 4096-QAM configuration

P(end+1) = task5ultimate.make( ...
    C,'U4096_N256_C8_P64', ...
    256,8,1,64,12,49152);

%% Physical probe

seeds = 920000+(1:2);

meta = struct('calibration_source',source);

[R,S,folder,Q] = task5ultimate.execute( ...
    P,cfg,seeds,'probe',meta);

winopen(folder);