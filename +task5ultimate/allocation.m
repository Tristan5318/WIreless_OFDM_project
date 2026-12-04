function q = allocation(cal,qLow,qHigh,fraction,nProtect,qProtect)
% Assign the higher modulation to the strongest carriers
% according to measured EVM-based quality.

if nargin<5
    nProtect = 0;
end

if nargin<6
    qProtect = qLow;
end

N = cal.N;

nHigh = round(fraction*N);

nHigh = max(0,min(N-nProtect,nHigh));

q = qLow*ones(N,1);

if nProtect>0

    q(cal.order(1:nProtect)) = qProtect;

end

if nHigh>0

    q(cal.order(end-nHigh+1:end)) = qHigh;

end

end