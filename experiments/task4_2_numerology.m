% TASK 4 - numerology
clear;
close all;
clc;

root=fileparts(fileparts(mfilename('fullpath')));

addpath(genpath(root));

n_trials=1;

[results,details]=task4.run_stage('numerology',n_trials);
