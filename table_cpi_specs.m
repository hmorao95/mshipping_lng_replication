% table_cpi_specs.m -- Table 8 and Figure 5: US consumer-price response and its share of
% forecast-error variance (FEVD) under the baseline, the Covid-purged instrument,
% the pre-war sample and the joint (Covid-purged + pre-war) specification.
%
% Direct specifications (baseline 'proxy', Covid-purged 'rob1', pre-war 'rob2')
% are read from the cached BEAR results. The joint specification is the
% sign-restricted pre-war draws (results_ngas_prewarsign.mat) filtered by BEAR's
% correlation test with the Covid-purged instrument, as in table_joint.m; its FEVD
% is computed draw by draw from the structural IRFs exactly as bear.fevd does.
% FEVD shares follow the paper's convention (main_replication.m): the shock's
% median share divided by the sum of the medians over the n shocks, times 100;
% the raw median share is reported alongside. No re-estimation. ASCII only.
% Writes tables/table_cpi_specs.tex and figures/fig_cpi_specs.pdf.

projectRoot = fileparts(mfilename('fullpath'));
if isempty(projectRoot); projectRoot = pwd; end
res = fullfile(projectRoot,'results'); dev = fullfile(res,'auxiliary');
IVt = readtable(fullfile(projectRoot,'data','data_ngas.xlsx'),'Sheet','IV','VariableNamingRule','preserve');
ivDates = string(IVt{:,1});
IDX = 1; FLIP = 0; CPI = 6; GSC = 1; n = 7;

S = struct('label',{},'panel',{},'irf',{},'fev',{},'fevraw',{},'acc',{});

%% direct specifications from the cached BEAR estimates
direct = {'proxy','Baseline (2008--2024, full instrument)'; ...
          'rob1', 'Covid-purged instrument (2008--2024)'; ...
          'rob2', 'Sample ending December 2021 (full instrument)'};
for k = 1:size(direct,1)
    D = load(fullfile(res,['results_ngas_' direct{k,1} '.mat']),'irf_estimates','fevd_estimates');
    H = size(D.irf_estimates{CPI,IDX},2); nrm = D.irf_estimates{GSC,IDX}(2,1);
    irf = D.irf_estimates{CPI,IDX}/nrm; irf = [min(irf([1 3],:),[],1); irf(2,:); max(irf([1 3],:),[],1)];
    med = zeros(n,H); for s = 1:n; med(s,:) = D.fevd_estimates{CPI,s}(2,:); end
    tot = sum(med,1);
    fev = 100*D.fevd_estimates{CPI,IDX}./tot;                 % rows: lower, median, upper
    S(end+1) = struct('label',direct{k,2},'panel',1,'irf',irf,'fev',fev,'fevraw',100*med(IDX,:),'acc',NaN); %#ok<SAGROW>
end

