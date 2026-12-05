function s = bear_settings_BVAR(excelPath)

%% BVAR EXAMPLE 

% VAR model selected (1=OLS VAR, 2=BVAR, 3=mean-adjusted BVAR, 4=panel Bayesian VAR, 5=Stochastic volatility BVAR, 6=Time varying, 7=Mixed Frequency)
if nargin < 1
    s = BEARsettings(2);
else
    s = BEARsettings(2, 'ExcelFile', excelPath);
end

%% general data and model information
% data frequency (1=yearly, 2= quarterly, 3=monthly, 4=weekly, 5=daily, 6=undated)
s.frequency=3;
% sample start date; must be a string consistent with the date formats of the toolbox
s.startdate='2008m1';
% sample end date; must be a string consistent with the date formats of the toolbox
s.enddate='2024m12';
% endogenous variables; must be a single string, with variable names separated by a space
s.varendo='gscpi bulk_price poil lng_price gecon uscpi usipi';
% endogenous variables; must be a single string, with variable names separated by a space
% rob1: Covid robustness now purges the pandemic from the INSTRUMENT (see the
% gscs_nocovid CorrelInstrument below) instead of adding a Covid dummy; the
% 'covid' exogenous dummy is therefore dropped.
s.varexo='gprh';
% number of lags
s.lags=12;
% inclusion of a constant (1=yes, 0=no)
s.const=1;
% excel results file name
s.excelFile = 'data_ngas';
s.results_sub = 'results_ngas_rob1';
s.results_path = fullfile(pwd, 'results');
% to output results in excel
s.results=1;
% output charts
s.plot=1;
% save matlab workspace (1=yes, 0=no)
s.workspace=1;

%% FAVAR
% augment VAR model with factors (1=yes, 0=no)
s.favar.FAVAR=0; 

%% selected prior
% 11=Minnesota (univariate AR), 12=Minnesota (diagonal VAR estimates), 13=Minnesota (full VAR estimates)
% 21=Normal-Wishart(S0 as univariate AR), 22=Normal-Wishart(S0 as identity)
% 31=Independent Normal-Wishart(S0 as univariate AR), 32=Independent Normal-Wishart(S0 as identity)
% 41=Normal-diffuse
% 51=Dummy observations
s.prior=13;
% hyperparameter: autoregressive coefficient
s.ar=1.0;
% set to 1 if you want individual priors, 0 for default
s.PriorExcel=1; 
% set to 1 if you want individual priors, 0 for default
s.priorsexogenous=0; 
% hyperparameter: lambda1
s.lambda1=0.1;
% hyperparameter: lambda2
s.lambda2=0.5;
% hyperparameter: lambda3
s.lambda3=1;
% hyperparameter: lambda4
s.lambda4=10^5;
% hyperparameter: lambda5
s.lambda5=0.001;
% hyperparameter: lambda6
s.lambda6=1;
% hyperparameter: lambda7
s.lambda7=1;
% hyperparameter: lambda8
s.lambda8=1;

% total number of iterations for the Gibbs sampler
s.It=3000;
% number of burn-in iterations for the Gibbs sampler
s.Bu=2000;
% hyperparameter optimisation by grid search (1=yes, 0=no)
s.hogs=0;
% block exogeneity (1=yes, 0=no)
s.bex=0;
% sum-of-coefficients application (1=yes, 0=no)
s.scoeff=1;
% dummy initial observation application (1=yes, 0=no)
s.iobs=1;
% Long run prior option
s.lrp=0;
% create H matrix for the long run priors % H=[1 1 0 0;-1 1 0 0;0 0 1 1;0 0 -1 1];
% now taken from excel loadH.m
s.priorf=100;

%% Model options
s.IRF=1;          % activate impulse response functions (1=yes, 0=no)
s.IRFperiods=36;  % number of periods for impulse response functions
s.F=0;            % activate unconditional forecasts (1=yes, 0=no)
s.FEVD=1;         % activate forecast error variance decomposition (1=yes, 0=no)
s.HD=0;           % activate historical decomposition (1=yes, 0=no)
s.HDall=0;        % if we want to plot the entire decomposition, all contributions (includes deterministic part)HDall
s.CF=0;           % activate conditional forecasts (1=yes, 0=no)
%s.CFt=0;          % 1=standard (all shocks), 2=standard (shock-specific), 3=tilting (median), 4=tilting (interval)

% structural identification (1=none, 2=Cholesky, 3=triangular factorisation, 4=sign, zero, magnitude, relative magnitude, FEVD, correlation restrictions,
% 5=IV identification, 6=IV identification & sign, zero, magnitude, relative magnitude, FEVD, correlation restrictions)
s.IRFt=4;

s.strctident.MM=0; % option for Median model (0=no (standard), 1=yes)
s.strctident.CorrelShock='GSCS (IV)'; % exact labelname of the shock defined in one of the "...res values" excel sheets, otherwise if the shock is not identified yet name it 'CorrelShock'
s.strctident.CorrelInstrument='gscs_nocovid'; % IV variable in excel sheet "IV"; gscs with the Covid-period events zeroed (baseline uses 'gscs')

%% Forecast 
s.Fstartdate='2019q1'; % start date for forecasts (has to be an in-sample date; otherwise, ignore and set Fendsmpl=1)
s.Fenddate='2021q4';   % end date for forecasts
s.Fendsmpl=1;          % start forecasts immediately after the final sample period (1=yes, 0=no) has to be set to 1 if start date for forecasts is not in-sample
s.Feval=0;             % activate forecast evaluation (1=yes, 0=no)
s.hstep=1;             % step ahead evaluation
s.window_size=0;       % window_size for iterative forecasting 0 if no iterative forecasting
s.evaluation_size=0.5; % evaluation_size as percent of window_size   
                                                                                                                     
%% Credibility bands
s.cband=0.68;    % confidence/credibility level for VAR coefficients
s.IRFband=0.68;  % confidence/credibility level for impusle response functions
s.Fband=0.68;    % confidence/credibility level for forecasts
s.FEVDband=0.68; % confidence/credibility level for forecast error variance decomposition
s.HDband=0.68;   % confidence/credibility level for historical decomposition