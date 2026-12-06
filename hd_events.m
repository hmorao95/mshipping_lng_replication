% hd_events.m -- Table 5 and Figure 4, step 1: event-level historical decomposition of the
% LNG price. The contribution of the shipping shock to the LNG price at date t is
%     c_t = sum_{s<=t} Theta_{t-s} * eta_{1,s},
% where Theta_tau is the response of the LNG price to the shock after tau months
% and eta_{1,s} the identified shock in month s. This script splits c_t by the
% month s in which each shock occurred, draw by draw, so that
%   * the contribution of every surcharge month s (z_s ~= 0) is dated, and
%   * persistent effects of earlier shocks are separated from shocks of 2023/2024.
% Theta is rebuilt per draw from the saved reduced-form coefficients (beta_gibbs)
% and structural impact matrix (D_record) up to the full sample length, because the
% stored IRFs stop at 36 months. The construction is validated against BEAR's own
% historical decomposition (hd_record) before anything is reported.
% No re-estimation. ASCII only. Writes results/hd_events.mat and prints a summary.

projectRoot = fileparts(mfilename('fullpath'));
if isempty(projectRoot); projectRoot = pwd; end
R = load(fullfile(projectRoot,'results','results_ngas_proxy.mat'), ...
    'beta_gibbs','D_record','ETA_record','struct_irf_record','hd_record','stringdates1','n','p','IRFperiods');
IVt = readtable(fullfile(projectRoot,'data','data_ngas.xlsx'),'Sheet','IV','VariableNamingRule','preserve');
ivDates = string(IVt{:,1});
n = R.n; p = R.p; LNG = 4; SH = 1;
dts = string(R.stringdates1); T = numel(dts);
M = size(R.beta_gibbs,2); k = size(R.beta_gibbs,1)/n;
E1 = R.ETA_record{SH}; if size(E1,1)~=T; E1 = E1'; end        % T x M
fprintf('draws %d, T %d, k %d, p %d\n', M, T, k, p);

% ---- Theta_tau (LNG response to shock 1), tau = 0..T-1, per draw ------------
Theta = zeros(M,T);
for d = 1:M
    B = reshape(R.beta_gibbs(:,d), k, n);
    Phi = zeros(n,n,p);
    for j = 1:p; Phi(:,:,j) = B((j-1)*n+1:j*n,:)'; end
    Dm = reshape(R.D_record(:,d), n, n);
    Psi = zeros(n,n,T); Psi(:,:,1) = eye(n);
    for tau = 1:T-1
        acc = zeros(n,n);
        for j = 1:min(tau,p); acc = acc + Phi(:,:,j)*Psi(:,:,tau-j+1); end
        Psi(:,:,tau+1) = acc;
    end
    for tau = 0:T-1; Theta(d,tau+1) = Psi(LNG,:,tau+1)*Dm(:,SH); end
end

% ---- validation against BEAR -------------------------------------------------
Hs = R.IRFperiods;
S4 = R.struct_irf_record{LNG,SH}; if size(S4,1)~=M; S4 = S4'; end
fprintf('validation 1: max |Theta(0..%d) - struct_irf_record| over draws = %.3g (scale %.3g)\n', ...
    Hs-1, max(max(abs(Theta(:,1:Hs)-S4(:,1:Hs)))), median(abs(S4(:))));
