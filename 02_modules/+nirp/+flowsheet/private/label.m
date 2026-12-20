function value=label(names)
%LABEL Format connected block names for a dialog table.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    if isempty(names)
        value='<missing>';
    else
        value=char(strjoin(string(names),', '));
    end
end
