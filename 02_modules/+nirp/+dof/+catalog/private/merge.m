function value=merge(a,b)
%MERGE Copy the fields of the second structure into the first.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    value=a;
    names=fieldnames(b);
    for i=1:numel(names)
        value.(names{i})=b.(names{i});
    end
end
