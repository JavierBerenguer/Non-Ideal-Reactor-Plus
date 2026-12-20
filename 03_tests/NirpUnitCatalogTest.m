classdef NirpUnitCatalogTest < matlab.unittest.TestCase
    % NirpUnitCatalogTest verifies the public unit catalog contract.

    methods (Test)
        function catalogPreservesUnitsOrderAndFactors(testCase)
            expected = expectedCatalog() ;

            actual = readPublicCatalog(expected) ;

            testCase.verifyEqual(actual,expected) ;
        end

        function everyUnitRoundTripsThroughSI(testCase)
            expected = expectedCatalog() ;

            [actual,original] = roundTripCatalog(expected) ;

            testCase.verifyEqual(actual,original,'AbsTol',1e-12) ;
        end
    end
end

function catalog = expectedCatalog()
    degC = [char(176) 'C'] ;
    degF = [char(176) 'F'] ;
    catalog = struct() ;
    catalog.Time = entry({'h','min','s'},[3600 60 1]) ;
    catalog.TimeSquared = entry({'h^2','min^2','s^2'},[3600^2 60^2 1]) ;
    catalog.TimeInverse = entry({'1/h','1/min','1/s'},[1/3600 1/60 1]) ;
    catalog.Volume = entry({'L','cm^3','dm^3','mL','m^3'}, ...
        [1e-3 1e-6 1e-3 1e-6 1]) ;
    catalog.VolumetricFlow = entry( ...
        {'L/h','L/min','L/s','cm^3/s','mL/min','m^3/h','m^3/min','m^3/s'}, ...
        [1e-3/3600 1e-3/60 1e-3 1e-6 1e-6/60 1/3600 1/60 1]) ;
    catalog.MolarFlow = entry( ...
        {'gmole/s','kmol/h','kmol/min','kmol/s','mol/h','mol/min','mol/s','moles/s'}, ...
        [1 1e3/3600 1e3/60 1e3 1/3600 1/60 1 1]) ;
    catalog.Concentration = entry( ...
        {'kmol/m^3','mmol/L','mol/L','mol/m^3'},[1e3 1 1e3 1]) ;
    catalog.RawScalar = entry({'as entered'},1) ;
    catalog.k_1stOrder = entry({'1/h','1/min','1/s'},[1/3600 1/60 1]) ;
    catalog.k_2ndOrder = entry( ...
        {'L/(mol*min)','L/(mol*s)','cm^3/(mol*s)', ...
        'dm^3/(mol*min)','m^3/(mol*s)'}, ...
        [1e-3/60 1e-3 1e-6 1e-3/60 1]) ;
    catalog.Pressure = entry( ...
        {'Pa','atm','bar','kPa','mmHg','psi','torr'}, ...
        [1 101325 1e5 1e3 133.322 6894.76 133.322]) ;
    catalog.Temperature = entry({'K',degC,degF},[]) ;
    catalog.EnergyPerMol = entry( ...
        {'BTU/lbmol','J/mol','cal/mol','kJ/mol','kcal/mol'}, ...
        [2.326 1 4.184 1e3 4184]) ;
    catalog.Power = entry( ...
        {'BTU/h','J/s','W','cal/s','kJ/h','kW','kcal/h'}, ...
        [1055.05585262/3600 1 1 4.184 1e3/3600 1e3 4184/3600]) ;
    catalog.MolarHeatCapacity = entry( ...
        {'J/(mol*K)','cal/(mol*K)','kJ/(kmol*K)', ...
        'kJ/(mol*K)','kcal/(kmol*K)'}, ...
        [1 4.184 1 1e3 4.184]) ;
    catalog.HeatTransferCoefficient = entry( ...
        {'BTU/(h*ft^2*F)','W/(m^2*K)','kJ/(h*m^2*K)', ...
        'kW/(m^2*K)','kcal/(h*m^2*K)'}, ...
        [1055.05585262/3600/0.3048^2*9/5 1 1e3/3600 1e3 4184/3600]) ;
    catalog.MassFlow = entry({'g/min','g/s','kg/h','kg/s','t/h'}, ...
        [1e-3/60 1e-3 1/3600 1 1e3/3600]) ;
    catalog.Diffusivity = entry({'cm^2/s','ft^2/s','m^2/s','mm^2/s'}, ...
        [1e-4 0.0929 1 1e-6]) ;
    catalog.Density = entry({'g/L','g/cm^3','kg/L','kg/m^3'}, ...
        [1 1e3 1e3 1]) ;
    catalog.Viscosity = entry({'P','Pa*s','cP','mPa*s'}, ...
        [0.1 1 1e-3 1e-3]) ;
    catalog.Length = entry({'cm','ft','in','m','mm'}, ...
        [1e-2 0.3048 0.0254 1 1e-3]) ;
    catalog.Area = entry({'cm^2','ft^2','m^2','mm^2'}, ...
        [1e-4 0.0929 1 1e-6]) ;
end

function value = entry(units,factors)
    value = struct('units',{units},'factors',factors) ;
end

function catalog = readPublicCatalog(expected)
    catalog = struct() ;
    categories = fieldnames(expected) ;
    for i = 1:numel(categories)
        category = categories{i} ;
        units = UnitConverterHelper.getUnits(category) ;
        if strcmp(category,'Temperature')
            factors = [] ;
        else
            factors = cellfun( ...
                @(unit) UnitConverterHelper.factorToSI(category,unit),units) ;
        end
        catalog.(category) = entry(units,factors) ;
    end
end

function [actual,original] = roundTripCatalog(catalog)
    actual = [] ;
    original = [] ;
    categories = fieldnames(catalog) ;
    for i = 1:numel(categories)
        category = categories{i} ;
        units = catalog.(category).units ;
        for j = 1:numel(units)
            value = 12.3456789012345 ;
            siValue = UnitConverterHelper.convertToSI(category,value,units{j}) ;
            actual(end+1) = UnitConverterHelper.convertFromSI( ...
                category,siValue,units{j}) ; %#ok<AGROW>
            original(end+1) = value ; %#ok<AGROW>
        end
    end
end
