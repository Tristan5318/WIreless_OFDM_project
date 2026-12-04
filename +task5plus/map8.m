function A = map8(bits,q,Nd)
% Backward-compatible extended mapper.
% Supports QAM up to 4096-QAM.
%
% q = 0,1,2,4,6,8,10,12 bits per subcarrier.
% Original task4 conventions are retained for q <= 6.

bits = double(bits(:));
q = double(q(:));

assert(all(ismember(q,[0 1 2 4 6 8 10 12])));
assert(all(bits==0 | bits==1));

N = numel(q);
K = sum(q);

assert(K>0);
assert(numel(bits)==K*Nd);

offset = [0;cumsum(q)];

A = complex(zeros(N,Nd));

for k = 1:N

    m = q(k);

    if m==0
        continue;
    end

    idx = offset(k)+(1:m)' + (0:Nd-1)*K;

    B = reshape(bits(idx(:)),m,Nd);

    if m<=6

        A(k,:) = task4.map(B(:),m,Nd);

    else

        % Number of Gray-coded bits per Cartesian axis.
        h = m/2;

        L = 2^h;

        weights = 2.^(h-1:-1:0);

        gI = uint16(weights*B(1:h,:));
        gQ = uint16(weights*B(h+1:end,:));

        % Inverse Gray mapping.
        iI = gI;
        iQ = gQ;

        shift = 1;

        while shift<h

            iI = bitxor(iI,bitshift(iI,-shift));
            iQ = bitxor(iQ,bitshift(iQ,-shift));

            shift = 2*shift;

        end

        I = 2*double(iI)-(L-1);
        Q = 2*double(iQ)-(L-1);

        % Unit mean constellation energy.
        normalization = sqrt(2*(L^2-1)/3);

        A(k,:) = (I+1j*Q)/normalization;

    end

end
end