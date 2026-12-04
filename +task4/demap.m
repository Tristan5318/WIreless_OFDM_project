function bits=demap(U,q,gain)

% TASK5PLUS_256_DISPATCH
if any(ismember(q(:),[8 10 12]))
    if nargin < 3 || isempty(gain)
        gain = ones(size(U));
    end
    bits = task5plus.demap8(U,q,gain);
    return;
end

%DEMAP Nearest constellation point, including MMSE output gain.

q=q(:);

assert(size(U,1)==numel(q));

if nargin<3
    gain=ones(size(U));
end

assert(isequal(size(gain),size(U)) && ...
    all(isfinite(U(:))) && all(isfinite(gain(:))));

B=zeros(sum(q),size(U,2));

start=cumsum([0;q]);

for k=find(q>0).'

    s=task4.constellation(q(k));

    d=abs(U(k,:)-s.points*gain(k,:)).^2;

    [~,idx]=min(d,[],1);

    B(start(k)+1:start(k+1),:)=s.labels(idx,:).';

end

bits=B(:);

end