%% draw-level specifications (filtering of sign-restricted draws)
for pnl = 1:2
    if pnl == 1; tag = 'prewarsign'; else; tag = 'proxysign'; end
    R = load(fullfile(dev,['results_ngas_' tag '.mat']),'ETA_record','struct_irf_record','IRFperiods','stringdates1');
    Hh = R.IRFperiods; dts = string(R.stringdates1); T = numel(dts);
    E1 = R.ETA_record{1}; if size(E1,1)==T; M = size(E1,2); else; M = size(E1,1); end
    ETA = zeros(T,n,M);
    for k = 1:n; Ek = R.ETA_record{k}; if size(Ek,1)~=T; Ek = Ek'; end; ETA(:,k,:) = Ek; end
    [tf,loc] = ismember(dts, ivDates); assert(all(tf));
    g = IVt.gscs(loc); nc = IVt.gscs_nocovid(loc);
    GS = pickall(R.struct_irf_record{GSC,IDX},Hh,M);
    CP = cell(1,n); for s = 1:n; CP{s} = pickall(R.struct_irf_record{CPI,s},Hh,M); end
    FE = cell(1,n); tot = zeros(M,Hh);
    for s = 1:n; FE{s} = cumsum(CP{s}.^2,2); tot = tot + FE{s}; end
    for s = 1:n; FE{s} = FE{s}./tot; end                       % per-draw shares, as bear.fevd
    mF = beartest(ETA,g,IDX,FLIP); mP = beartest(ETA,nc,IDX,FLIP);
    if pnl == 1
        sets = {mF,'check',  'Filtered check: sample ending December 2021, full instrument'; ...
                mP,'joint',  'Covid-purged instrument and sample ending December 2021 (joint)'; ...
                true(M,1),'sign','Sign restrictions only, sample ending December 2021'};
    else
        sets = {mF,'check',  'Filtered check: 2008--2024, full instrument'; ...
                true(M,1),'sign','Sign restrictions only, 2008--2024'};
    end
    for q = 1:size(sets,1)
        m = sets{q,1}; nrm = median(GS(m,1));
        irf = zeros(3,Hh); med = zeros(n,Hh); fl = zeros(1,Hh); fu = zeros(1,Hh);
        for h = 1:Hh
            irf(:,h) = q3(CP{IDX}(m,h)/nrm);
        end
        for s = 1:n; med(s,:) = median(FE{s}(m,:),1); end
        tt = sum(med,1);
        fq = zeros(3,Hh); for h = 1:Hh; fq(:,h) = q3(FE{IDX}(m,h)); end
        fev = 100*fq./tt;
        acc = 100*nnz(m)/M;
        if strcmp(sets{q,2},'check')
            fprintf('check [%s] filtered FEVD h=36: %.1f   IRF h=36: %.2f\n', tag, fev(2,36), irf(2,36));
            continue
        end
        S(end+1) = struct('label',sets{q,3},'panel',2,'irf',irf,'fev',fev,'fevraw',100*med(IDX,:),'acc',acc); %#ok<SAGROW>
    end
end

%% report
HH = [1 12 24 36];
fprintf('\n%-66s %8s | IRF h=1 | h=12 | h=36 | FEVD h=12 | h=36 [band] | raw h=36\n','specification','accept');
for k = 1:numel(S)
    r = S(k);
    fprintf('%-66s %7.1f%% | %5.2f | %5.2f [%5.2f,%5.2f] | %5.2f [%5.2f,%5.2f] | %5.1f | %5.1f [%4.1f,%4.1f] | %5.1f\n', ...
        r.label, r.acc, r.irf(2,1), r.irf(2,12), r.irf(1,12), r.irf(3,12), r.irf(2,36), r.irf(1,36), r.irf(3,36), ...
        r.fev(2,12), r.fev(2,36), r.fev(1,36), r.fev(3,36), r.fevraw(36));
end

%% LaTeX table
fid = fopen(fullfile(projectRoot,'tables','table_cpi_specs.tex'),'w');
fprintf(fid,'%% Auto-generated by table_cpi_specs.m -- do not edit by hand.\n');
fprintf(fid,'\\begin{table}[htbp]\n\\centering\\scriptsize\n\\caption{US consumer prices across specifications: response and variance share}\n\\begin{threeparttable}\n');
fprintf(fid,'\\begin{tabular}{p{4.4cm}ccccc}\n\\toprule\\midrule\n');
fprintf(fid,' & \\multicolumn{2}{c}{Response (\\%%)} & \\multicolumn{3}{c}{Variance share (\\%%)} \\\\\n');
fprintf(fid,'\\cmidrule(lr){2-3}\\cmidrule(lr){4-6}\n');
fprintf(fid,'Specification & $h{=}12$ & $h{=}36$ & $h{=}12$ & $h{=}36$ & $h{=}36$, raw \\\\\n');
heads = {'Estimated directly','Obtained by filtering sign-restricted draws'};
last = 0;
for k = 1:numel(S)
    r = S(k);
    if r.panel ~= last
        fprintf(fid,'\\midrule\n\\multicolumn{6}{l}{\\textit{%s}} \\\\\n', heads{r.panel}); last = r.panel;
    end
    fprintf(fid,'%s & %.2f [%.2f, %.2f] & %.2f [%.2f, %.2f] & %.1f & %.1f [%.1f, %.1f] & %.1f \\\\\n', r.label, ...
        r.irf(2,12), r.irf(1,12), r.irf(3,12), r.irf(2,36), r.irf(1,36), r.irf(3,36), ...
        r.fev(2,12), r.fev(2,36), r.fev(1,36), r.fev(3,36), r.fevraw(36));
