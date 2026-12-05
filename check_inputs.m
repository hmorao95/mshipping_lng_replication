function check_inputs(projectRoot, extra)
%CHECK_INPUTS Stop with instructions if an input the package cannot ship is missing.
%
%   check_inputs(projectRoot)            checks BEAR, the surcharge series, bulk_price and gecon
%   check_inputs(projectRoot, {'col'})   also checks the named columns
%
% Every estimation script calls this check first. Two kinds of input are not
% in the public package because their owners do not allow redistribution:
%
% 1. The BEAR toolbox 5.2.2 (European Central Bank). Its End User Licence
%    Agreement bars distribution without the ECB's permission. Install it as
%    described in toolboxes/README.md.
% 2. Three series, whose columns are not in data/data_ngas.xlsx (nor is
%    data/price_surcharges_index.xlsx):
%      gscs*       Shipping price surcharge series (Bini, 2025), gscs and gscs_nocovid
%      bulk_price  Baltic Dry Index (Baltic Exchange, paid licence)
%      gecon       Global economic conditions indicator (Baumeister, Korobilis and Lee)
%    data/restricted/README.md explains how to obtain them and add the
%    columns with data/restricted/fill_restricted.m.

if nargin < 2, extra = {}; end

bear = fullfile(projectRoot,'toolboxes','BEAR-toolbox','tbx','bear','BEARmain.m');
if ~isfile(bear)   % the pinned copy, not any BEAR on the ambient path
    error('replication:noBEAR', ...
        ['The BEAR toolbox 5.2.2 is not installed. Its licence does not allow ' ...
         'redistribution, so the public package does not include it. Install ' ...
         'it in toolboxes/BEAR-toolbox as described in toolboxes/README.md.']);
end

cols  = [{'gscs','gscs_nocovid','bulk_price','gecon'}, extra];
books = {'data_ngas.xlsx'};
missing = {};
for b = 1:numel(books)
    f = fullfile(projectRoot,'data',books{b});
    T = readtable(f,'Sheet','data','VariableNamingRule','preserve');
    for c = 1:numel(cols)
        if ~ismember(cols{c}, T.Properties.VariableNames) || all(isnan(T.(cols{c})))
            missing{end+1} = sprintf('%s in data/%s', cols{c}, books{b}); %#ok<AGROW>
        end
    end
    I = readtable(f,'Sheet','IV','VariableNamingRule','preserve');
    if ~ismember('gscs', I.Properties.VariableNames) || all(isnan(I.gscs))
        missing{end+1} = sprintf('gscs in sheet IV of data/%s', books{b}); %#ok<AGROW>
    end
end
if ~isfile(fullfile(projectRoot,'data','price_surcharges_index.xlsx'))
    missing{end+1} = 'data/price_surcharges_index.xlsx';
end
if ~isempty(missing)
    error('replication:restrictedData', ...
        ['Licensed series missing:\n  %s\n\nThese series cannot be ' ...
         'redistributed, so the public package does not include them. Obtain ' ...
         'them as described in data/restricted/README.md, save the CSV ' ...
         'files there, and run data/restricted/fill_restricted.m.'], ...
        strjoin(missing, sprintf('\n  ')));
end
end
