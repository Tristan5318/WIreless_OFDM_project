function ch = characterize(capture_file)
%CHARACTERIZE Estimate the effective acoustic channel.
%
% Uses known training and, for offline diagnostics,
% the known transmitted payload.
%
% Data-aided estimates include noise, ICI and ISI.

d = load(capture_file);

[r,rd] = task5.evaluate( ...
    d.x,d.b,d.td,d.a,d.cfg.target_ber);

if ~r.Received

    warning('task5:NoChannelEstimate', ...
        'Cannot characterize an undetected frame.');

    ch = [];

    return;

end

A = d.td.A_data;

Z = rd.Z_data;

H0 = rd.H0(:);

N = numel(H0);

B = d.a.conf.ofdm.bandwidth;

C = d.a.conf.ofdm.cplen;

if strcmp(d.a.kind,'extended')
    C = d.a.p.C;
end

Tblock = (N+C)/B;

%% Frequency and delay axes

frequency_hz = ...
    (-floor(N/2):ceil(N/2)-1).'*B/N;

delay_ms = ...
    1000*(-floor(N/2):ceil(N/2)-1).'/B;

%% Training-derived effective CIR and PDP

h0 = fftshift(ifft(H0));

P0 = abs(h0).^2;

P0 = P0/max(max(P0),eps);

pdp_db = 10*log10(max(P0,eps));

% Heuristic significant-delay interval.
% Not a direct or guaranteed cyclic-prefix requirement.

significant = pdp_db >= -25;

if any(significant)

    delay_span_ms = ...
        max(delay_ms(significant)) - ...
        min(delay_ms(significant));

else

    delay_span_ms = NaN;

end

%% Offline data-aided channel estimate

assert(isequal(size(A),size(Z)));

active = all(abs(A)>0,2);

Hdata = nan(size(A));

Hdata(active,:) = Z(active,:)./A(active,:);

time_s = (1:size(A,2))*Tblock;

%% Temporal diagnostics

Hact = Hdata(active,:);

coherence = nan(1,size(Hact,2)-1);

for n = 2:size(Hact,2)

    v = Hact(:,n-1);

    w = Hact(:,n);

    den = norm(v)*norm(w);

    if den > 0

        coherence(n-1) = abs(v'*w)/den;

    end

end

mean_gain = sqrt(mean(abs(Hact).^2,1));

gain_relative_db = 20*log10( ...
    max(mean_gain,eps)/ ...
    max(mean_gain(1),eps));

ref = H0(active);

phase_relative = angle(sum( ...
    conj(ref).*Hact,1));

phase_unwrapped = unwrap(phase_relative);

%% Store diagnostics

ch = struct();

ch.capture_file = string(capture_file);

ch.profile = d.a.name;

ch.frequency_hz = frequency_hz;

ch.delay_ms = delay_ms;

ch.H0 = H0;

ch.Hdata = Hdata;

ch.CFR_dB = 20*log10(max( ...
    abs(fftshift(H0)),eps));

ch.PDP_dB = pdp_db;

ch.time_s = time_s;

ch.gain_relative_dB = gain_relative_db;

ch.phase_relative_rad = phase_unwrapped;

ch.interblock_coherence = coherence;

ch.delay_span_ms = delay_span_ms;

ch.cp_ms = 1000*C/B;

ch.BER_percent = r.BER_percent;

ch.EVM_percent = r.EVM_percent;

fprintf('\nEffective channel characterization:\n');

fprintf('BER: %.5f %%\n',ch.BER_percent);

fprintf('EVM: %.5f %%\n',ch.EVM_percent);

fprintf('Significant delay span (-25 dB): %.3f ms\n', ...
    ch.delay_span_ms);

fprintf('Current CP: %.3f ms\n',ch.cp_ms);

fprintf('Mean interblock coherence: %.5f\n', ...
    mean(coherence,'omitnan'));

end
