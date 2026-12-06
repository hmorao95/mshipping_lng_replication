% run_prewarsign.m -- for Tables 7 and 8: sign-restricted draws for the sample ending
% 2021m12, without the correlation restriction (12,000 retained draws). table_joint.m
% filters these draws with the surcharge instruments to obtain the specifications of
% the paper's joint-specification table. About 20 minutes.
% Output goes to results/auxiliary/results_ngas_prewarsign.mat so the
% cached baseline (results/results_ngas_proxy.mat) is left untouched.
% Run with:  matlab -batch "run_prewarsign"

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

fprintf('==== estimating baseline pre-war sample (to 2021m12), SIGN RESTRICTIONS ONLY, 12,000 draws ====\n');
t0 = tic;
s = feval('bear_settings_ngas_prewarsign');
s.results_path = outDir;
try
    BEARmain(s);
    fprintf('\n==== prewarsign DONE in %.1f min ====\n', toc(t0)/60);
catch ME
    fprintf('\n==== prewarsign FAILED: %s ====\n%s\n', ME.message, getReport(ME));
end
close all
f = fullfile(outDir,'results_ngas_prewarsign.mat');
fprintf('  %s : %d\n', f, isfile(f));
fprintf('RUN_PREWARSIGN_COMPLETE\n');
