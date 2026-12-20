function value=sumFields(values,names)
%SUMFIELDS Sum the named fields of a structure.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    value=sum(cellfun(@(name)values.(name),names));
end
