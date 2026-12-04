
function metrics = compute_spectral_efficiency(conf)
% COMPUTE_SPECTRAL_EFFICIENCY Calculate theoretical
% payload rate and spectral efficiency.
%
% Input:
%   conf    : System configuration
%
% Output:
%   metrics : Timing, overhead, bitrate and efficiency
%
% Efficiency is referred to nominal OFDM bandwidth.
% No channel assumptions or BER estimates are required.

    %% Configuration

    N = conf.ofdm.ncarrier;
    C = conf.ofdm.cplen;
    B = conf.ofdm.bandwidth;

    Nd = conf.ofdm.n_data_symbols;
    Nt = conf.ofdm.n_training_symbols;

    q = conf.modulation_order;

    Fs = conf.f_s;

    %% Timing

    T_useful = N / B;

    T_cp = C / B;

    T_block = T_useful + T_cp;

    % Full convolution used by generate_preamble

    Lp = conf.sc.nsyms * conf.sc.os_factor ...
       + numel(conf.sc.txpulse) - 1;

    T_preamble = Lp / Fs;

    T_payload = Nd * T_useful;

    T_data_cp = Nd * T_cp;

    T_training = Nt * T_block;

    T_frame = T_preamble ...
            + T_payload ...
            + T_data_cp ...
            + T_training;

    %% Include experimental silence padding

    pad_samples = round( ...
        conf.audio.pad_seconds * Fs);

    T_padding = 2 * pad_samples / Fs;

    T_transmission = T_frame + T_padding;

    %% Payload bits

    nbits = conf.nbits;

    %% Bit rates

    metrics.bitrate_ideal = q * B;

    metrics.bitrate_ofdm = N*q / T_block;

    metrics.bitrate_frame = nbits / T_frame;

    metrics.bitrate_with_padding = ...
        nbits / T_transmission;

    %% Spectral efficiency

    metrics.eta_ideal = q;

    metrics.eta_ofdm = ...
        metrics.bitrate_ofdm / B;

    metrics.eta_frame = ...
        metrics.bitrate_frame / B;

    metrics.eta_with_padding = ...
        metrics.bitrate_with_padding / B;

    %% Timing diagnostics

    metrics.T_useful = T_useful;
    metrics.T_cp = T_cp;
    metrics.T_block = T_block;

    metrics.T_preamble = T_preamble;
    metrics.T_payload = T_payload;
    metrics.T_data_cp = T_data_cp;
    metrics.T_training = T_training;

    metrics.T_frame = T_frame;
    metrics.T_padding = T_padding;

    metrics.T_transmission = T_transmission;

    %% Overhead fractions

    metrics.payload_fraction = ...
        T_payload / T_frame;

    metrics.cp_fraction = ...
        T_data_cp / T_frame;

    metrics.training_fraction = ...
        T_training / T_frame;

    metrics.preamble_fraction = ...
        T_preamble / T_frame;

    metrics.overhead_fraction = ...
        1 - metrics.payload_fraction;

    %% General diagnostics

    metrics.nbits = nbits;

    metrics.bandwidth = B;

    metrics.subcarrier_spacing = B/N;

end
