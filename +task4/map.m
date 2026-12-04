function A=map(bits,q,Nd)

% TASK5PLUS_256_DISPATCH
if any(ismember(q(:),[8 10 12]))
    A = task5plus.map8(bits,q,Nd);
    return;
end

%MAP Mixed bit allocation, natural FFT ordering.

q=q(:);

assert(all(ismember(q,[0 1 2 4 6])));

assert(isvector(bits)&&all(bits(:)==0|bits(:)==1));

assert(numel(bits)==sum(q)*Nd,'Payload length mismatch');

B=reshape(double(bits(:)),sum(q),Nd);

A=complex(zeros(numel(q),Nd));

start=cumsum([0;q]);

for k=find(q>0).'

    s=task4.constellation(q(k));

    index=2.^(q(k)-1:-1:0)* ...
        B(start(k)+1:start(k+1),:)+1;

    A(k,:)=reshape(s.points(index),1,[]);

end

end
