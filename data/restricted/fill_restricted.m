function fill_restricted(mode, workbook)
%FILL_RESTRICTED Write the series that cannot be redistributed into the workbooks.
%
%   fill_restricted            reads the CSV files in this folder, adds their
%                              columns to data/data_ngas.xlsx, and rebuilds
%                              data/price_surcharges_index.xlsx
%   fill_restricted('hash', f) prints the vintage fingerprint of the columns
%                              already stored in workbook f
%
% Input files (see README.md in this folder), one row per month, header row
% first, date as YYYY-MM, January 2008 to December 2024 at least:
%   surcharges_monthly.csv  date,gscs,gscs_nocovid
%                           Shipping price surcharge series of Bini (2025),
%                           USD per forty-foot container, and the same series
%                           without the Covid-related events
%   bdi_monthly.csv         date,bdi    Baltic Dry Index, close on the last
%                                       trading day of the month
%   gecon_monthly.csv       date,gecon  "Standardized GECON" from Baumeister's
%                                       GECON_indicator.xlsx
%
% Stored values:
%   gscs* as given   bulk_price = 100*log(bdi)   gecon = gecon
%
% After writing, each column's fingerprint is compared with the one of the
% vintage used in the paper (SHA-256 of the lines "<yyyymm label>,%.4f",
% 2008m1-2024m12). A mismatch is reported, not treated as an error: providers
% revise their series, and a later vintage gives different estimates.

here = fileparts(mfilename('fullpath'));
root = fileparts(fileparts(here));

% Fingerprints of the vintage used in the paper.
paper = struct( ...
    'gscs',           '12e4dad8dc90b858e2aca6eabc976b694b43e908281f6994cdb15f56dab93796', ...
    'gscs_nocovid',   '06932dae1707b07c2bff0f4c8909724ec0895bf366028772b41f3497c88c2523', ...
    'bulk_price',     '6523efd63d0e612b5025af7cc5af13eb8eccb4b8e3440b26b0fccc66e64764d5', ...
    'gecon',          'ce49a4071e5fc43fc6ff8aaec3d5f10923fea7c8b92e8ef0c0ff6ed08d178520');

gs = {'gscs','gscs_nocovid'};

if nargin >= 1 && strcmpi(mode,'hash')
    for c = fieldnames(paper)'
        [lab, v] = read_column(workbook, 'data', c{1});
        fprintf('%-15s %s\n', c{1}, fingerprint(lab, v));
    end
    return
end

% {file, source columns, workbook columns, transform, required, sheets}
spec = { ...
    'surcharges_monthly.csv', gs,      gs,             @(x) x,          true,  {'data','IV'} ; ...
    'bdi_monthly.csv',        {'bdi'},   {'bulk_price'}, @(x) 100*log(x), true,  {'data'} ; ...
    'gecon_monthly.csv',      {'gecon'}, {'gecon'},      @(x) x,          true,  {'data'}};

books = {fullfile(root,'data','data_ngas.xlsx')};
for k = 1:size(spec,1)
    src = fullfile(here, spec{k,1});
    if ~isfile(src)
        if spec{k,5}
            error('replication:restrictedData', ...
                'Missing %s. See data/restricted/README.md.', src);
        end
        fprintf('Skipping %s (optional, not found).\n', spec{k,1});
        continue
    end
    S = readtable(src, 'TextType','string', 'Delimiter',',');
    assert(all(ismember([{'date'}, spec{k,2}], S.Properties.VariableNames)), ...
        '%s must have the columns date,%s', spec{k,1}, strjoin(spec{k,2}, ','));
    srcKey = month_key(S.date);
    for b = 1:numel(books)
        for sh = spec{k,6}
            for j = 1:numel(spec{k,3})
                [lab, ~, col] = read_column(books{b}, sh{1}, spec{k,3}{j}, true);
                key = compose('%04d-%02d', str2double(extractBefore(lab,'m')), ...
                                           str2double(extractAfter(lab,'m')));
                inS = in_sample(lab);
                [ok, loc] = ismember(key, srcKey);
                if ~all(ok(inS))
                    error('replication:restrictedData', '%s lacks months: %s', ...
                        spec{k,1}, strjoin(key(inS & ~ok), ', '));
                end
                v = nan(numel(lab),1);
                v(ok) = spec{k,4}(S.(spec{k,2}{j})(loc(ok)));
                v(~inS) = NaN;                       % keep rows after 2024m12 empty
                last = find(~isnan(v), 1, 'last');
                writematrix(v(1:last), books{b}, 'Sheet',sh{1}, 'Range', [col_letter(col) '2']);
                % Read the column back, so the check covers what is in the file.
                [lab2, v2] = read_column(books{b}, sh{1}, spec{k,3}{j});
                [~, f] = fileparts(books{b});
                if strcmp(fingerprint(lab2, v2), paper.(spec{k,3}{j}))
                    fprintf('%-15s -> %s.xlsx [%s]: matches the paper vintage.\n', spec{k,3}{j}, f, sh{1});
                else
                    fprintf(['%-15s -> %s.xlsx [%s]: written, but differs from the paper ' ...
                             'vintage; estimates may differ.\n'], spec{k,3}{j}, f, sh{1});
                end
            end
        end
    end
    if strcmp(spec{k,1}, 'surcharges_monthly.csv')
        write_index(root, S, srcKey);
    end
