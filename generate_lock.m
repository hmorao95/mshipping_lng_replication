% generate_lock.m
% Regenerate mlock.lock.json on a CLEAN path, so the lockfile reflects only
% this package and never stray projects on the ambient MATLAB path.
%
%   Usage: cd to the package folder, then run  generate_lock
%
% A full driver run (replication_mode = true) also prints a reminder to run
% this afterwards, because re-estimation changes results/ and figures/.

root = fileparts(mfilename('fullpath'));
oldPath = path;
cleanup = onCleanup(@() path(oldPath));          %#ok<NASGU>  restore path on exit
restoredefaultpath;                              % factory path only
addpath(fullfile(root,'mlock-0.7.1'));           % the lockfile tool (+mlock)
addpath(fullfile(root,'settings'));              % estimation specs
addpath(genpath(fullfile(root,'toolboxes')));    % export_fig (+ BEAR once installed; not bundled)

mlock.lock(fullfile(root,'main_replication.m'), ...
    ProjectRoot = root, ...
    Extra = ["data/*.xlsx" "settings/*.m" "results/*.txt" ...
             "figures/*.png" "tables/*.tex"], ...   % files code analysis can't see
    Meta  = struct('seed','rng default','mode','baseline'), ...
    AllowShadowing = true);   % BEAR ships Contents.m and its own mustBeInRange.m

fprintf('Wrote %s\n', fullfile(root,'mlock.lock.json'));
