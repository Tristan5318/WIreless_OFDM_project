function [tx,td] = transmit(a,b)
%TRANSMIT Common interface for original and extended TX.

assert(numel(b) == a.nbits);
assert(all(b(:)==0 | b(:)==1));

b = b(:);

switch a.kind

    case 'legacy'

        [tx,~,td] = txofdm(b,a.conf);

    case 'extended'

        [tx,td] = task4.tx(b,a.p);

    otherwise

        error('task5:UnknownProfile', ...
            'Unknown transmitter type.');

end

tx = tx(:);

assert(isreal(tx) && all(isfinite(tx)));

assert(max(abs(tx)) <= 1 + 1e-10, ...
    'Transmitter waveform exceeds digital full scale.');

assert(abs(numel(tx)/a.conf.f_s-a.T) < 1e-6, ...
    'Unexpected frame duration.');

end
