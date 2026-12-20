function writeProducerSpecs(block,specs)
%WRITEPRODUCERSPECS Store producer specifications on a flowsheet block.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================
    if isempty(fieldnames(specs))
        set_param(block,'Specifications','{}');
    else
        nirp.dof.writeSpecs(block,specs);
    end
end
