function value=option(context,name,default)
%OPTION Read an optional catalogue context field or its default.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    value=default;
    if isstruct(context)&&isfield(context,name)
        value=context.(name);
    end
end
