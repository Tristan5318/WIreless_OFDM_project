function [U,gain,Ahat]=equalize(Z,H,p,noise_var)
%EQUALIZE ZF or scalar LMMSE with gain-aware demapping.

assert(isequal(size(Z),size(H)));

valid=abs(H)>=p.min_gain;

W=zeros(size(H));

if strcmp(p.equalizer,'zf')

    W(valid)=1./H(valid);

else

    if isfinite(p.noise_var)
        noise_var=p.noise_var;
    end

    assert(isfinite(noise_var)&&noise_var>=0, ...
        'MMSE requires repeated training or explicit noise variance');

    W(valid)=conj(H(valid))./ ...
        (abs(H(valid)).^2+noise_var);

end

U=W.*Z;

gain=W.*H;

Ahat=zeros(size(U));

mask=abs(gain)>eps;

Ahat(mask)=U(mask)./gain(mask);

% Gain-aware scalar hard decisions generally coincide
% with ZF on non-erased carriers.

end
