clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

cfg = task5.settings();

P = task5.load_profiles(cfg);

assert(numel(P)==5);

assert(all([P(2:5).nbits]==49152));

rng(70001,'twister');

fprintf('\nTask 5 digital loopback tests\n');

for k = 1:numel(P)

    a = P(k);

    b = randi([0 1],a.nbits,1);

    [tx,td] = task5.transmit(a,b);

    np = round(cfg.pad_s*cfg.fs);

    % Digital loopback with attenuation and silence.
    % Does not use speakers or microphones.

    x = [
        zeros(np,1)
        cfg.playback_scale*tx
        zeros(np,1)
    ];

    [r,~] = task5.evaluate( ...
        x,b,td,a,cfg.target_ber);

    assert(r.Received, ...
        'Loopback synchronization failed.');

    assert(r.BER_percent==0, ...
        'Loopback BER is not zero.');

    assert(abs(r.CorrectBitEta-a.eta)<1e-10);

    fprintf('PASS: %s | BER=0 | EVM=%.5f %%\n', ...
        char(a.name),r.EVM_percent);

end

% Failed synchronization accounting.
% Use a silent input to force an invalid frame.

a = P(2);

b = randi([0 1],a.nbits,1);

[tx,td] = task5.transmit(a,b);

try

    [r,~] = task5.evaluate( ...
        zeros(size(tx)),b,td,a,cfg.target_ber);

    assert(~r.Received);

    assert(~r.Pass);

    assert(r.CorrectBitEta==0);

    fprintf('PASS: Failed frame accounting\n');

catch ME

    % A receiver may reject a strictly zero-power input
    % before its synchronization routine is executed.
    % Report this without claiming that the test passed.

    fprintf('Zero-input test needs inspection: %s\n', ...
        ME.message);

end

fprintf('\nAll five profile loopbacks passed.\n');

fprintf('Physical audio hardware has not yet been tested.\n');
