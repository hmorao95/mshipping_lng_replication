% run_p26_10k.m -- Round-2 point P2.6: independent replication of the baseline
% with 10,000 retained draws and a different random seed.
% Output goes to results/dev_not_used_in_paper/results_ngas_proxy10k.mat so the
% cached baseline (results/results_ngas_proxy.mat) is left untouched.
% Run with:  matlab -batch "run_p26_10k"

projectRoot = fileparts(mfilename('fullpath'));
if isempty(projectRoot) || ~isfile(fullfile(projectRoot,'figure_map.csv'))
    projectRoot = pwd;
end
toolboxDir = fullfile(projectRoot,'toolboxes');
outDir     = fullfile(projectRoot,'results','dev_not_used_in_paper');

addpath(genpath(fullfile(toolboxDir,'BEAR-toolbox')));
addpath(fullfile(toolboxDir,'export_fig'));
addpath(fullfile(projectRoot,'settings'));
addpath(fullfile(projectRoot,'settings','not_used_in_paper'));
addpath(fullfile(projectRoot,'data'));
cd(projectRoot);
check_inputs(projectRoot);   % stops if the licensed series are missing (data/restricted/README.md)

rng(20261011,'twister');     % baseline uses "rng default"; this is a new seed

fprintf('==== estimating baseline with 10,000 retained draws, seed 20261011 ====\n');
t0 = tic;
s = feval('bear_settings_ngas_proxy10k');
s.results_path = outDir;
try
    BEARmain(s);
    fprintf('\n==== proxy10k DONE in %.1f min ====\n', toc(t0)/60);
catch ME
    fprintf('\n==== proxy10k FAILED: %s ====\n%s\n', ME.message, getReport(ME));
end
close all
f = fullfile(outDir,'results_ngas_proxy10k.mat');
fprintf('  %s : %d\n', f, isfile(f));
fprintf('RUN_P26_10K_COMPLETE\n');
