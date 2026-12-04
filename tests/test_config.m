
clear;
clc;

% Add project folders to MATLAB path
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

%% Test 1: Default configuration

conf = default_config();

assert(conf.nbits == 51200);
assert(conf.ofdm.os_factor == 24);
assert(conf.sc.os_factor == 48);
assert(conf.ofdm.block_samples == 768);
assert(conf.ofdm.total_bb_samples == 39168);

assert(abs(conf.ofdm.spacing - 3.90625) < 1e-12);

disp('PASS: Default configuration');


%% Test 2: Variable dimensions

overrides.ofdm.ncarrier = 256;
overrides.ofdm.cplen = 64;
overrides.ofdm.n_data_symbols = 20;

conf = default_config(overrides);

assert(conf.nbits == 10240);
assert(conf.ofdm.block_samples == 320);
assert(conf.ofdm.total_bb_samples == 6720);

disp('PASS: Variable dimensions');


%% Test 3: Change modulation

overrides.modulation.scheme = 'BPSK';

conf = default_config(overrides);

assert(conf.modulation_order == 1);
assert(conf.nbits == 5120);

disp('PASS: Variable modulation');


%% Test 4: Invalid configuration

clear overrides;

overrides.ofdm.cplen = 600;

rejected = false;

try
    conf = default_config(overrides);
catch
    rejected = true;
end

assert(rejected, 'Invalid configuration was accepted.');

disp('PASS: Invalid configuration rejected');


%% Test 5: Reject derived parameter overrides

clear overrides;

overrides.nbits = 100;

rejected = false;

try
    conf = default_config(overrides);
catch
    rejected = true;
end

assert(rejected, 'Derived parameter override accepted.');

disp('PASS: Derived parameters protected');

disp('All configuration tests passed.');
