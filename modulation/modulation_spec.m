function spec = modulation_spec(scheme)
% MODULATION_SPEC Return the constellation specification.

spec.name = upper(string(scheme));

switch spec.name

    case "BPSK"
        spec.points = [1; -1];
        spec.labels = [0; 1];

    case "QPSK"
        spec.points = [
            1 + 1j;
            -1 + 1j;
            1 - 1j;
            -1 - 1j
            ] / sqrt(2);

        spec.labels = [
            0 0;
            0 1;
            1 0;
            1 1
            ];

    otherwise
        error('Unsupported modulation scheme.');
end

spec.order = numel(spec.points);
spec.bits_per_symbol = size(spec.labels, 2);
spec.avg_energy = mean(abs(spec.points).^2);

end
