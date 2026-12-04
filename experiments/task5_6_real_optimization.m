clear;
clc;
close all;

root = fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

cfg = task5.settings();

P = task5.load_profiles(cfg);

% This experiment assumes a stable physical setup.
% Screening and validation use different payload seeds.

screen_seeds = 740000+(1:2);

validation_seeds = 750000+(1:5);

%% Candidate profiles

% Start with B, C and D.

candidates = P(3:5);

% Conservative QPSK with larger CP and longer preamble.

o = P(3).options;

o.C = 128;

o.Nt = 2;

o.preamble_symbols = 500;

candidates(end+1) = task5.make_extended( ...
    'R_QPSK_LongCP',o);

% Intermediate QAM with longer CP and conventional LS.
% This avoids assuming the simulated delay window is
% appropriate for the real acoustic channel.

o = P(5).options;

o.C = 64;

o.Nt = 2;

o.preamble_symbols = 250;

o.estimator = 'ls';

candidates(end+1) = task5.make_extended( ...
    'R_16QAM_LongCP_LS',o);

% Conservative 64-QAM candidate.

o = P(4).options;

o.C = 64;

o.Nt = 2;

o.preamble_symbols = 250;

o.estimator = 'ls';

candidates(end+1) = task5.make_extended( ...
    'R_64QAM_LongCP_LS',o);

assert(all([candidates.nbits]==P(2).nbits));

%% Stage 1 - Screening

[screen_R,screen_S,screen_folder] = ...
    task5.compare(candidates,cfg, ...
        screen_seeds,'real_screen');

feasible = screen_S(screen_S.AllPass,:);

if isempty(feasible)

    fprintf('\nNo screening profile qualified.\n');

    fprintf('No final profile will be selected.\n');

    fprintf('Inspect the real channel and physical setup.\n');

    return;

end

%% Select maximum tested efficiency

% Do not use validation data for screening selection.

feasible = sortrows(feasible, ...
    {'Eta','WorstBER_percent'}, ...
    {'descend','ascend'});

name = feasible.Profile(1);

idx = find(string({candidates.name})==name,1);

winner = candidates(idx);

fprintf('\nSelected screening candidate:\n');

disp(feasible(1,:));

save(fullfile(screen_folder,'selected_candidate.mat'), ...
    'winner','feasible');

%% Stage 2 - Independent validation

% Keep the selected geometry and audio settings fixed.
% Validate against matched-payload baseline A.

[validation_R,validation_S,validation_folder] = ...
    task5.compare([P(2) winner],cfg, ...
        validation_seeds,'real_validation');

winner_row = validation_S( ...
    validation_S.Profile==winner.name,:);

baseline_row = validation_S( ...
    validation_S.Profile==P(2).name,:);

qualified = winner_row.AllPass;

%% Final comparison

nominal_gain_percent = ...
    100*(winner.eta/P(2).eta-1);

if baseline_row.CorrectBitEta > 0

    correct_bit_gain_percent = 100*( ...
        winner_row.CorrectBitEta/ ...
        baseline_row.CorrectBitEta-1);

else

    correct_bit_gain_percent = NaN;

end

fprintf('\n====================================\n');

fprintf('REAL OPTIMIZATION RESULT\n');

fprintf('====================================\n');

fprintf('Selected profile: %s\n',char(winner.name));

fprintf('Independent qualification: %d\n',qualified);

fprintf('Nominal efficiency improvement: %.3f %%\n', ...
    nominal_gain_percent);

fprintf('Correct-bit efficiency improvement: %.3f %%\n', ...
    correct_bit_gain_percent);

if qualified

    fprintf('Profile qualifies under the tested real setup.\n');

else

    fprintf('Profile did not pass independent validation.\n');

    fprintf('It remains an exploratory candidate.\n');

end

save(fullfile(validation_folder,'real_final_profile.mat'), ...
    'winner','qualified','winner_row','baseline_row', ...
    'nominal_gain_percent','correct_bit_gain_percent', ...
    'screen_folder','validation_folder','cfg');

disp(validation_S);