hdb = R.hd_record{SH,LNG}; if size(hdb,1)~=M; hdb = hdb'; end
% my contribution c_t (all draws), compare with BEAR's hd_record
C = zeros(M,T);
for t = 1:T
    s = 1:t; C(:,t) = sum(Theta(:,t-s+1).*E1(s,:)',2);
end
fprintf('validation 2: median |c_t - hd_record| = %.3g ; median |hd_record| = %.3g ; corr = %.4f\n', ...
    median(abs(C(:)-hdb(:))), median(abs(hdb(:))), corr(C(:),hdb(:)));

% ---- groupings ---------------------------------------------------------------
[tf,loc] = ismember(dts, ivDates); assert(all(tf));
z = IVt.gscs(loc);
yr = zeros(T,1); mo = zeros(T,1);
for i = 1:T; tk = regexp(char(dts(i)),'(\d{4})[mM](\d+)','tokens','once'); yr(i) = str2double(tk{1}); mo(i) = str2double(tk{2}); end
dd = yr + (mo-1)/12;
evt = find(z ~= 0);
t0 = find(yr==2022 & mo==1); t1 = T;               % report window 2022m1..2024m12
win = t0:t1;
grpName = {'before 2022','2022','2023','2024'};
grpIdx = {find(yr<2022), find(yr==2022), find(yr==2023), find(yr==2024)};
Gc = zeros(M,numel(win),numel(grpIdx));            % contribution by origin year
Ev = zeros(M,numel(win),numel(evt));               % contribution of each surcharge month
EvOther = zeros(M,numel(win));                     % shocks in months without a surcharge event
for wi = 1:numel(win)
    t = win(wi); s = 1:t;
    contrib = Theta(:,t-s+1).*E1(s,:)';            % M x t
    for g = 1:numel(grpIdx)
        sg = grpIdx{g}; sg = sg(sg<=t);
        if ~isempty(sg); Gc(:,wi,g) = sum(contrib(:,sg),2); end
    end
    for e = 1:numel(evt)
        if evt(e) <= t; Ev(:,wi,e) = contrib(:,evt(e)); end
    end
    ne = setdiff(s, evt); EvOther(:,wi) = sum(contrib(:,ne),2);
end
tot = C(:,win);
q = @(x) [quantile(x,0.16,1); quantile(x,0.5,1); quantile(x,0.84,1)];

save(fullfile(projectRoot,'results','hd_events.mat'),'win','dts','evt','z','grpName','tot','Gc','Ev','EvOther','yr','mo','Theta','E1','-v7.3');

% ---- summary -----------------------------------------------------------------
fprintf('\nTotal shipping contribution to the LNG price (log pts x100), median [68%%]:\n');
for lab = {'2022m6','2022m12','2023m3','2023m6','2023m12','2024m6','2024m12'}
    wi = find(dts(win)==lab{1}); qq = q(tot(:,wi));
    qg = zeros(3,numel(grpIdx)); for g = 1:numel(grpIdx); qg(:,g) = q(Gc(:,wi,g)); end
    fprintf('%-8s total %5.1f [%5.1f,%5.1f] | by origin: ', lab{1}, qq(2), qq(1), qq(3));
    for g = 1:numel(grpIdx); fprintf('%s %5.1f  ', grpName{g}, qg(2,g)); end
    fprintf('\n');
end
fprintf('\nContribution of individual surcharge months (median) at selected dates:\n');
sel = {'2023m3','2023m12','2024m12'};
rows = [];
for e = 1:numel(evt)
    if yr(evt(e)) < 2020; continue; end
    r = zeros(1,numel(sel)); lo = r; hi = r;
    for j = 1:numel(sel); wi = find(dts(win)==sel{j}); qq = q(Ev(:,wi,e)); r(j) = qq(2); lo(j) = qq(1); hi(j) = qq(3); end
    fprintf('%-8s z=%6.0f | %s: %6.2f [%5.2f,%5.2f] | %s: %6.2f [%5.2f,%5.2f] | %s: %6.2f [%5.2f,%5.2f]\n', ...
        dts(evt(e)), z(evt(e)), sel{1}, r(1), lo(1), hi(1), sel{2}, r(2), lo(2), hi(2), sel{3}, r(3), lo(3), hi(3));
end
for j = 1:numel(sel); wi = find(dts(win)==sel{j}); qq = q(EvOther(:,wi)); fprintf('months without a surcharge event, %s: %6.2f [%5.2f,%5.2f]\n', sel{j}, qq(2), qq(1), qq(3)); end
fprintf('\nHD_EVENTS_COMPLETE\n');
