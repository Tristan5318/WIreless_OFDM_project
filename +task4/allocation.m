function q=allocation(H,noise_var,mode)
%ALLOCATION Heuristic based on independent calibration training.
% Not water filling or a guaranteed BER allocation.

assert(isfinite(noise_var)&&noise_var>=0);

P=abs(H(:)).^2;

assert(any(P>0));

snr=10*log10(P/max(noise_var,eps));

% Reject deep fades relative to strongest subcarrier.

usable=P>=max(P)*10^(-25/10);

q=zeros(size(P));

q(usable & snr>=10)=2;

if strcmp(mode,'adaptive')

    q(usable & snr>=18)=4;

    q(usable & snr>=26)=6;

elseif ~strcmp(mode,'qpsk')

    error('task4:Allocation','Unknown allocation mode');

end

end
