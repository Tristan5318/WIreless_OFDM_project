function cal = calibrate(folder,N)
% Offline quality calibration.
%
% Uses previously transmitted known calibration payloads.
% These are NOT used by the receiver during decoding.
%
% EVM-based quality includes noise and residual distortion.
% It is not assumed to be a pure AWGN SNR.

if N==512

    name = 'J256_N512_C24_P64';

elseif N==1024

    name = 'J64_N1024_C24_P64';

else

    error('Calibration available for N=512 and N=1024.');

end

files = dir(fullfile(folder,'captures', ...
    ['*_' name '.mat']));

assert(~isempty(files), ...
    'No matching calibration captures found.');

error_energy = zeros(N,1);
signal_energy = zeros(N,1);

H = [];

for k = 1:numel(files)

    d = load(fullfile(files(k).folder,files(k).name));

    % Receiver has access only to recorded signal and
    % ordinary receiver configuration.
    [~,rd] = task4.rx(d.x,d.a.p);

    % Known payload is used only for offline evaluation.
    A = d.td.A_data;
    Ah = rd.A_hat;

    assert(size(A,1)==N);
    assert(isequal(size(A),size(Ah)));

    error_energy = error_energy + ...
        sum(abs(Ah-A).^2,2);

    signal_energy = signal_energy + ...
        sum(abs(A).^2,2);

    H(:,end+1) = rd.H0(:);

end

evm2 = error_energy./max(signal_energy,eps);

quality_dB = -10*log10(max(evm2,eps));

[~,order] = sort(quality_dB,'ascend');

power = median(abs(H).^2,2);

cal = struct();

cal.N = N;

cal.profile = name;

cal.H = H;

cal.evm_percent = 100*sqrt(evm2);

cal.quality_dB = quality_dB;

cal.relative_gain_dB = ...
    10*log10(max(power,eps)/max(power));

cal.order = order;

cal.source_files = {files.name};

fprintf('\nQUALITY CALIBRATION N=%d\n',N);

fprintf('Captures: %d\n',numel(files));

fprintf('Median subcarrier EVM: %.3f %%\n', ...
    median(cal.evm_percent));

fprintf('Quality range: %.2f to %.2f dB\n', ...
    min(quality_dB),max(quality_dB));

end