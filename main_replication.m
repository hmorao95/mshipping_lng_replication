%% Replication files for "The effects of shipping disruptions on LNG prices"

% Hugo Morão
% ISEG, August 2026
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

clear; clear session; close all; clc

% ======================================================================
%  Self-resolving project root (never trust pwd).
%  Resolve the folder this file lives in, then validate it with a
%  fingerprint unique to the package (figure_map.csv + settings/) so a
%  similarly-structured sibling project can never be picked up by mistake.
% ======================================================================
projectRoot = fileparts(mfilename('fullpath'));
if isempty(projectRoot) || ~isfile(fullfile(projectRoot,'figure_map.csv'))
    projectRoot = pwd;   % fallback for section-by-section execution
end
assert(isfile(fullfile(projectRoot,'figure_map.csv')) && ...
       isfolder(fullfile(projectRoot,'settings')), ...
    ['Could not locate the replication package root. Expected ' ...
     'figure_map.csv and settings/ in:\n  %s\nOpen main_replication.m ' ...
     'from inside the package folder and run it there.'], projectRoot);

% Canonical absolute folders -- every file I/O below hangs off these.
dataDir     = fullfile(projectRoot,'data');
settingsDir = fullfile(projectRoot,'settings');
resultsDir  = fullfile(projectRoot,'results');
figDir      = fullfile(projectRoot,'figures');
tablesDir   = fullfile(projectRoot,'tables');
toolboxDir  = fullfile(projectRoot,'toolboxes');

% Add code + inputs to the path (never ask the user to addpath).
addpath(genpath(fullfile(toolboxDir,'BEAR-toolbox')));
addpath(fullfile(toolboxDir,'export_fig'));
addpath(settingsDir);
addpath(dataDir);        % lets BEAR resolve 'data_ngas' on the path
addpath(resultsDir);
addpath(figDir);

% BEAR reads inputs and writes results relative to the current directory,
% so anchor pwd to the (validated) project root before estimation. All
% data I/O below still uses absolute paths, so this cd is safe.
cd(projectRoot);

% Initialize the global random stream for reproducibility (documented in
% README). Seed is applied here, before any estimation.
rng default

shock_size = 1; % normalize to 10% increase

% Set text interpreter to latex
%set(0,'defaultAxesTickLabelInterpreter','latex');
%set(0,'defaulttextinterpreter','latex');
%set(0,'defaultLegendInterpreter','latex');

