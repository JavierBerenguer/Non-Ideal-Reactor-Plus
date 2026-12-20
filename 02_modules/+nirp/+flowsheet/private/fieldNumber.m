function value=fieldNumber(field)
%FIELDNUMBER Read a numeric field and map an empty value to NaN.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    value=field.Value;
    if isempty(value)
        value=NaN;
    end
end
