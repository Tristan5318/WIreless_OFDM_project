clear;
clc;

root=fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

n_trials=5;

stages={'numerology','qam','estimation', ...
        'tracking','allocation','overhead'};

for k=1:numel(stages)

    fprintf('\n===== %s =====\n',stages{k});

    task4.run_stage(stages{k},n_trials);

end
