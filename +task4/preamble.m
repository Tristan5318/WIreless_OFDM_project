function v=preamble(p)
%PREAMBLE Original BPSK/RRC or shifted outer-band preamble.

v=generate_preamble(p.conf);
v=v(:);

if p.preamble_shift_hz>0

    t=(0:numel(v)-1).'/p.conf.f_s;

    v=v.*cos(2*pi*p.preamble_shift_hz*t);

end

end
