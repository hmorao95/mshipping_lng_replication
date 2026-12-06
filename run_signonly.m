% run_signonly.m -- for Tables 7 and 8: sign-restricted draws for the full sample,
% without the correlation restriction (3,000 retained draws). Used by table_joint.m and
% table_cpi_specs.m.
% Output goes to results/auxiliary/results_ngas_proxysign.mat so the
% cached baseline (results/results_ngas_proxy.mat) is left untouched.
% Run with:  matlab -batch "run_signonly"

projectRoot = fileparts(mfilename('fullpath'));
if isempty(projectRoot) || ~isfile(fullfile(projectRoot,'figure_map.csv'))
    projectRoot = pwd;
end
toolboxDir = fullfile(projectRoot,'toolboxes');
outDir     = fullfile(projectRoot,'results','auxiliary');
if ~isfolder(outDir); mkdir(outDir); end

addpath(genpath(fullfile(toolboxDir,'BEAR-toolbox')));
addpath(fullfile(toolboxDir,'export_fig'));
addpath(fullfile(projectRoot,'settings'));
addpath(fullfile(projectRoot,'settings','auxiliary'));
addpath(fullfile(projectRoot,'data'));
cd(projectRoot);
check_inputs(projectRoot);   % stops if the licensed series are missing (data/restricted/README.md)

rng default                 % same seed as main_replication.m

fprintf('==== estimating baseline with SIGN RESTRICTIONS ONLY (no instrument) ====\n');
t0 = tic;
s = feval('bear_settings_ngas_proxysign');
s.results_path = outDir;
try
    BEARmain(s);
    fprintf('\n==== proxysign DONE in %.1f min ====\n', toc(t0)/60);
catch ME
    fprintf('\n==== proxysign FAILED: %s ====\n%s\n', ME.message, getReport(ME));
end
close all
f = fullfile(outDir,'results_ngas_proxysign.mat');
fprintf('  %s : %d\n', f, isfile(f));
fprintf('RUN_SIGNONLY_COMPLETE\n');
