function flag=ison(value)
%ISON Interpret a logical, numeric, or textual on value.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    if islogical(value)||isnumeric(value)
        flag=logical(value);
    else
        flag=strcmp(value,'on')||strcmp(value,'1');
    end
end
