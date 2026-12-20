function value=changedValue(event)
%CHANGEDVALUE Read the new value carried by a dialog edit event.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    hasNewData=(isstruct(event)&&isfield(event,'NewData'))|| ...
        (~isstruct(event)&&isprop(event,'NewData'));
    if hasNewData
        value=event.NewData;
    else
        value=event.Value;
    end
end
