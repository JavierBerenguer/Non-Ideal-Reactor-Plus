function value=flowsheetDidNotConverge(results)
%FLOWSHEETDIDNOTCONVERGE Report a stored flowsheet convergence failure.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    value=isfield(results,'Flowsheet')&&isstruct(results.Flowsheet)&& ...
        isfield(results.Flowsheet,'notConverged')&& ...
        ~isempty(results.Flowsheet.notConverged);
end
