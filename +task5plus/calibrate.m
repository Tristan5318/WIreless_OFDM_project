function cal = calibrate(folder)
% Rank subcarriers from independent, previously recorded
% training observations.
%
% No transmitted payload bits are used.
% Ranking is based on effective channel magnitude, not
% on a separately measured per-subcarrier SNR.

files = dir(fullfile(folder,'captures', ...
    '*_C_64QAM_LS.mat'));

assert(~isempty(files), ...
    'No reference 64-QAM LS captures found.');

H = [];

for k = 1:numel(files)

    file = fullfile(files(k).folder,files(k).name);

    d = load(file);

    [~,rd] = task4.rx(d.x,d.a.p);

    h = rd.H0(:);

    assert(numel(h) == 512);

    H(:,end+1) = h;

end

power = median(abs(H).^2,2);

relative_dB = 10*log10( ...
    max(power,eps)/max(power));

[~,order] = sort(power,'ascend');

cal = struct();

cal.H = H;
cal.power = power;
cal.relative_dB = relative_dB;
cal.order = order;
cal.source_files = {files.name};

fprintf('\nCALIBRATION COMPLETED\n');
fprintf('Training captures: %d\n',numel(files));

fprintf('Relative CFR dynamic range: %.2f dB\n', ...
    max(relative_dB)-min(relative_dB));

end