function s=constellation(scheme)
%CONSTELLATION Gray-labelled unit-average-energy BPSK and square QAM.

if isnumeric(scheme)
    q=scheme;
else
    switch upper(char(scheme))
        case 'BPSK', q=1;
        case 'QPSK', q=2;
        case '16QAM', q=4;
        case '16-QAM', q=4;
        case '64QAM', q=6;
        case '64-QAM', q=6;
        otherwise
            error('task4:Scheme','Unknown constellation');
    end
end

assert(isscalar(q)&&ismember(q,[1 2 4 6]));

s.q=q;
s.labels=dec2bin(0:2^q-1,q)-'0';

if q==1

    s.points=[1;-1];

elseif q==2

    % Preserve original QPSK bit ordering.
    s.points=((1-2*s.labels(:,2)) + ...
        1j*(1-2*s.labels(:,1)))/sqrt(2);

else

    b=q/2;
    L=2^b;

    gray=bitxor(uint32(0:L-1), ...
        bitshift(uint32(0:L-1),-1));

    lookup=zeros(L,1);

    lookup(double(gray)+1)=(L-1:-2:1-L).';

    weights=2.^(b-1:-1:0).';

    Q=lookup(s.labels(:,1:b)*weights+1);
    I=lookup(s.labels(:,b+1:end)*weights+1);

    s.points=(I+1j*Q)/sqrt(2*(L^2-1)/3);

end

end