% ======================================================================
%  TWO MODES, ONE SWITCH
%    false = load cached results/*.mat and build all figures (minutes).
%    true  = re-estimate every BVAR from raw data with BEAR (hours), then
%            build the figures (regenerate mlock.lock.json with generate_lock).
%  The public package ships no results/*.mat: they embed the licensed
%  series (data/restricted/README.md). Fill those series first, then run
%  once with replication_mode = true; later runs can use false.
% ======================================================================
replication_mode = false;
if ~replication_mode && ~isfile(fullfile(resultsDir,'results_ngas_proxy.mat'))
    error('replication:noResults', ...
        ['No cached estimates in results/. The public package ships none, ' ...
         'because they embed series that cannot be redistributed. Fill the ' ...
         'licensed series (data/restricted/README.md), set replication_mode ' ...
         '= true and run again.']);
end
if replication_mode
    check_inputs(projectRoot);   % stops if the licensed series are missing
end

% Estimation specs, in the order the paper presents their outputs. Each
% entry is {settings-function, results-tag}. One spec per BVAR; the tag
% must match s.results_sub inside the settings file (results_ngas_<tag>).
%   proxy  - baseline (sign + IV, Figs 2-5, FEVD table)
%   chol   - Cholesky/IV comparison (Fig 5)
%   chol2  - Cholesky with REORDERED variables (uscpi/usipi moved up); the
%            alternative-ordering robustness for Reviewer P1.2. Estimated
%            here; its figure (chol vs chol2 overlay) is pending a
%            presentation decision, so no plot block is wired in yet.
%   2014   - re-estimate on 2014-2024 subsample (Fig 22, appendix robustness)
%   rob1  Covid excl. from IV (gscs_nocovid)   rob2  drop RU-UA war
%   rob3  +ETU  rob4  +EPU
%   rob5  +cooling-deg days rob6  BVAR(6)   rob7  BVAR(9)   rob8  NW prior
%   rob9  Normal-diffuse  rob10 INW prior rob11 lambda1=2  rob12 hyperparam
%   rob13 diag. resid cov rob14 no SoC    rob15 no dummy-obs
%   rob16 linear trend    rob17 no constant
specs = { ...
    'bear_settings_ngas_proxy' , 'proxy' ; ...
    'bear_settings_ngas_chol'  , 'chol'  ; ...
    'bear_settings_ngas_chol2' , 'chol2' ; ...
    'bear_settings_ngas_2014'  , '2014'  ; ...
    'bear_settings_ngas_rob1'  , 'rob1'  ; ...
    'bear_settings_ngas_rob2'  , 'rob2'  ; ...
    'bear_settings_ngas_rob3'  , 'rob3'  ; ...
    'bear_settings_ngas_rob4'  , 'rob4'  ; ...
    'bear_settings_ngas_rob5'  , 'rob5'  ; ...
    'bear_settings_ngas_rob6'  , 'rob6'  ; ...
    'bear_settings_ngas_rob7'  , 'rob7'  ; ...
    'bear_settings_ngas_rob8'  , 'rob8'  ; ...
    'bear_settings_ngas_rob9'  , 'rob9'  ; ...
    'bear_settings_ngas_rob10' , 'rob10' ; ...
    'bear_settings_ngas_rob11' , 'rob11' ; ...
    'bear_settings_ngas_rob12' , 'rob12' ; ...
    'bear_settings_ngas_rob13' , 'rob13' ; ...
    'bear_settings_ngas_rob14' , 'rob14' ; ...
    'bear_settings_ngas_rob15' , 'rob15' ; ...
    'bear_settings_ngas_rob16' , 'rob16' ; ...
    'bear_settings_ngas_rob17' , 'rob17' };

if replication_mode == true
    fprintf('Re-estimating %d BVAR models with BEAR (this takes hours)...\n', size(specs,1));
    for k = 1:size(specs,1)
        s = feval(specs{k,1});             % build settings from settings/
        s.results_path = resultsDir;       % pin output to package results/ (absolute)
        fprintf('  [%2d/%2d] %s\n', k, size(specs,1), specs{k,1});
        try
            BEARmain(s);
        catch ME
            fprintf('  !! %s FAILED: %s\n', specs{k,1}, ME.message);
        end
    end
    close all   % clear BEAR's diagnostic figures before building the paper figures
end

%% Load cached (or freshly estimated) results -- absolute paths throughout
data_proxy = load(fullfile(resultsDir,'results_ngas_proxy.mat'));
data_chol = load(fullfile(resultsDir,'results_ngas_chol.mat'));
data_chol2 = load(fullfile(resultsDir,'results_ngas_chol2.mat'));
data_2014 = load(fullfile(resultsDir,'results_ngas_2014.mat'));
data_rob1 = load(fullfile(resultsDir,'results_ngas_rob1.mat'));
data_rob2 = load(fullfile(resultsDir,'results_ngas_rob2.mat'));
data_rob3 = load(fullfile(resultsDir,'results_ngas_rob3.mat'));
data_rob4 = load(fullfile(resultsDir,'results_ngas_rob4.mat'));
data_rob5 = load(fullfile(resultsDir,'results_ngas_rob5.mat'));
data_rob6 = load(fullfile(resultsDir,'results_ngas_rob6.mat'));
data_rob7 = load(fullfile(resultsDir,'results_ngas_rob7.mat'));
data_rob8 = load(fullfile(resultsDir,'results_ngas_rob8.mat'));
data_rob9 = load(fullfile(resultsDir,'results_ngas_rob9.mat'));
data_rob10 = load(fullfile(resultsDir,'results_ngas_rob10.mat'));
data_rob11 = load(fullfile(resultsDir,'results_ngas_rob11.mat'));
data_rob12 = load(fullfile(resultsDir,'results_ngas_rob12.mat'));
data_rob13 = load(fullfile(resultsDir,'results_ngas_rob13.mat'));
data_rob14 = load(fullfile(resultsDir,'results_ngas_rob14.mat'));
data_rob15 = load(fullfile(resultsDir,'results_ngas_rob15.mat'));
data_rob16 = load(fullfile(resultsDir,'results_ngas_rob16.mat'));
data_rob17 = load(fullfile(resultsDir,'results_ngas_rob17.mat'));

%% Consistency guard -- assert the invariants the overlays depend on.
% Every robustness model is drawn on the same IRF horizon and 7-var panel
% as the baseline; a mismatched-vintage results/ would otherwise fail with
% a cryptic indexing error hundreds of lines below.
allData = {data_proxy,data_chol,data_chol2,data_2014,data_rob1,data_rob2,data_rob3,data_rob4, ...
    data_rob5,data_rob6,data_rob7,data_rob8,data_rob9,data_rob10,data_rob11, ...
    data_rob12,data_rob13,data_rob14,data_rob15,data_rob16,data_rob17};
allNames = {'proxy','chol','chol2','2014','rob1','rob2','rob3','rob4','rob5','rob6','rob7', ...
    'rob8','rob9','rob10','rob11','rob12','rob13','rob14','rob15','rob16','rob17'};
refH = data_proxy.IRFperiods;
for k = 1:numel(allData)
    assert(isfield(allData{k},'IRFperiods') && allData{k}.IRFperiods == refH, ...
        ['Inconsistent IRF horizon: model ''%s'' has %d periods but the ' ...
         'baseline has %d. results/ is mixed-vintage -- re-run that spec ' ...
         'with replication_mode = true.'], allNames{k}, ...
         allData{k}.IRFperiods, refH);
end
assert(data_proxy.n == 7, ...
    'Expected a 7-variable panel; baseline has n = %d.', data_proxy.n);
clear allData allNames refH k

colors = [0.5 0.5 0.0;
          0.0 0.4 0.9;
          1.0 0.0 0.0;
          0.0 0.5 0.0;
          1.0 1.0 0.0;
          0.1 0.2 0.3];

varNames_paper2 = {'Supply chain shock','Supply chain pressure','US CPI','US IPI','Shipping price','Oil price','LNG price','Global economic activity'};
varNames_paper1 = {'Supply chain shock','Supply chain pressure','Shipping price','Oil price','LNG price','Global economic activity','US CPI','US IPI'};
varNames_paper = {'Supply chain pressure','Shipping price','Oil price','LNG price','Global economic activity','US CPI','US IPI'};

values = char(join(data_chol.endo,2));
data_endo = data_chol.data_endo;
irf_estimates = data_proxy.irf_estimates;
fevd_estimates = data_proxy.fevd_estimates;
irf_estimates_chol = data_chol.irf_estimates;
irf_estimates_chol2 = data_chol2.irf_estimates;
irf_estimates_proxy = data_proxy.irf_estimates;
irf_estimates_2014 = data_2014.irf_estimates;
irf_estimates_rob1 = data_rob1.irf_estimates;
irf_estimates_rob2 = data_rob2.irf_estimates;
irf_estimates_rob3 = data_rob3.irf_estimates;
irf_estimates_rob4 = data_rob4.irf_estimates;
irf_estimates_rob5 = data_rob5.irf_estimates;
irf_estimates_rob6 = data_rob6.irf_estimates;
irf_estimates_rob7 = data_rob7.irf_estimates;
irf_estimates_rob8 = data_rob8.irf_estimates;
irf_estimates_rob9 = data_rob9.irf_estimates;
irf_estimates_rob10 = data_rob10.irf_estimates;
irf_estimates_rob11 = data_rob11.irf_estimates;
irf_estimates_rob12 = data_rob12.irf_estimates;
irf_estimates_rob13 = data_rob13.irf_estimates;
irf_estimates_rob14 = data_rob14.irf_estimates;
irf_estimates_rob15 = data_rob15.irf_estimates;
irf_estimates_rob16 = data_rob16.irf_estimates;
irf_estimates_rob17 = data_rob17.irf_estimates;

%% %%%%%%%%%%%%%%%%%%%%%%%%%%% Plot price_surchages plot %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
filename = fullfile(dataDir,'price_surcharges_index.xlsx');
sheetname = 'index';

% Read the data from the file into a table
T = readtable(filename, 'Sheet', sheetname);

% Convert the date column to MATLAB datenum
T.date = datenum(strrep(T.date, 'm', '-'), 'yyyy-mm');

% Convert the table to an array
Tarray = table2array(T);

% Event dates
highlight_dates = {
    '2014m8';
    '2015m5';
    '2015m9';
    '2016m8';
    '2016m10';
    '2017m3';
    '2017m8';
    '2018m1';
    '2018m6';
    '2018m10';
    '2018m12';
    '2019m6';
    '2019m8';
    '2020m2';
    '2020m3';
    '2020m10';
    '2020m12';
    '2021m3';
    '2021m6';
    '2021m8';
    '2021m12';
    '2022m4';
    '2022m9';
    '2022m12';
    '2023m6';
    '2023m9';
    '2024m1';
    '2024m11';
};

% Event descriptions
highlight_texts = {
    {'Oman'; 'congestion'};
    {'Saudi intervention'; ''; ''};
    {''; 'War Yemen'};
    {'Kuwait'; 'disruptions'};
    {''; ''};
    {'Spain'; 'strike'};
    {'Kuwait'; 'disruptions'};
    {'Battle of'; 'Aden'};
    {'Myanmar'; 'congestion'};
    {'Portugal'; 'strike'};
    {'Yemen'; 'conflict'};
    {'Infrastructure improvements'; 'Shuwaikh'};
    {'Hormuz'; 'attack'};
    {'France'; 'strikes'};
    {'Manila'; 'congestion'};
    {'Felixstowe'; 'congestion'};
    {'Pandemic'; 'protocols'};
    {'Sri Lanka'; 'congestion'};
    {'Suez'; 'blockage'};
    {'China'; 'lockdown'};
    {'LA'; 'congestion'};
    {'Black Sea'; 'blockade'};
    {'North Europe'; 'strikes'};
    {'Fire Panama'; 'canal'};
    {'Panama'; 'drought'};
    {'Iskenderun'; 'congestion'};
    {'Red Sea'; 'piracy'}
    {'Canada'; 'low water'}
};

% Convert the dates to numerical format
highlight_dates_num = datenum(strrep(highlight_dates,'m','-'),'yyyy-mm');

% Get screen size
screenSize = get(0, 'ScreenSize');

% Create figure

f(1) = figure('Position',screenSize,'PaperPositionMode','Auto','DefaultAxesFontSize',13);
hold on
grid on
box on
x_vect = Tarray(1:end,1);
plot(x_vect,Tarray(1:end,2),'-', 'Color', [0, 0.4470, 0.7410], 'LineWidth', 2.5);

% Loop through each date
for i = 1:length(highlight_dates)
    % Get the corresponding y-value from the data
    y_loc = interp1(x_vect, Tarray(1:end,2), highlight_dates_num(i), 'linear', 'extrap');
    
    % Add a fully filled red dot at the specified location
    plot(highlight_dates_num(i), y_loc, 'ro', 'MarkerFaceColor', 'r');
    
    % Add the corresponding text at the specified location in black
    text(highlight_dates_num(i), y_loc+4, highlight_texts{i}, 'Color', 'black', 'FontSize', 10);
end

%xticks([732313 734139 735965 737791])
xticks(datenum(2014:1:2024, 1, 1));
xticklabels(arrayfun(@(year) num2str(year), 2014:1:2024, 'UniformOutput', false));
xlim([round(min(x_vect)) round(max(x_vect))])

ylabel('Price surcharge in \$ ','interpreter','latex');
title('Shipping disruptions','interpreter','latex');

% Add grid and legend
grid on
box on
hold off

%% Global data
f(length(f)+1) = figure('Position',[100 100 1000 500],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
    subplot(3,3,index)
    hold on
    grid on
    box on   
    % create x vector
    x_vect = data_proxy.decimaldates1;
    plot(x_vect, data_proxy.data_endo(data_proxy.p+1:end,index), 'LineWidth', 2);
    title(varNames_paper{index});
    
    % define xlims and ticks
    xlim([round(min(x_vect)) round(max(x_vect))])

     % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

    switch index
    case 1
        tl = ylabel('Std','Interpreter', 'latex');
    otherwise
        tl = ylabel('$100 \times \log$','Interpreter', 'latex');
    end

end

%% FEVD table 
values = char(join(data_proxy.endo,2));

for rrr = 1:data_proxy.n       % loops over rows i.e. variables
for ccc = 1:data_proxy.n   % loops over columns i.e. shocks
  contributions1(rrr,ccc,:) = fevd_estimates{rrr,ccc}(1,:); % 1 picks upp bound
  contributions2(rrr,ccc,:) = fevd_estimates{rrr,ccc}(2,:); % 2 picks the median
  contributions3(rrr,ccc,:) = fevd_estimates{rrr,ccc}(3,:); % 3 pick lower
end
  aux = sum(contributions2(rrr,:,:));
  contributions1(rrr,:,:) = (contributions1(rrr,:,:)./aux)*100; % use the same factor used in the median to normalize also upper and lower bounds values
  contributions2(rrr,:,:) = (contributions2(rrr,:,:)./aux)*100;
  contributions3(rrr,:,:) = (contributions3(rrr,:,:)./aux)*100;
end
periods = [1 12 24 36];
nrow = 1+2*length(periods); % 1 from the period column
table_fevd = repmat({' '}, nrow, 8);

for index = 1:7
  ind1 = 2;
for m = 1:length(periods)
    table_fevd(1,index) =  {['            ' (values(index,:)) '   ']}; % {'--'}
    table_fevd(ind1,index) = {['          ' num2str(contributions2(index,1,periods(m)),'%.2f') '      ']};
    table_fevd(ind1+1,index) = {['      [' num2str(contributions1(index,1,periods(m)),'%.2f') ', ' num2str(contributions3(index,1,periods(m)),'%.2f') ']  ']};
    ind1 = ind1+2;
end
end

table_fevd_copy = repmat({' '}, 9,1);
new_table_fevd = [table_fevd_copy table_fevd];
new_table_fevd{1,1} = num2str(1);
new_table_fevd{4,1} = num2str(6);
new_table_fevd{6,1} = num2str(12);
new_table_fevd{8,1} = num2str(36);

% Display table
disp(['Shipping price surcharge shock explains'])
disp(char(join(table_fevd)))

%% Write the FEVD table as LaTeX for the paper to \input (reproducible Table 2).
% Reproduces the paper's forecast-error-variance-decomposition table: the
% shipping disruption shock's posterior-median share (percent) of each
% variable's FEV at h = 1, 12, 24, 36. Regenerated on every run, so a
% re-estimation (e.g. after changing the sign-restriction set) updates the
% paper's Table 2 automatically -- no hand-typed numbers.
if ~isfolder(tablesDir); mkdir(tablesDir); end
fevdVarNames = {'GSCPI','Bulk','Oil','LNG','GECON','USCPI','USIPI'};
fevdShock = 1;  % identified shipping disruption shock (column 1)
fevdFile = fullfile(tablesDir,'table_fevd.tex');
fid = fopen(fevdFile,'w');
fprintf(fid,'%% Auto-generated by main_replication.m -- do not edit by hand.\n');
fprintf(fid,'\\begin{table}[htbp]\n\\centering\n\\caption{Forecast error variance decomposition}\n');
fprintf(fid,'\\begin{threeparttable}\n\\begin{tabular}{lccccccc}\n\\toprule \\midrule\n');
fprintf(fid,'$h$ & %s \\\\\n\\midrule\n', strjoin(fevdVarNames,' & '));
for m = 1:length(periods)
    h = periods(m);
    cells = arrayfun(@(v) sprintf('%.2f', contributions2(v,fevdShock,h)), 1:7, ...
                     'UniformOutput', false);
    fprintf(fid,'%d & %s \\\\\n', h, strjoin(cells,' & '));
end
fprintf(fid,'\\midrule \\bottomrule\n\\end{tabular}\n\\begin{tablenotes}\n\\footnotesize\n');
fprintf(fid,['\\item \\textit{Notes}: Posterior median shares of forecast error variance, in ' ...
    'percent, explained by the shipping disruption shock; each median share is divided by the ' ...
    'sum of the median shares of the seven shocks. GSCPI: Global Supply Chain ' ...
    'Pressure Index; Bulk: bulk shipping price; Oil: oil price; LNG: Japanese LNG import ' ...
    'price; GECON: global economic activity; USCPI: US consumer price index; USIPI: US ' ...
    'industrial production index.\n']);
fprintf(fid,'\\end{tablenotes}\n\\end{threeparttable}\n\\label{tab:fevd}\n\\end{table}\n');
fclose(fid);
fprintf('Wrote FEVD table: %s\n', fevdFile);

%% Write the robustness summary table as LaTeX for the paper to \input.
% Posterior-median LNG price response at month 36 for each specification,
% normalized to a one s.d. GSCPI shock (value divided by the variable-1 median
% at h = 1), matching the driver's IRF figures. The internal-instruments
% (Cholesky) spec orders the surcharge first, so its LNG response is row 5 and
% is normalized by GSCPI (variable 2). Regenerated on every run.
robTags = {'proxy','chol','rob1','rob2','2014','rob3','rob4','rob5','rob6', ...
    'rob7','rob8','rob9','rob10','rob11','rob12','rob13','rob14','rob15','rob16','rob17'};
robE = {irf_estimates, irf_estimates_chol, irf_estimates_rob1, irf_estimates_rob2, ...
    irf_estimates_2014, irf_estimates_rob3, irf_estimates_rob4, irf_estimates_rob5, ...
    irf_estimates_rob6, irf_estimates_rob7, irf_estimates_rob8, irf_estimates_rob9, ...
    irf_estimates_rob10, irf_estimates_rob11, irf_estimates_rob12, irf_estimates_rob13, ...
    irf_estimates_rob14, irf_estimates_rob15, irf_estimates_rob16, irf_estimates_rob17};
robVal = containers.Map('KeyType','char','ValueType','double');
for ii = 1:numel(robTags)
    E = robE{ii};
    if strcmp(robTags{ii},'chol'); vv = 5; rr = E{2,1}(2,1); else; vv = 4; rr = E{1,1}(2,1); end
    robVal(robTags{ii}) = E{vv,1}(2,36)/rr;
end
robBody = { ...
 'base','Baseline','proxy'; ...
 'cat','Identification strategy',''; ...
 'row','Internal instruments','chol'; ...
 'cata','Sample composition',''; ...
 'row','Covid excluded from instrument','rob1'; ...
 'row','Sample truncated to December 2021','rob2'; ...
 'row','2014--2024 subsample\tnote{b}','2014'; ...
 'cat','Confounding factors',''; ...
 'row','Energy Transportation Uncertainty control','rob3'; ...
 'row','Economic Policy Uncertainty control','rob4'; ...
 'row','Cooling-degree days control','rob5'; ...
 'cat','Lag length',''; ...
 'row','6 lags','rob6'; ...
 'row','9 lags','rob7'; ...
 'cat','Prior specification',''; ...
 'row','Normal-Wishart prior','rob8'; ...
 'row','Normal-Diffuse prior','rob9'; ...
 'row','Independent Normal-Wishart prior','rob10'; ...
 'row','$\lambda_1=2$, $\lambda_2=1$','rob11'; ...
 'row','Hyperparameters optimized by grid search','rob12'; ...
 'row','Diagonal residual covariance matrix','rob13'; ...
 'row','No sum-of-coefficients prior','rob14'; ...
 'cat','Deterministic components',''; ...
 'row','No dummy-initial-observation prior','rob15'; ...
 'row','Linear trend','rob16'; ...
 'row','No constant','rob17'};
robFile = fullfile(tablesDir,'table_rob_summary.tex');
fid = fopen(robFile,'w');
fprintf(fid,'%% Auto-generated by main_replication.m -- do not edit by hand.\n');
fprintf(fid,'\\begin{table}[htbp]\n\\centering\n\\caption{Robustness summary: LNG price response at $h=36$}\n');
fprintf(fid,'\\begin{threeparttable}\n\\begin{tabular}{lcc}\n\\toprule \\midrule\n');
fprintf(fid,'Specification & LNG price, $h{=}36$ (\\%%) & Consistent with baseline \\\\\n\\midrule\n');
for ii = 1:size(robBody,1)
    kind = robBody{ii,1}; lab = robBody{ii,2}; tag = robBody{ii,3};
    switch kind
        case 'base'
            fprintf(fid,'%s & %.1f & --- \\\\\n', lab, robVal(tag));
        case 'cat'
            fprintf(fid,'\\midrule\n\\multicolumn{3}{l}{\\textit{%s}} \\\\\n', lab);
        case 'cata'
            fprintf(fid,'\\midrule\n\\multicolumn{3}{l}{\\textit{%s}\\tnote{a}} \\\\\n', lab);
        case 'row'
            if robVal(tag) > 0; cs = 'Yes'; else; cs = 'No'; end
            fprintf(fid,'%s & %.1f & %s \\\\\n', lab, robVal(tag), cs);
    end
end
fprintf(fid,'\\midrule\\bottomrule\n\\end{tabular}\n\\begin{tablenotes}\n\\footnotesize\n');
fprintf(fid,['\\item \\textit{Notes}: Reported values are the posterior-median LNG price ' ...
    'response at the 36-month horizon, in percent, normalized to a one standard deviation ' ...
    'increase in GSCPI. The final column records whether the response at 36 months is positive, ' ...
    'as in the baseline; it is in every specification, ' ...
    'though the magnitude is most attenuated under the alternative prior families and the ' ...
    'no-sum-of-coefficients check.\n']);
fprintf(fid,['\\item[a] The Covid-exclusion and sample-truncation checks are estimated as two ' ...
    'separate specifications but reported together in a single appendix figure ' ...
    '(Figure~\\ref{fig:rob_sample}). The Covid check purges the Covid-related surcharges from the ' ...
    'instrument $z_t$ rather than adding a Covid dummy.\n']);
fprintf(fid,['\\item[b] Re-estimates the model over February 2014 to December 2024, the window ' ...
    'over which the surcharge series $z_t$ is non-zero, discussed in the sample-period footnote ' ...
    'in Section~\\ref{sec:methodology} (Figure~\\ref{fig:rob_2014start}).\n']);
fprintf(fid,'\\end{tablenotes}\n\\end{threeparttable}\n\\label{tab:rob_summary}\n\\end{table}\n');
fclose(fid);
fprintf('Wrote robustness summary table: %s\n', robFile);

%% Write the major-events table as LaTeX for the paper to \input.
% The ten documented surcharge events (the workbook's event timeline plus the
% 2019 Gulf-of-Oman episode from Section 2), each paired with its monthly
% surcharge magnitude read from data/price_surcharges_index.xlsx.
evDates  = {'2015m9','2019m8','2020m3','2020m12','2021m3','2021m8','2022m4','2022m12','2023m6','2024m1'};
evPretty = {'September 2015','August 2019','March 2020','December 2020','March 2021', ...
    'August 2021','April 2022','December 2022','June 2023','January 2024'};
evLabels = {'Yemen civil war','Strait of Hormuz attacks and Aden congestion','Covid-19 pandemic onset', ...
    'Port congestion and equipment failures','Colombo transshipment breakdown','China port lockdowns', ...
    'Black Sea blockade','Port Houston diversion and Los Angeles labor dispute','El Ni\~{n}o (Panama Canal drought)', ...
    'Red Sea attacks (Bab el-Mandeb)'};
idxC = readcell(fullfile(dataDir,'price_surcharges_index.xlsx'),'Sheet','index');
idxDate = string(idxC(2:end,1));
evFile = fullfile(tablesDir,'table_events.tex');
fid = fopen(evFile,'w');
fprintf(fid,'%% Auto-generated by main_replication.m -- do not edit by hand.\n');
fprintf(fid,'\\begin{table}[htbp]\n\\centering\n\\begin{threeparttable}\n');
fprintf(fid,'\\caption{Major disruption events in the surcharge series}\n\\label{tab:events}\n');
fprintf(fid,'\\begin{tabular}{llr}\n\\toprule \\midrule\n');
fprintf(fid,'Date & Event & Surcharge (USD/FEU) \\\\\n\\midrule\n');
for ii = 1:numel(evDates)
    k = find(idxDate == evDates{ii}, 1);
    val = idxC{k+1, 2};
    if isempty(val) || any(ismissing(val)); val = 0; end
    if val >= 1000
        vs = sprintf('%d{,}%03d', floor(val/1000), round(mod(val,1000)));
    else
        vs = sprintf('%d', round(val));
    end
    fprintf(fid,'%s & %s & %s \\\\\n', evPretty{ii}, evLabels{ii}, vs);
end
fprintf(fid,'\\midrule\\bottomrule\n\\end{tabular}\n\\begin{tablenotes}\n\\footnotesize\n');
fprintf(fid,['\\item \\textit{Notes}: Major supply-side disruption events in the narrative ' ...
    'price-surcharge series of \\citet{Bini2025}, constructed from surcharge announcements by ' ...
    'MSC, Maersk, and CMA CGM, with the associated monthly surcharge in USD per forty-foot ' ...
    'equivalent unit dry container. The series is non-zero in 46 months over February 2014 ' ...
    'to December 2024 (Appendix Table~\\ref{tab:events_full}); those listed are the events documented in the source data and in ' ...
    'Section~\\ref{sec:background}. When multiple carriers impose surcharges within the same ' ...
    'calendar month, the reported value is the sum across all overlapping announcements.\n']);
fprintf(fid,'\\end{tablenotes}\n\\end{threeparttable}\n\\end{table}\n');
fclose(fid);
fprintf('Wrote events table: %s\n', evFile);

%% Write the historical-decomposition contribution table (replaces the LNG HD figure).
% Shipping disruption shock's cumulative contribution (log points, 100*log) to
% each price over the 2020--2022 surge, from the baseline historical decomposition,
% with the share of the observed increase it explains. Shock = contributor 1,
% median row 2; the price variables enter the VAR in 100*log, so the contributions
% are already in log points.
hdd = string(data_proxy.stringdates1);
hdY = data_proxy.Y;
hi0 = find(hdd == "2020m1", 1);
hi1 = find(hdd == "2022m12", 1);
hdVars  = [4 2 3 6];   % model order: LNG, bulk shipping, oil, US CPI
hdNames = {'LNG price','Bulk shipping price','Oil price','US CPI'};
hdFile = fullfile(tablesDir,'table_hd.tex');
fid = fopen(hdFile,'w');
fprintf(fid,'%% Auto-generated by main_replication.m -- do not edit by hand.\n');
fprintf(fid,'\\begin{table}[htbp]\n\\centering\n\\caption{Shipping disruption shock: contribution to the 2020--2022 price surge}\n\\label{tab:hd}\n');
fprintf(fid,'\\begin{threeparttable}\n\\begin{tabular}{lrr}\n\\toprule \\midrule\n');
fprintf(fid,'Variable & Contribution (log pts) & Share of increase \\\\\n\\midrule\n');
for k = 1:numel(hdVars)
    v = hdVars(k);
    hdc = data_proxy.hd_estimates{1,v}(2,:);
    seg = hdY(hi0:hi1, v);
    [~,rel] = max(seg); ipk = hi0 + rel - 1;
    contrib = hdc(ipk) - hdc(hi0);
    obs     = hdY(ipk,v) - hdY(hi0,v);
    share   = 100*contrib/obs;
    fprintf(fid,'%s & %.1f & %.1f\\%% \\\\\n', hdNames{k}, contrib, share);
end
fprintf(fid,'\\midrule\\bottomrule\n\\end{tabular}\n\\begin{tablenotes}[flushleft]\n\\footnotesize\n');
fprintf(fid,['\\item \\textit{Notes}: Contribution of the shipping disruption shock, under the baseline ' ...
    'sign and correlation identification, to each price over the 2020--2022 surge, from the historical ' ...
    'decomposition. Contribution is the cumulative shock contribution in log points ($100\\times\\log$) ' ...
    'from January 2020 to each series'' peak; share of increase divides it by the observed price ' ...
    'increase over the same period.\n']);
fprintf(fid,'\\end{tablenotes}\n\\end{threeparttable}\n\\end{table}\n');
fclose(fid);
fprintf('Wrote HD contribution table: %s\n', hdFile);

%% %%%%%%%%%%%%%%%%%%%%%%%%%%% irf_estimates model %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
    hold on
    grid on
    box on
    % extract data from irf_estimates
    data_extract = irf_estimates{index,1};
    % extract reference for normalization
    ref_value = irf_estimates{1,1}(2,1);
    % normalize values
    shock_size = 1;
    norm_data_extract = shock_size*data_extract./ref_value;
    % create x vector
    x_vect = 1:data_chol.IRFperiods;    
    % plot mean value
    p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
    title(varNames_paper{index})
    
    % plot upper/lower area
    px = [x_vect'; flipud(x_vect')]; % make closed patch
    py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
    patch(px,py,1,'FaceColor',[0 0.5 1],'EdgeColor','none','facealpha',.5);
    
    % define xlims
    xlim([min(x_vect) max(x_vect)])

    % plot line y==0
    pylims=get(gca,'ylim');
    if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
        l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
        uistack(l1,'bottom');
    end 
    
 % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end

% 
%% hd_estimates output prices %%%
contributors = data_proxy.n + 1 + length(data_proxy.exo) + 1; % endog vari + constant + exog var + initial conditions 

if data_proxy.IRFt==1||data_proxy.IRFt==2||data_proxy.IRFt==3
    identified=data_proxy.n; % fully identified
    labels=data_proxy.endo; % simply use the name of the endogenous variables as labels
elseif data_proxy.IRFt==4 || data_proxy.IRFt==6 %if the model is identified by sign restrictions or sign restrictions (+ IV)
    identified=size(data_proxy.strctident.signreslabels_shocks,1); % count the labels provided in the sign res sheet (+ IV)
    labels=data_proxy.strctident.signreslabels_shocks; % signreslabels, only identified shocks
    %labels=strctident.signreslabels; % signreslabels
elseif data_proxy.IRFt==5
    identified=1; % one IV shock
    %labels=endo; % simply use the name of the endogenous variables as labels
    labels=strcat('IV Shock (',strctident.Instrument,')'); % one label for the IV shock
end

hd_estimates_full = data_proxy.hd_estimates; %rename the estimates that include the lower and upper bound for plotting purposes
clear hd_estimates
for ii=1:data_proxy.n
    for jj=1:length(hd_estimates_full)
        hd_estimates{jj,ii}(1,:) = hd_estimates_full{jj,ii}(2,:);
    end
end

% plotting phase
if data_proxy.HD==1
    %first get the contributions for fully identified models and plot them
    if identified==data_proxy.n
        if data_proxy.HDall==1 %if we want to plot all contributions
            % the actual value for each variable is given by Y
            Tobeexplained=data_proxy.Y';
            % loop over all contributors for all endogenous variable
        else %if we only want to plot the contributions of the shocks
            for ii=1:data_proxy.n
                Tobeexplained(ii,:)=hd_estimates{contributors+2,ii};
            end
        end
    else % for partially identified models
        for ii=1:data_proxy.n
            Unexplained(ii,:) = hd_estimates{contributors+1,ii};
        end
        if data_proxy.HDall==1 %if we want to plot all contributions
            % the actual value for each variable is given by Y
            Tobeexplained=data_proxy.Y';
        else
            for ii=1:data_proxy.n
                Tobeexplained(ii,:) = hd_estimates{contributors+2,ii};
            end
        end
    end
end

    toplot=zeros(contributors,1);
    nContrib=identified;
    for ii=1:contributors
        if ii<=identified
            toplot(ii,1)=1;
        end
        if data_proxy.HDall==1
            if ii>data_proxy.n
                toplot(ii,1)=1;
                nContrib=contributors; %expand the number of contributors in case HDall, where we plot initial values, constant...
            end
        end
    end

 toplot=zeros(contributors,1);
 nContrib=identified;
for ii=1:contributors
 if ii<=identified
  toplot(ii,1)=1;
 end
 if data_proxy.HDall==1
  if ii>data_proxy.n
   toplot(ii,1)=1;
   nContrib=contributors; %expand the number of contributors in case HDall, where we plot initial values, constant...
  end
 end
end

for ii=1:data_proxy.n
  plothere=1;
  toplot=zeros(contributors,1);
  nContrib=identified;
for ii=1:contributors
  if ii<=identified
   toplot(ii,1)=1; 
  end
 end
end

for ii=1:data_proxy.n
 for jj=1:nContrib
   if toplot(jj,1)==1
    contributions(:,plothere)=hd_estimates{jj,ii};
    plothere=plothere+1;
  end
 end
end

%% Historical decomposition
f(length(f)+1) = figure('Position',[100 100 900 300],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

indices = [4];
for index = indices
subplot(1,1,find(indices==index))
 hold on
 grid on
 box on
  % extract data from hd_estimates
   data_extract = hd_estimates_full{1,index};
  % create x vector
   x_vect = data_proxy.decimaldates1;
  % plot mean value
   h1 = plot(x_vect,Tobeexplained(index,:),'k','LineWidth',2);
   h2 = bar(x_vect,data_extract(2,:));

  % define xlims
   xlim([2023 max(x_vect)])
  % plot line y==0
   pylims=get(gca,'ylim');
  if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
   l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--');
   uistack(l1,'bottom');
  end
  % add title and ylabel
   tl=ylabel('\% dev.');
   set(tl,'Interpreter','latex');
   title(varNames_paper1{1,index+1});
end

% %% ROBUSTNESS Alternative ordering %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% % Variable names in each model's ordering
% varNames_model2 = {'Supply chain shock','Supply chain pressure','World industrial production','Critical materials','Coal/Gas price ratio','Oil price','Crude oil stocks','US CPI'};
% varNames_model1 = {'Supply chain shock','Supply chain pressure','World industrial production','US CPI','Oil price','Critical materials','Coal/Gas price ratio','Crude oil stocks'};
% 
% % Desired display order (same as model1)
% varNames_paper = {'Supply chain shock','Supply chain pressure','World industrial production','US CPI','Oil price','Critical materials','Coal/Gas price ratio','Crude oil stocks'};
% 
% % Create mapping: for each variable in varNames_paper, find its position in model2
% reorder_idx = zeros(1, length(varNames_paper));
% for i = 1:length(varNames_paper)
%     reorder_idx(i) = find(strcmp(varNames_model2, varNames_paper{i}));
% end
% 
% f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);
% 
% for index = 1:7
%     subplot(2,4,index)
%     hold on
%     grid on
%     box on
% 
%     % Extract data from irf_estimates (model 1 - already in correct order)
%     data_extract = irf_estimates{index,1};
% 
%     % Extract data from irf_estimates_order (model 2 - needs reordering)
%     index_reordered = reorder_idx(index);
%     data_extract_order = irf_estimates_order{index_reordered,1};
% 
%     % Extract reference for normalization
%     ref_value = irf_estimates{1,1}(2,1);
%     ref_value_order = irf_estimates_order{1,1}(2,1);
% 
%     % Normalize values
%     shock_size = 1;
%     norm_data_extract = shock_size*data_extract./ref_value;
%     norm_data_extract_order = shock_size*data_extract_order./ref_value_order;
% 
%     % Create x vector
%     x_vect = 1:data_chol.IRFperiods;
% 
%     % Plot mean value
%     p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
%     p = plot(x_vect,norm_data_extract_order(2,:),'g-','LineWidth',2);
%     title(varNames_paper{index});
% 
%     % Plot upper/lower area for model 1
%     px = [x_vect'; flipud(x_vect')];
%     py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
%     patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);
% 
%     % Plot confidence interval lines for model 2
%     p = plot(x_vect,norm_data_extract_order(1,:),'g--','LineWidth',1);
%     p = plot(x_vect,norm_data_extract_order(3,:),'g--','LineWidth',1);
% 
%     % Add y-axis label
%     tl = ylabel('\%');
%     set(tl, 'Interpreter', 'latex');
% 
%     % Define xlims
%     xlim([min(x_vect) max(x_vect)])
% 
%     % Plot line y==0
%     pylims = get(gca,'ylim');
%     if ~ismember(0,pylims) && ~(pylims(1)>0 || pylims(2)<0)
%         l1 = line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--');
%         set(l1,'HandleVisibility','off');
%         uistack(l1,'bottom');
%     end
% 
%     switch index
%         case {6}
%             leg = legend('Main','Alt ordering','Location','best');
%             set(leg,'Interpreter','latex');
%         otherwise
%             % no xlabel
%     end
% end

%% Additional IV vs Sign+Correlation restrictions%% Additional IV vs Sign+Correlation restrictions
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);
for index = 1:7
    subplot(2,4,index)
    hold on
    grid on
    box on

    % extract data
    data_extract      = irf_estimates{index,1};
    data_extract_chol = irf_estimates_chol{index+1,1};   % was index-1

    % reference for normalization
    ref_value      = irf_estimates{1,1}(2,1);          % was {2,1}
    ref_value_chol = irf_estimates_chol{2,1}(2,1);

    % normalize
    shock_size = 1;
    norm_data_extract      = shock_size * data_extract      ./ ref_value;
    norm_data_extract_chol = shock_size * data_extract_chol ./ ref_value_chol;

    % x vector
    x_vect = 1:data_chol.IRFperiods;

    % mean IRFs -- black = Sign+Corr, green = IV (chol)
    plot(x_vect, norm_data_extract(2,:),      'k-', 'LineWidth', 2);
    plot(x_vect, norm_data_extract_chol(2,:), 'g-', 'LineWidth', 2);
    title(varNames_paper{index});

    % confidence bands
    px = [x_vect'; flipud(x_vect')];
    py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
    patch(px, py, 1, 'FaceColor', [0 0.5 1.0], 'EdgeColor', 'none', 'FaceAlpha', .4);
    plot(x_vect, norm_data_extract_chol(1,:), 'g--', 'LineWidth', 1);
    plot(x_vect, norm_data_extract_chol(3,:), 'g--', 'LineWidth', 1);

    % x-axis limits
    xlim([min(x_vect) max(x_vect)])

    % zero line
    pylims = get(gca,'ylim');
    if ~ismember(0,pylims) && ~(pylims(1)>0 || pylims(2)<0)
        l1 = line(get(gca,'xlim'), [0 0], 'Color','k', 'LineStyle','--', 'HandleVisibility','off');
        uistack(l1,'bottom');
    end

    % legend
    switch index
        case {6}
            leg = legend('Sign+Corr', 'IV', 'Location', 'best');
            set(leg,'Interpreter','latex');
    end

    % ylabel
    switch index
        case 1                      % was case 2
            tl = ylabel('Std');
            set(tl,'Interpreter','latex');
        otherwise
            tl = ylabel('\%');
            set(tl,'Interpreter','latex');
    end
end

%% ROBUSTNESS 1 covid / war CRISIS %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob1= irf_estimates_rob1{index,1};
   data_extract_rob2 = irf_estimates_rob2{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob1= irf_estimates_rob1{1,1}(2,1);
   ref_value_rob2 = irf_estimates_rob2{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob1 = shock_size*data_extract_rob1./ref_value_rob1;
   norm_data_extract_rob2 = shock_size*data_extract_rob2./ref_value_rob2;
 % create x vector
   x_vect = 1:data_chol.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob1(2,:),'g-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob2(2,:),'r-','LineWidth',2);
    title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);
 
   p = plot(x_vect,norm_data_extract_rob1(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob1(3,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob2(1,:),'r--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob2(3,:),'r--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','Excl. Covid (IV)','War','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end
    % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end

%% ROBUSTNESS 3 - ETU %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob3 = irf_estimates_rob3{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob3 = irf_estimates_rob3{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob3 = shock_size*data_extract_rob3./ref_value_rob3;
 % create x vector
   x_vect = 1:data_chol.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob3(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob3(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob3(3,:),'g--','LineWidth',1);

 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','Add ETU','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

 % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end

end

%% ROBUSTNESS 4 - EPU  %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob4 = irf_estimates_rob4{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob4 = irf_estimates_rob4{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob4 = shock_size*data_extract_rob4./ref_value_rob4;
 % create x vector
   x_vect = 1:data_rob4.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob4(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob4(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob4(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','Add EPU','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end
        

 % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end

%% ROBUSTNESS 5 - 4 lags %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob5 = irf_estimates_rob5{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob5 = irf_estimates_rob5{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob5 = shock_size*data_extract_rob5./ref_value_rob5;
 % create x vector
   x_vect = 1:data_rob5.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob5(2,:),'g-','LineWidth',2);
    title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob5(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob5(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','Add cooling degree days','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

 % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end

end

%% ROBUSTNESS 6 - 6 LAGS %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob6 = irf_estimates_rob6{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob6 = irf_estimates_rob6{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob6 = shock_size*data_extract_rob6./ref_value_rob6;
 % create x vector
   x_vect = 1:data_chol.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob6(2,:),'g-','LineWidth',2);
    title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob6(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob6(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','6 lags','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end

%% ROBUSTNESS 7 - 9 LAGS %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob7 = irf_estimates_rob7{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob7 = irf_estimates_rob7{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob7 = shock_size*data_extract_rob7./ref_value_rob7;
 % create x vector
   x_vect = 1:data_chol.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob7(2,:),'g-','LineWidth',2);
    title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob7(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob7(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','9 lags','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end


%% ROBUSTNESS 8 - NW prior %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob8 = irf_estimates_rob8{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob8 = irf_estimates_rob8{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob8 = shock_size*data_extract_rob8./ref_value_rob8;
 % create x vector
   x_vect = 1:data_chol.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob8(2,:),'g-','LineWidth',2);
    title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob8(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob8(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','Nw prior','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end

%% ROBUSTNESS 9 - ND prior %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob9 = irf_estimates_rob9{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob9 = irf_estimates_rob9{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob9 = shock_size*data_extract_rob9./ref_value_rob9;
 % create x vector
   x_vect = 1:data_chol.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob9(2,:),'g-','LineWidth',2);
    title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob9(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob9(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','NDiffuse prior','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end

%% ROBUSTNESS 10 - INW prior %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob10 = irf_estimates_rob10{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob10 = irf_estimates_rob10{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob10 = shock_size*data_extract_rob10./ref_value_rob10;
 % create x vector
   x_vect = 1:data_rob10.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob10(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob10(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob10(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','INW prior','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end


 % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end

end


%% ROBUSTNESS 11 - VAR-OLS %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob11 = irf_estimates_rob11{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob11 = irf_estimates_rob11{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob11 = shock_size*data_extract_rob11./ref_value_rob11;
 % create x vector
   x_vect = 1:data_rob11.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob11(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob11(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob11(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','Looser prior','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end

end

%% ROBUSTNESS 12 - Hyper %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob12 = irf_estimates_rob12{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob12 = irf_estimates_rob12{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob12 = shock_size*data_extract_rob12./ref_value_rob12;
 % create x vector
   x_vect = 1:data_rob12.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob12(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob12(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob12(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','Hyper','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

 % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end

end

%% ROBUSTNESS 13 - Diag Minnesota %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob13 = irf_estimates_rob13{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob13 = irf_estimates_rob13{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob13 = shock_size*data_extract_rob13./ref_value_rob13;
 % create x vector
   x_vect = 1:data_rob13.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob13(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob13(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob13(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','Diag Minnesota','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

 % xlabel
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end

end

%% ROBUSTNESS 14 - SoC prior %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob14 = irf_estimates_rob14{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob14 = irf_estimates_rob14{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob14 = shock_size*data_extract_rob14./ref_value_rob14;
 % create x vector
   x_vect = 1:data_rob14.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob14(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob14(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob14(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','No SoC prior','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end
    
   switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end

end

%% ROBUSTNESS 15 - Coint %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob15 = irf_estimates_rob15{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob15 = irf_estimates_rob15{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob15 = shock_size*data_extract_rob15./ref_value_rob15;
 % create x vector
   x_vect = 1:data_rob15.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob15(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob15(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob15(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','No coint prior','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end

end

%% ROBUSTNESS Trend %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob16 = irf_estimates_rob16{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob16 = irf_estimates_rob16{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob16 = shock_size*data_extract_rob16./ref_value_rob16;
 % create x vector
   x_vect = 1:data_rob16.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob16(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob16(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob16(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','Add trend','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
    end
end

%% ROBUSTNESS 17 - No CONS %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_rob17 = irf_estimates_rob17{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_rob17 = irf_estimates_rob17{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_rob17 = shock_size*data_extract_rob17./ref_value_rob17;
 % create x vector
   x_vect = 1:data_rob17.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_rob17(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_rob17(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_rob17(3,:),'g--','LineWidth',1);
                
 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end 

   switch index
       case {6}
         leg = legend('Main','No constant','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end

%% ROBUSTNESS 2014-2024 subsample %%%%%%%%%%%%%%%%%%%%%%%%%%%
% Fig 22 (appendix): re-estimate the model over Feb 2014 - Dec 2024, the
% window in which the surcharge series is non-zero, overlaid on the
% 2008-2024 baseline (Reviewer P1.2 / P2.6).
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data from irf_estimates
   data_extract = irf_estimates{index,1};
   data_extract_2014 = irf_estimates_2014{index,1};
 % extract reference for normalization
   ref_value = irf_estimates{1,1}(2,1);
   ref_value_2014 = irf_estimates_2014{1,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract = shock_size*data_extract./ref_value;
   norm_data_extract_2014 = shock_size*data_extract_2014./ref_value_2014;
 % create x vector
   x_vect = 1:data_2014.IRFperiods;
 % plot mean value
   p = plot(x_vect,norm_data_extract(2,:),'k-','LineWidth',2);
   p = plot(x_vect,norm_data_extract_2014(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract(3,:)'; flipud(norm_data_extract(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   p = plot(x_vect,norm_data_extract_2014(1,:),'g--','LineWidth',1);
   p = plot(x_vect,norm_data_extract_2014(3,:),'g--','LineWidth',1);

 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end

   switch index
       case {6}
         leg = legend('Main','2014--2024','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end

%% ROBUSTNESS alternative variable ordering (chol vs chol2) %%%%%%%%%%%%%%%
% Fig 23 (appendix): does the VAR variable ordering matter? Compare the
% standard Cholesky ordering (chol) against a reordered Cholesky (chol2)
% that moves US CPI and US IPI up, right after GSCPI (Reviewer P1.2). The
% baseline sign+correlation identification is ordering-invariant, so the
% ordering test is run under a recursive scheme where order actually bites.
% chol2 reorders the endogenous vector, so each baseline panel pulls a
% different row of its IRF cell:
%   chol  endo: gscs gscpi bulk poil lng gecon uscpi usipi -> panel i = row i+1
%   chol2 endo: gscs gscpi uscpi usipi bulk poil lng gecon -> panel i = remap(i)
chol2Remap = [2 5 6 7 8 3 4];   % rows for gscpi bulk poil lng gecon uscpi usipi
f(length(f)+1) = figure('Position',[100 100 1000 600],'PaperPositionMode','Auto','DefaultAxesFontSize',13);

for index = 1:7
   subplot(2,4,index)
   hold on
   grid on
   box on
 % extract data: chol standard order (row index+1), chol2 reordered (remap)
   data_extract_chol  = irf_estimates_chol{index+1,1};
   data_extract_chol2 = irf_estimates_chol2{chol2Remap(index),1};
 % reference for normalization: GSCPI (row 2) in each model
   ref_value_chol  = irf_estimates_chol{2,1}(2,1);
   ref_value_chol2 = irf_estimates_chol2{2,1}(2,1);
 % normalize values
   shock_size = 1;
   norm_data_extract_chol  = shock_size*data_extract_chol ./ref_value_chol;
   norm_data_extract_chol2 = shock_size*data_extract_chol2./ref_value_chol2;
 % create x vector
   x_vect = 1:data_chol.IRFperiods;
 % plot mean value -- black = standard order, green = reordered
   plot(x_vect,norm_data_extract_chol(2,:), 'k-','LineWidth',2);
   plot(x_vect,norm_data_extract_chol2(2,:),'g-','LineWidth',2);
   title(varNames_paper{index});

 % plot upper/lower area (patch for standard, dashed for reordered)
   px = [x_vect'; flipud(x_vect')]; % make closed patch
   py = [norm_data_extract_chol(3,:)'; flipud(norm_data_extract_chol(1,:)')];
   patch(px,py,1,'FaceColor',[0 0.5 1.0],'EdgeColor','none','facealpha',.4);

   plot(x_vect,norm_data_extract_chol2(1,:),'g--','LineWidth',1);
   plot(x_vect,norm_data_extract_chol2(3,:),'g--','LineWidth',1);

 % define xlims
   xlim([min(x_vect) max(x_vect)])

 % plot line y==0
   pylims=get(gca,'ylim');
   if~ismember(0,pylims)&&~(pylims(1)>0||pylims(2)<0)
    l1=line(get(gca,'xlim'),[0 0],'Color','k','LineStyle','--','HandleVisibility','off');
    uistack(l1,'bottom');
   end

   switch index
       case {6}
         leg = legend('Standard order','Reordered','Location','best');
         set(leg,'Interpreter','latex');
       otherwise
           % no xlabel
   end

    switch index
    case 1
        tl = ylabel('Std');
        set(tl, 'Interpreter', 'latex');
    otherwise
        tl = ylabel('\%');
        set(tl, 'Interpreter', 'latex');
   end
end

%% % Export %%%%
% source https://github.com/ojwoodford/export_fig
% The figures are built in paper order, so figures/fig<N>.png IS the
% paper's Figure N (fig1..fig23). No remap needed.
disp('Export figure to png');
if ~isfolder(figDir)
    mkdir(figDir)
end

for ind = 1:length(f)
    figure(f(ind))   % select by handle, not position: in replication_mode=true
                     % BEAR opens its own diagnostic figures during estimation,
                     % so figure(ind) would export the wrong plot.
    export_fig(fullfile(figDir, sprintf('fig%d.png', ind)), '-transparent', '-r300');
end

%% Integrity lock (mlock).
% The lockfile mlock.lock.json pins the SHA-256 of every tracked file plus the
% MATLAB release and product versions. On a fast (cached) run, verify against
% it and warn on drift. On a full re-estimation, results/ and figures/ change,
% so print a reminder to regenerate the lock with generate_lock.m.
lockFile = fullfile(projectRoot,'mlock.lock.json');
if replication_mode == true
    fprintf(['\nRe-estimation changed results/ and figures/. ' ...
             'Regenerate the lockfile:  run generate_lock\n']);
elseif isfile(lockFile)
    addpath(fullfile(projectRoot,'mlock-0.6.0'));
    [ok, report] = mlock.verify(lockFile);
    if ~ok
        warning('mlock drift: %d changed, %d missing. See report.', ...
            numel(report.changed), numel(report.missing));
    end
end