end
fprintf(fid,'\\midrule\\bottomrule\n\\end{tabular}\n\\begin{tablenotes}\n\\footnotesize\n');
fprintf(fid,['\\item \\textit{Notes}: Posterior medians with 68 percent bands of the response of US consumer prices to the shipping disruption shock, ' ...
  'normalized as in Figure~\\ref{fig:irf}, and of the shock''s share of the forecast-error variance of US consumer prices. ' ...
  '\\textit{Variance share} follows the convention of Table~\\ref{tab:fevd}: the median share divided by the sum of the median shares of the seven shocks; ' ...
  'the band of the variance share is the 16th and 84th percentiles of the raw share divided by the same sum; ' ...
  '\\textit{raw} is the median share before that rescaling. The two specifications in the lower panel are obtained by keeping, from the sign-restricted draws, ' ...
  'those that pass the correlation test with the named instrument (see Section~\\ref{sec:rob}); the joint specification retains %.1f percent of the draws.\n'], S(4).acc);
fprintf(fid,'\\end{tablenotes}\n\\end{threeparttable}\n\\label{tab:cpi_specs}\n\\end{table}\n');
fclose(fid);

%% figure
cols = [0 0 0; 0.00 0.45 0.74; 0.85 0.33 0.10; 0.47 0.67 0.19; 0.5 0.5 0.5; 0.5 0.5 0.5];
ls = {'-','-','-','-','--',':'};
order = [1 2 3 4 5 6];
fig = figure('Visible','off','Position',[100 100 1000 380]);
subplot(1,2,1); hold on;
x = 0:(size(S(1).irf,2)-1);
fill([x fliplr(x)],[S(1).irf(1,:) fliplr(S(1).irf(3,:))],[0.85 0.85 0.85],'EdgeColor','none','FaceAlpha',0.6);
for k = order; plot(x,S(k).irf(2,:),ls{k},'Color',cols(k,:),'LineWidth',1.5); end
plot([0 48],[0 0],'-','Color',[0.7 0.7 0.7],'HandleVisibility','off'); xlim([0 48]); title('US consumer prices: response (\%)','Interpreter','latex'); xlabel('months');
legend({'68% band, baseline','Baseline','Covid-purged instrument','Sample to Dec 2021','Joint (filtered)','Sign only, to Dec 2021','Sign only, 2008-2024'},'Location','northwest','FontSize',7,'Box','off');
subplot(1,2,2); hold on;
for k = order; plot(x,S(k).fev(2,:),ls{k},'Color',cols(k,:),'LineWidth',1.5); end
xlim([0 48]); title('Share of forecast-error variance (\%)','Interpreter','latex'); xlabel('months');
if ~isfolder(fullfile(projectRoot,'figures')); mkdir(fullfile(projectRoot,'figures')); end
exportgraphics(fig, fullfile(projectRoot,'figures','fig_cpi_specs.pdf'),'ContentType','vector');
close(fig);
fprintf('\nWrote tables/table_cpi_specs.tex and figures/fig_cpi_specs.pdf\nTABLE_CPI_SPECS_COMPLETE\n');

%% ---- local functions ----
function X = pickall(Mx, H, M)
    if size(Mx,1)==M && size(Mx,2)==H; X = Mx; else; X = Mx'; end
end
function [pass,c1] = beartest(ETA,z,idx,flip)
    [T,n,acc] = size(ETA); zs = (z-mean(z))/std(z);
    Es = (ETA - mean(ETA,1)) ./ std(ETA,0,1);
    c = reshape(sum(Es .* zs,1)/(T-1), n, acc)'; t = c .* sqrt((T-2)./(1-c.^2));
    pv = betainc((T-2)./((T-2)+t.^2), (T-2)/2, 0.5);
    if flip==1; [~,best] = max(abs(c),[],2); else; [~,best] = max(c,[],2); end
    [~,bestsq] = max(c.^2,[],2);
    pass = best==idx & bestsq==idx & pv(:,idx)<0.1; c1 = c(:,idx);
end
function q = q3(x)
    xs = sort(x(:)); k = numel(xs); p = [0.16 0.5 0.84]; pos = max(1,min(k,p*(k-1)+1));
    lo = floor(pos); hi = ceil(pos); q = (xs(lo)' + (pos-lo).*(xs(hi)'-xs(lo)'))';
end
