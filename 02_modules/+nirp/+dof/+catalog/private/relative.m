function value=relative(a,b)
%RELATIVE Return the scaled difference between two catalogue values.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    value=abs(a-b)/max([abs(a) abs(b) 1e-12]);
end
