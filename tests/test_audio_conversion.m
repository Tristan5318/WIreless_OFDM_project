
clear;
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(root));

tol = 1e-10;

conf = default_config();

fs = conf.f_s;
fc = conf.f_c;


%% Test 1: Real baseband to cosine

t = (0:fs-1).' / fs;

s = ones(size(t));

x = upconvert(s, fc, fs);

expected = cos(2*pi*fc*t);

assert(isreal(x));
assert(isequal(size(x), size(s)));
assert(max(abs(x - expected)) < tol);

disp('PASS: In-phase upconversion');


%% Test 2: Imaginary baseband to negative sine

s = 1j * ones(size(t));

x = upconvert(s, fc, fs);

expected = -sin(2*pi*fc*t);

assert(max(abs(x - expected)) < tol);

disp('PASS: Quadrature upconversion');


%% Test 3: Exact mixer relationship

s = exp(1j*2*pi*350*t) ...
    + 0.5*exp(-1j*2*pi*500*t);

x = upconvert(s, fc, fs);

r = downconvert(x, fc, fs);

expected = s + conj(s).*exp(-1j*4*pi*fc*t);

assert(max(abs(r - expected)) < tol);

disp('PASS: Downconversion mixer relationship');


%% Test 4: Complete conversion with lowpass

cutoff = 0.75 * conf.ofdm.bandwidth;

r_filtered = ofdmlowpass(r, conf, cutoff);

% Exclude filter boundary transients
guard = round(0.1 * fs);

idx = (guard+1):(numel(s)-guard);

relative_error = norm(r_filtered(idx) - s(idx)) ...
                 / norm(s(idx));

fprintf('Relative reconstruction error: %.6f\n', ...
    relative_error);

assert(relative_error < 0.05, ...
    'Excessive reconstruction error after lowpass.');

disp('PASS: Upconversion and downconversion with lowpass');


%% Test 5: Variable sampling rates and lengths

for fs = [32000 48000 96000]

    fc = 6000;

    for L = [1 127 10000]

        s = ones(L, 1);

        x = upconvert(s, fc, fs);

        r = downconvert(x, fc, fs);

        assert(isequal(size(x), [L 1]));
        assert(isequal(size(r), [L 1]));

        assert(isreal(x));

    end

end

disp('PASS: Variable sampling rates and lengths');


%% Test 6: Invalid carrier frequency

rejected = false;

try
    upconvert(ones(100, 1), 25000, 48000);
catch
    rejected = true;
end

assert(rejected);

disp('PASS: Invalid carrier frequency rejected');


%% Test 7: Complex passband input

fs = conf.f_s;
fc = conf.f_c;

t = (0:4095).' / fs;

% Complex baseband signal

s = exp(1j*2*pi*350*t) ...
    + 0.5*exp(-1j*2*pi*500*t);

% Real passband signal

x_real = upconvert(s, fc, fs);

% Simulate a complex time-varying channel

h = exp(1j*2*pi*0.1*t);

x_complex = h .* x_real;

assert(~isreal(x_complex));

%% Downconversion

r = downconvert(x_complex, fc, fs);

expected = h .* ...
    (s + conj(s).*exp(-1j*4*pi*fc*t));

assert(max(abs(r - expected)) < tol);

assert(isequal(size(r), size(x_complex)));

assert(all(isfinite(r)));

disp('PASS: Complex passband downconversion');


disp('All audio conversion tests passed.');
