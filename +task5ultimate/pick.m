function a = pick(P,name)

idx = find(arrayfun(@(p) ...
    string(p.name)==string(name),P),1);

assert(~isempty(idx), ...
    'Requested profile not found: %s',char(name));

a = P(idx);

end