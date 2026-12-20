function styleDof(field,state,message)
%STYLEDOF Apply degree-of-freedom state styling to a dialog field.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    field.BackgroundColor=[1 1 1];
    field.FontColor=[0 0 0];
    field.FontAngle='normal';
    field.Tooltip=char(message);
    switch char(state)
        case 'specified'
            field.FontColor=[0.15 0.25 0.55];
        case 'calculated'
            field.BackgroundColor=[0.92 0.92 0.92];
            field.FontAngle='italic';
        case 'empty'
            field.BackgroundColor=[1 0.90 0.90];
        case 'external'
            field.BackgroundColor=[0.88 0.88 0.88];
        case 'conflict'
            field.BackgroundColor=[1 0.72 0.72];
    end
end
