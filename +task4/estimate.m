function [H,noise_var,info]=estimate(Z,T,p)
%ESTIMATE Repeated-training LS and delay-domain denoising.

assert(isequal(size(Z),size(T)) && ...
    all(abs(T(:))>0));

H=sum(conj(T).*Z,2)./sum(abs(T).^2,2);

residual=Z-H.*T;

if size(T,2)>1

    noise_var=sum(abs(residual(:)).^2)/ ...
        (size(T,1)*(size(T,2)-1));

else

    % Noise variance is not identifiable from one training block.
    noise_var=NaN;

end

info.H_ls=H;

if strcmp(p.estimator,'delay_ls')

    h=ifft(H);

    mask=false(size(h));

    mask(mod(p.delay_window(1): ...
        p.delay_window(2),numel(h))+1)=true;

    h(~mask)=0;

    H=fft(h);

end

end
