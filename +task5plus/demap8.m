function bits = demap8(U,q,gain)
% Generalized Cartesian nearest-neighbour QAM demapper.

q = double(q(:));

[N,Nd] = size(U);

assert(numel(q)==N);
assert(all(ismember(q,[0 1 2 4 6 8 10 12])));

if nargin<3 || isempty(gain)

    gain = ones(size(U));

end

gain = bsxfun(@plus,gain,zeros(size(U)));

K = sum(q);

offset = [0;cumsum(q)];

bits = zeros(K*Nd,1);

for k = 1:N

    m = q(k);

    if m==0
        continue;
    end

    idx = offset(k)+(1:m)' + (0:Nd-1)*K;

    if m<=6

        b = task4.demap( ...
            U(k,:),m,gain(k,:));

        bits(idx(:)) = b(:);

    else

        h = m/2;
        L = 2^h;

        normalization = sqrt(2*(L^2-1)/3);

        g = gain(k,:);

        z = complex(zeros(1,Nd));

        valid = abs(g)>eps & ...
            isfinite(g) & isfinite(U(k,:));

        z(valid) = U(k,valid)./g(valid);

        z = normalization*z;

        % Independent nearest PAM decisions.
        iI = round((real(z)+L-1)/2);
        iQ = round((imag(z)+L-1)/2);

        iI = uint16(min(L-1,max(0,iI)));
        iQ = uint16(min(L-1,max(0,iQ)));

        % Binary to Gray code.
        gI = bitxor(iI,bitshift(iI,-1));
        gQ = bitxor(iQ,bitshift(iQ,-1));

        B = zeros(m,Nd);

        for j = 1:h

            B(j,:) = double(bitget(gI,h-j+1));

            B(j+h,:) = double(bitget(gQ,h-j+1));

        end

        bits(idx(:)) = B(:);

    end

end
end