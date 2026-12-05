% joint_p21a.m -- Round-2 point P2.1a: the joint specification (Covid events
% purged from the instrument AND the sample ending before the war), and how
% much the instrument contributes in each sample.
%
% Method. The correlation-restricted posterior is the sign-restricted posterior
% filtered by BEAR's correlation test (bear.CheckCorrelWithIV). So, starting
% from draws that satisfy the sign restrictions only, the draws that also pass
% the test with a given instrument are draws from that specification. This
% gives every specification, its exact acceptance rate, and a placebo
% benchmark (instrument timing randomly permuted) from one set of draws.
%
% Inputs (results/dev_not_used_in_paper): results_ngas_prewarsign.mat (sample
% to 2021m12) and results_ngas_proxysign.mat (full sample), both estimated
% with the sign restrictions only. Writes tables/table_joint.tex.
% ASCII only.

projectRoot = fileparts(mfilename('fullpath'));
if isempty(projectRoot); projectRoot = pwd; end
dev = fullfile(projectRoot,'results','dev_not_used_in_paper');
IVt = readtable(fullfile(projectRoot,'data','data_ngas.xlsx'),'Sheet','IV','VariableNamingRule','preserve');
ivDates = string(IVt{:,1});
IDX = 1; FLIP = 0;            % shipping shock is shock 1; no sign flip (as in the paper's specs)
rng(11); NPERM = 200;

panels = {'prewarsign','Sample ending December 2021', 'rob2'; ...
          'proxysign', 'Full sample, 2008--2024',     'proxy'};
out = struct('panel',{},'rows',{});
for pnl = 1:size(panels,1)
    R = load(fullfile(dev,['results_ngas_' panels{pnl,1} '.mat']), ...
             'ETA_record','struct_irf_record','IRFperiods','stringdates1','n');
    H = R.IRFperiods; n = R.n; dts = string(R.stringdates1); T = numel(dts);
    E1 = R.ETA_record{1}; if size(E1,1)==T; M = size(E1,2); else; M = size(E1,1); end
    ETA = zeros(T,n,M);
    for k = 1:n; Ek = R.ETA_record{k}; if size(Ek,1)~=T; Ek = Ek'; end; ETA(:,k,:) = Ek; end
    [tf,loc] = ismember(dts, ivDates); assert(all(tf));
    g = IVt.gscs(loc); nc = IVt.gscs_nocovid(loc);
    irf = @(v) pickall(R.struct_irf_record{v,IDX}, H, M);     % M x H draws
    LNG = irf(4); CPI = irf(6); GS = irf(1);

    [mF,cF] = beartest(ETA,g,IDX,FLIP);
    [mP,cP] = beartest(ETA,nc,IDX,FLIP);
    % placebo: permute the timing of the purged instrument
    pr = zeros(NPERM,1); pool = false(M,1); l36 = nan(NPERM,1);
    for b = 1:NPERM
        mb = beartest(ETA,nc(randperm(T)),IDX,FLIP);
        pr(b) = mean(mb); pool = pool | mb;
        if nnz(mb) >= 20; l36(b) = median(LNG(mb,36))/median(GS(mb,1)); end
    end
    prs = sort(pr);
    prg = zeros(NPERM,1); for b = 1:NPERM; prg(b) = mean(beartest(ETA,g(randperm(T)),IDX,FLIP)); end
    prgs = sort(prg);
    fprintf('   placebo for the FULL instrument: mean %.1f%%, 95th pct %.1f%%, share of placebos >= actual (%.1f%%): %.1f%%\n', ...
        100*mean(prg), 100*prgs(ceil(.95*NPERM)), 100*mean(mF), 100*mean(prg >= mean(mF)));
    S = {'Sign restrictions only',                true(M,1), NaN,         NaN; ...
         'and full instrument',                   mF,        median(cF),  NaN; ...
         'and Covid-purged instrument',           mP,        median(cP),  NaN};
    fprintf('\n=== %s : %d sign-restricted draws, T=%d (%s..%s) ===\n', panels{pnl,2}, M, T, dts(1), dts(end));
    fprintf('%-34s %7s %8s %8s  %-22s %-22s %-20s\n','identification','draws','accept','medCorr','LNG h=1','LNG h=36','US CPI h=36');
    rows = {};
    for s = 1:size(S,1)
        m = S{s,2}; k = nnz(m); nrm = median(GS(m,1));
        a = q3(LNG(m,1)/nrm); b = q3(LNG(m,36)/nrm); c = q3(CPI(m,36)/nrm);
        fprintf('%-34s %7d %7.1f%% %8.3f  %5.1f [%5.1f,%5.1f]   %5.1f [%5.1f,%5.1f]   %5.2f [%5.2f,%5.2f]\n', ...
            S{s,1}, k, 100*k/M, S{s,3}, a(2),a(1),a(3), b(2),b(1),b(3), c(2),c(1),c(3));
        rows(end+1,:) = {S{s,1}, k, 100*k/M, S{s,3}, a, b, c}; %#ok<SAGROW>
    end
    fprintf('%-34s %7s %7.1f%% %8s  placebo acceptance: mean, [5th, 95th pct] = %.1f%% [%.1f%%, %.1f%%]\n', ...
        'and permuted purged instrument', '-', 100*mean(pr), '-', 100*mean(pr), 100*prs(ceil(.05*NPERM)), 100*prs(ceil(.95*NPERM)));
    l36s = sort(l36(~isnan(l36)));
    fprintf('   LNG h=36 under placebo instruments: median %.1f, [5th,95th] = [%.1f, %.1f] (n=%d placebo sets)\n', ...
        median(l36s), l36s(max(1,ceil(.05*numel(l36s)))), l36s(ceil(.95*numel(l36s))), numel(l36s));
    fprintf('   share of placebo instruments with acceptance >= purged instrument: %.1f%%\n', 100*mean(pr >= mean(mP)));
    % validation against the cached BEAR estimate of the full-instrument spec
    C = load(fullfile(projectRoot,'results',['results_ngas_' panels{pnl,3} '.mat']),'irf_estimates');
    cb = C.irf_estimates{4,1}(:,36)/C.irf_estimates{1,1}(2,1);
    fprintf('   validation, full instrument: filtered LNG h=36 = %.1f [%.1f, %.1f]  vs  BEAR (%s) = %.1f [%.1f, %.1f]\n', ...
        rows{2,6}(2), rows{2,6}(1), rows{2,6}(3), panels{pnl,3}, cb(2), min(cb([1 3])), max(cb([1 3])));
    out(pnl).panel = panels{pnl,2}; out(pnl).rows = rows; out(pnl).M = M;
    out(pnl).pl = [100*mean(pr) 100*prs(ceil(.05*NPERM)) 100*prs(ceil(.95*NPERM))];
    out(pnl).pl36 = [median(l36s) l36s(max(1,ceil(.05*numel(l36s)))) l36s(ceil(.95*numel(l36s)))];
    out(pnl).pge = 100*mean(pr >= mean(mP));
    out(pnl).pgf = 100*mean(prg >= mean(mF));
end

%% LaTeX table
fid = fopen(fullfile(projectRoot,'tables','table_joint.tex'),'w');
fprintf(fid,'%% Auto-generated by joint_p21a.m -- do not edit by hand.\n');
fprintf(fid,'\\begin{table}[htbp]\n\\centering\\footnotesize\n\\caption{What the instrument adds: pandemic events and the pre-war sample}\n\\begin{threeparttable}\n');
fprintf(fid,'\\begin{tabular}{p{4.6cm}cccc}\n\\toprule\\midrule\n');
fprintf(fid,'Identification & Accepted (\\%%) & Corr.\\ with $z_t$ & LNG, $h{=}36$ & US CPI, $h{=}36$ \\\\\n');
lab = {'Sign restrictions only','\quad and full instrument','\quad and Covid-purged instrument'};
for pnl = 1:numel(out)
    fprintf(fid,'\\midrule\n\\multicolumn{5}{l}{\\textit{%s}} \\\\\n', out(pnl).panel);
    for s = 1:3
        r = out(pnl).rows(s,:);
        if isnan(r{4}); cs = '---'; else; cs = sprintf('%.2f', r{4}); end
        if s==1; ac = '---'; else; ac = sprintf('%.1f', r{3}); end
        fprintf(fid,'%s & %s & %s & %.1f [%.1f, %.1f] & %.2f [%.2f, %.2f] \\\\\n', lab{s}, ac, cs, ...
            r{6}(2), r{6}(1), r{6}(3), r{7}(2), r{7}(1), r{7}(3));
    end
    fprintf(fid,'\\quad and permuted purged instrument & %.1f [%.1f, %.1f] & --- & %.1f [%.1f, %.1f] & --- \\\\\n', ...
        out(pnl).pl(1), out(pnl).pl(2), out(pnl).pl(3), out(pnl).pl36(1), out(pnl).pl36(2), out(pnl).pl36(3));
end
fprintf(fid,'\\midrule\\bottomrule\n\\end{tabular}\n\\begin{tablenotes}\n\\footnotesize\n');
fprintf(fid,['\\item \\textit{Notes}: Each panel starts from draws that satisfy the sign restrictions of Table~\\ref{tab:restrictions} only ' ...
  '(%s and %s draws) and keeps those that also pass the correlation restriction of Equation~\\eqref{eq:corr} with the instrument named in the row; ' ...
  'the retained draws are draws from that specification. \\textit{Accepted} is the share of sign-restricted draws retained. ' ...
  '\\textit{Corr.} is the median correlation between the shipping shock and the instrument across sign-restricted draws. ' ...
  'Responses are posterior medians with 68 percent bands, normalized as in Figure~\\ref{fig:irf}. ' ...
  'The last row of each panel replaces the Covid-purged instrument by %d random permutations of its timing and reports the mean and the 5th to 95th percentile range across permutations; ' ...
  'its LNG entry is the median and range, across the permutations that retain at least 20 draws, of the median response. ' ...
  'The shares of permutations that reach the acceptance of the actual instrument are %.1f percent (sample ending December 2021) and %.1f percent (full sample) for the full instrument, ' ...
  'and %.1f and %.1f percent for the Covid-purged instrument.\n'], ...
  regexprep(sprintf('%d',out(1).M),'(\d)(?=(\d{3})+$)','$1{,}'), regexprep(sprintf('%d',out(2).M),'(\d)(?=(\d{3})+$)','$1{,}'), NPERM, ...
  out(1).pgf, out(2).pgf, out(1).pge, out(2).pge);
fprintf(fid,'\\end{tablenotes}\n\\end{threeparttable}\n\\label{tab:joint}\n\\end{table}\n');
fclose(fid);
fprintf('\nWrote tables/table_joint.tex\nJOINT_P21A_COMPLETE\n');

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
    lo = floor(pos); hi = ceil(pos); q = xs(lo)' + (pos-lo).*(xs(hi)'-xs(lo)');
end