end
end

function write_index(root, S, srcKey)
% data/price_surcharges_index.xlsx, sheet "index": the surcharge series from
% 2014m1 to 2024m12, read by main_replication.m (Figure 1, Table 1).
yy = str2double(extractBefore(srcKey,'-')); mm = str2double(extractAfter(srcKey,'-'));
keep = yy >= 2014 & yy <= 2024;
date = compose('%dm%d', yy(keep), mm(keep));
price_surchages = S.gscs(keep);
f = fullfile(root,'data','price_surcharges_index.xlsx');
if isfile(f), delete(f); end
writetable(table(date, price_surchages), f, 'Sheet','index');
fprintf('price_surcharges_index.xlsx written (%d months).\n', numel(date));
end

function key = month_key(d)
if isdatetime(d)
    key = string(datetime(d,'Format','yyyy-MM'));
else
    key = string(d);
end
key = extractBefore(key + "-00", 8);                 % YYYY-MM
end

function tf = in_sample(lab)
y = str2double(extractBefore(lab,'m'));
tf = y >= 2008 & y <= 2024;
end

function [lab, v, col] = read_column(book, sheet, name, create)
% With create = true, a column that is not in the sheet is added after the
% last one: the public workbook does not include the restricted columns, and
% BEAR finds every column by its header.
% A fixed range, so that row 1 is the header row even when A1 is the only
% header cell and it is empty (readcell would otherwise start at the dates).
C = readcell(book, 'Sheet',sheet, 'Range','A1:AZ2000');
hdr = C(1,:);
col = find(cellfun(@(h) ischar(h) && strcmp(h,name), hdr), 1);
if isempty(col) && nargin >= 4 && create
    used = find(~cellfun(@(h) isempty(h) || (isnumeric(h) && all(isnan(h))) || ...
                isa(h,'missing'), hdr), 1, 'last');
    col = max([used, 1]) + 1;
    writecell({name}, book, 'Sheet',sheet, 'Range', [col_letter(col) '1']);
    C(:, end+1:col) = {missing};
end
assert(~isempty(col), 'Column %s not found in sheet %s of %s', name, sheet, book);
lab = string(C(2:end,1));
keep = startsWith(lab, ["19","20"]);
lab = lab(keep);
raw = C(2:end, col);
raw = raw(keep);
v = nan(numel(raw),1);
for i = 1:numel(raw)
    if isnumeric(raw{i}) && ~isempty(raw{i}), v(i) = raw{i}; end
end
end

function fp = fingerprint(lab, v)
in = in_sample(lab);
txt = strjoin(compose('%s,%.4f', lab(in), v(in)), newline);
md = java.security.MessageDigest.getInstance('SHA-256');
h = typecast(md.digest(uint8(char(txt))), 'uint8');
fp = lower(reshape(dec2hex(h)', 1, []));
end

function L = col_letter(n)
L = '';
while n > 0
    r = mod(n-1, 26);
    L = [char(65 + r) L]; %#ok<AGROW>
    n = floor((n-1)/26);
end
end
