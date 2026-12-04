function [r,rd] = evaluate(x,b,td,a,target)
%EVALUATE Decode a physical capture and compute metrics.
%
% Failed synchronization is explicitly accounted for.
% Unexpected implementation errors are not suppressed.

if nargin < 5
    target = 0.01;
end

b = b(:);

r = struct();

r.Received = false;

r.PayloadBits = numel(b);

r.BitErrors = NaN;

r.BER_percent = NaN;

r.EVM_percent = NaN;

r.SyncScore = NaN;

r.FrameStart = NaN;

r.Frame_s = a.T;

r.Eta = a.eta;

r.CorrectBitEta = 0;

r.Pass = false;

r.FailureReason = "";

rd = struct();

try

    switch a.kind

        case 'legacy'

            [bh,~,rd] = rxofdm(x(:),a.conf);

        case 'extended'

            [bh,rd] = task4.rx(x(:),a.p);

        otherwise

            error('task5:UnknownProfile', ...
                'Unknown receiver type.');

    end

catch ME

    expected = any(strcmp(ME.identifier,{ ...
        'frame_sync:NoDetection', ...
        'extract_frame:IncompleteFrame'}));

    if ~expected
        rethrow(ME);
    end

    r.FailureReason = string(ME.message);

    return;

end

%% BER

bh = bh(:);

assert(numel(bh)==numel(b), ...
    'Received payload length mismatch.');

assert(all(bh==0 | bh==1), ...
    'Invalid received bits.');

r.Received = true;

r.BitErrors = nnz(bh~=b);

r.BER_percent = 100*r.BitErrors/numel(b);

r.CorrectBitEta = a.eta*(1-r.BitErrors/numel(b));

r.Pass = r.BER_percent < 100*target;

%% EVM

A = td.A_data;

Ah = rd.A_hat;

assert(isequal(size(A),size(Ah)), ...
    'EVM matrix dimensions do not match.');

if strcmp(a.kind,'extended')

    active = a.p.q>0;

    A = A(active,:);

    Ah = Ah(active,:);

end

r.EVM_percent = 100*norm(A(:)-Ah(:))/norm(A(:));

%% Synchronization diagnostics

if isfield(rd,'sync_relative_peak')

    r.SyncScore = rd.sync_relative_peak;

end

if isfield(rd,'frame_start')

    r.FrameStart = rd.frame_start;

end

end
