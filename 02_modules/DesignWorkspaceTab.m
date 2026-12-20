classdef DesignWorkspaceTab < handle
% DesignWorkspaceTab - UI and state for reactor design and optimization.
% =========================================================================
% Javier Berenguer Sabater
% Created: December 20, 2026. Last update: December 20, 2026
% =========================================================================

    properties (Access = private)
        App
        DesignUI = struct()
        DesignState = struct()
    end

    methods
        function obj = DesignWorkspaceTab(app, parent)
            obj.App = app ;
            obj.DesignState = DesignWorkspaceHelper.defaultState() ;
            obj.DesignUI.TabGroup = uitabgroup(parent) ;
            obj.DW_createFitTab() ;
            obj.DW_createReactiveTab() ;
            obj.DW_createOptimizationTab() ;
            obj.DW_refreshAll() ;
        end

        function delete(obj)
            if isfield(obj.DesignUI, 'TabGroup') && ...
                    ~isempty(obj.DesignUI.TabGroup) && isvalid(obj.DesignUI.TabGroup)
                delete(obj.DesignUI.TabGroup) ;
            end
            obj.DesignUI = struct() ;
            obj.DesignState = struct() ;
            obj.App = [] ;
        end

        function DW_refreshFitConstraintTable(obj)
            table = obj.DW_getPrimaryFitConstraintTable() ;
            if isempty(table) || ~isvalid(table)
                return
            end
            if ~isstruct(table.UserData)
                return
            end
            obj.DW_seedFitConstraintDefaults() ;
            state = obj.DW_getFitConstraintState() ;
            defs = table.UserData.definitions ;
            family = obj.DesignUI.Fit.FamilyDropdown.Value ;
            relevant = obj.DW_relevantFitConstraintVariables(family) ;
            relevantRows = [] ;
            for i = 1:numel(defs)
                if any(strcmp(defs(i).key, relevant))
                    relevantRows(end + 1) = i ; %#ok<AGROW>
                else
                    state(i).use = false ;
                end
            end

            obj.DW_setFitConstraintState(state) ;
            obj.DW_renderFitConstraintTable(obj.DesignUI.Fit.VariableTable, defs, state, relevantRows, family, 'bounds') ;
            if isfield(obj.DesignUI.Fit, 'ScalarVariableTable')
                obj.DW_renderFitConstraintTable(obj.DesignUI.Fit.ScalarVariableTable, defs, state, relevantRows, family, 'scalar') ;
            end
        end

        function D = DW_buildSnapshot(obj)
            D = struct() ;
            D.fit = struct() ;
            D.fit.source = obj.DesignUI.Fit.SourceDropdown.Value ;
            D.fit.family = obj.DesignUI.Fit.FamilyDropdown.Value ;
            D.fit.boundary = obj.DesignUI.Fit.BoundaryDropdown.Value ;
            D.fit.fitConstraintState = obj.DW_captureFitConstraintState() ;
            D.fit.displayTimeUnit = obj.App.getControlValue(obj.App.getDisplayControl('DesignFit', 'time'), 's') ;
            D.fit.displayVolumeUnit = obj.App.getControlValue(obj.App.getDisplayControl('DesignFit', 'volume'), 'm^3') ;
            D.fit.searchSelection = obj.App.captureListboxSelection(obj.DesignUI.Fit.FamilySearchList) ;
            D.fit.result = obj.DesignState.fitResult ;

            D.reaction = struct() ;
            D.reaction.rtdSource = obj.DesignUI.Reactive.RTDSourceDropdown.Value ;
            D.reaction.rsName = obj.DesignUI.Reactive.RSNameField.Value ;
            D.reaction.streamName = obj.DesignUI.Reactive.StreamNameField.Value ;
            D.reaction.rs = obj.App.serializeValueObject(obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', [])) ;
            D.reaction.feedStream = obj.App.serializeValueObject(obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', [])) ;
            D.reaction.keyComponentIndex = obj.DesignUI.Reactive.KeyComponentDropdown.Value ;
            D.reaction.desiredProductIndex = obj.DesignUI.Reactive.DesiredProductDropdown.Value ;
            D.reaction.byproductIndex = obj.DesignUI.Reactive.ByproductDropdown.Value ;
            D.reaction.displayConcentrationUnit = obj.App.getControlValue(obj.App.getDisplayControl('DesignReactive', 'concentration'), 'mol/m^3') ;
            D.reaction.chartMetric = obj.App.getControlValue(obj.App.getDisplayControl('DesignReactive', 'metric'), 'Conversion') ;
            D.reaction.result = obj.App.getStructField(obj.DesignState.lastSolutions, 'reactiveResult', []) ;

            D.optimization = struct() ;
            D.optimization.rtdSource = obj.DesignUI.Optimization.RTDSourceDropdown.Value ;
            D.optimization.reactionMode = obj.DesignUI.Optimization.ReactionModeDropdown.Value ;
            D.optimization.objective = obj.DesignUI.Optimization.ObjectiveDropdown.Value ;
            D.optimization.keyReactant = obj.DesignUI.Optimization.KeyReactantDropdown.Value ;
            D.optimization.desiredProduct = obj.DesignUI.Optimization.DesiredProductDropdown.Value ;
            D.optimization.byproduct = obj.DesignUI.Optimization.ByproductDropdown.Value ;
            D.optimization.decisionTable = obj.DesignUI.Optimization.DecisionTable.Data ;
            D.optimization.constraintTable = obj.DesignUI.Optimization.ConstraintTable.Data ;
            D.optimization.displayConcentrationUnit = obj.App.getControlValue(obj.App.getDisplayControl('DesignOptimization', 'concentration'), 'mol/m^3') ;
            D.optimization.result = obj.App.getStructField(obj.DesignState.lastSolutions, 'optimizationResult', []) ;
        end

        function DW_applySnapshot(obj, snapshot)
            if isempty(snapshot) || ~isstruct(snapshot)
                return
            end

            fit = obj.App.getStructField(snapshot, 'fit', struct()) ;
            obj.App.setDropdownValueIfValid(obj.DesignUI.Fit.SourceDropdown, obj.App.getStructField(fit, 'source', obj.DesignUI.Fit.SourceDropdown.Value)) ;
            fitFamily = obj.DW_mapLegacyFitFamily(obj.App.getStructField(fit, 'family', obj.DesignUI.Fit.FamilyDropdown.Value)) ;
            obj.App.setDropdownValueIfValid(obj.DesignUI.Fit.FamilyDropdown, fitFamily) ;
            obj.App.setDropdownValueIfValid(obj.DesignUI.Fit.BoundaryDropdown, obj.App.getStructField(fit, 'boundary', obj.DesignUI.Fit.BoundaryDropdown.Value)) ;
            fitTimeControl = obj.App.getDisplayControl('DesignFit', 'time') ;
            obj.App.setDropdownValueIfValid(fitTimeControl, obj.App.getStructField(fit, 'displayTimeUnit', obj.App.getControlValue(fitTimeControl, 's'))) ;
            fitVolumeControl = obj.App.getDisplayControl('DesignFit', 'volume') ;
            obj.App.setDropdownValueIfValid(fitVolumeControl, obj.App.getStructField(fit, 'displayVolumeUnit', obj.App.getControlValue(fitVolumeControl, 'm^3'))) ;
            obj.DW_applyFitConstraintSnapshot(obj.App.getStructField(fit, 'fitConstraintState', []), ...
                obj.App.getStructField(fit, 'referenceTau', struct()), ...
                obj.App.getStructField(fit, 'totalVolume', struct())) ;
            obj.DesignState.fitResult = obj.DW_normalizeFitResultFamilies(obj.App.getStructField(fit, 'result', [])) ;
            obj.DesignUI.Fit.FamilySearchList.UserData = struct('pendingSelection', ...
                obj.App.getStructField(fit, 'searchSelection', [])) ;

            reaction = obj.App.getStructField(snapshot, 'reaction', struct()) ;
            obj.App.setDropdownValueIfValid(obj.DesignUI.Reactive.RTDSourceDropdown, obj.App.getStructField(reaction, 'rtdSource', obj.DesignUI.Reactive.RTDSourceDropdown.Value)) ;
            obj.DesignUI.Reactive.RSNameField.Value = obj.App.getStructField(reaction, 'rsName', obj.DesignUI.Reactive.RSNameField.Value) ;
            obj.DesignUI.Reactive.StreamNameField.Value = obj.App.getStructField(reaction, 'streamName', obj.DesignUI.Reactive.StreamNameField.Value) ;
            obj.DesignState.reactionSpec.rs = obj.App.deserializeValueObject(obj.App.getStructField(reaction, 'rs', []), 'ReactionSys') ;
            obj.DesignState.reactionSpec.feedStream = obj.App.deserializeValueObject(obj.App.getStructField(reaction, 'feedStream', []), 'Stream') ;
            obj.DesignState.reactionSpec.keyComponentIndex = obj.App.getStructField(reaction, 'keyComponentIndex', 1) ;
            obj.DesignState.reactionSpec.desiredProductIndex = obj.App.getStructField(reaction, 'desiredProductIndex', 2) ;
            obj.DesignState.reactionSpec.byproductIndex = obj.App.getStructField(reaction, 'byproductIndex', 3) ;
            reactiveConcControl = obj.App.getDisplayControl('DesignReactive', 'concentration') ;
            obj.App.setDropdownValueIfValid(reactiveConcControl, obj.App.getStructField(reaction, 'displayConcentrationUnit', obj.App.getControlValue(reactiveConcControl, 'mol/m^3'))) ;
            reactiveMetricControl = obj.App.getDisplayControl('DesignReactive', 'metric') ;
            obj.App.setDropdownValueIfValid(reactiveMetricControl, obj.App.getStructField(reaction, 'chartMetric', obj.App.getControlValue(reactiveMetricControl, 'Conversion'))) ;
            obj.DesignState.lastSolutions.reactiveResult = obj.App.getStructField(reaction, 'result', []) ;

            opt = obj.App.getStructField(snapshot, 'optimization', struct()) ;
            obj.App.setDropdownValueIfValid(obj.DesignUI.Optimization.RTDSourceDropdown, obj.App.getStructField(opt, 'rtdSource', obj.DesignUI.Optimization.RTDSourceDropdown.Value)) ;
            obj.App.setDropdownValueIfValid(obj.DesignUI.Optimization.ReactionModeDropdown, obj.App.getStructField(opt, 'reactionMode', obj.DesignUI.Optimization.ReactionModeDropdown.Value)) ;
            obj.App.setDropdownValueIfValid(obj.DesignUI.Optimization.ObjectiveDropdown, obj.App.getStructField(opt, 'objective', obj.DesignUI.Optimization.ObjectiveDropdown.Value)) ;
            optConcControl = obj.App.getDisplayControl('DesignOptimization', 'concentration') ;
            obj.App.setDropdownValueIfValid(optConcControl, obj.App.getStructField(opt, 'displayConcentrationUnit', obj.App.getControlValue(optConcControl, 'mol/m^3'))) ;
            obj.DW_resetOptimizationTables() ;
            obj.DW_applyOptimizationSelectorSnapshot(opt) ;
            obj.DW_applyOptimizationDecisionSnapshot(obj.App.getStructField(opt, 'decisionTable', [])) ;
            obj.DW_applyOptimizationConstraintSnapshot(obj.App.getStructField(opt, 'constraintTable', [])) ;
            if isfield(opt, 'rtdSource')
                obj.DesignState.lastSolutions.optimizationResult = obj.App.getStructField(opt, 'result', []) ;
            else
                obj.DesignState.lastSolutions.optimizationResult = [] ;
            end

            obj.DW_refreshChemicalSelectors() ;
            obj.DW_refreshAll() ;
        end

        function snapshot = DW_convertLegacyTemplateSnapshot(~, legacy)
            snapshot = struct() ;
            if isempty(legacy) || ~isstruct(legacy)
                return
            end
            snapshot.fit = struct('source', 'Tab 1 RTD', 'family', 'CSTR (dead volume)', ...
                'boundary', 'closed-closed', 'fitConstraintState', [], ...
                'displayTimeUnit', 's', 'displayVolumeUnit', 'm^3', ...
                'searchSelection', [], 'result', []) ;
        end

        function DW_refreshFit(obj)
            result = obj.DesignState.fitResult ;
            timeDD = obj.App.getDisplayControl('DesignFit', 'time') ;
            volumeDD = obj.App.getDisplayControl('DesignFit', 'volume') ;
            if isempty(result)
                obj.DW_showFitResultPresentation('single') ;
                obj.DesignUI.Fit.ParameterTable.Data = cell(0, 2) ;
                obj.DW_clearFitResultFields() ;
                obj.DesignUI.Fit.SummaryLabel.Text = 'Awaiting RTD fit.' ;
                obj.DesignUI.Fit.ParameterTable.ColumnName = {'Parameter', 'Value'} ;
                if ~isempty(obj.DesignUI.Fit.FamilySearchList) && isvalid(obj.DesignUI.Fit.FamilySearchList)
                    obj.clearMultiSelectListbox(obj.DesignUI.Fit.FamilySearchList) ;
                end
                cla(obj.DesignUI.Fit.CompareAxes) ;
                obj.DW_applyFitAxesLabels('Input vs fitted E(t)') ;
                return
            end
            resultMode = obj.App.getStructField(result, 'mode', 'single') ;
            if strcmp(resultMode, 'search')
                obj.DW_showFitResultPresentation('search') ;
                obj.DesignUI.Fit.SummaryLabel.Text = obj.buildFitSummaryTextWithUnits(result, timeDD) ;
                obj.DesignUI.Fit.ParameterTable.ColumnName = obj.DW_fitSearchColumnNames(timeDD) ;
                obj.DesignUI.Fit.ParameterTable.Data = obj.DW_buildFitSearchSummaryTable(result, timeDD) ;
                obj.DesignUI.Fit.ParameterTable.Tooltip = obj.buildTooltipFromColumns( ...
                    'Comparison across fitted families sorted by fit quality.', ...
                    obj.DesignUI.Fit.ParameterTable.ColumnName) ;
                obj.DW_applyFitAxesLabels('Input vs fitted E(t) by family') ;
                obj.DW_refreshFitSearchSelector(result) ;
                obj.DW_refreshFitSearchPlot(result) ;
                return
            end

            obj.DW_showFitResultPresentation('single') ;
            obj.DesignUI.Fit.SummaryLabel.Text = obj.buildFitSummaryTextWithUnits(result, timeDD) ;
            obj.DesignUI.Fit.ParameterTable.Data = cell(0, 2) ;
            obj.DW_populateFitResultFields(result, timeDD, volumeDD) ;
            if ~isempty(obj.DesignUI.Fit.FamilySearchList) && isvalid(obj.DesignUI.Fit.FamilySearchList)
                obj.clearMultiSelectListbox(obj.DesignUI.Fit.FamilySearchList) ;
                obj.DesignUI.Fit.FamilySearchList.UserData = struct('familyNames', {{}}, 'pendingSelection', []) ;
            end
            cla(obj.DesignUI.Fit.CompareAxes) ;
            inputT = obj.App.convertOutputVectorFromTime('time', result.inputRTD.t, timeDD) ;
            inputE = obj.App.convertOutputVectorFromTime('timeInverse', result.inputRTD.Et, timeDD) ;
            fittedT = obj.App.convertOutputVectorFromTime('time', result.fittedRTD.t, timeDD) ;
            fittedE = obj.App.convertOutputVectorFromTime('timeInverse', result.fittedRTD.Et, timeDD) ;
            plot(obj.DesignUI.Fit.CompareAxes, inputT, inputE, 'k-', 'LineWidth', 1.2) ; hold(obj.DesignUI.Fit.CompareAxes, 'on') ;
            plot(obj.DesignUI.Fit.CompareAxes, fittedT, fittedE, 'b--', 'LineWidth', 1.2) ; hold(obj.DesignUI.Fit.CompareAxes, 'off') ;
            legend(obj.DesignUI.Fit.CompareAxes, {'Input', 'Fitted'}, 'Location', 'best') ; grid(obj.DesignUI.Fit.CompareAxes, 'on') ;
            obj.DW_applyFitAxesLabels('Input vs fitted E(t)') ;
        end

        function DW_refreshReactive(obj)
            obj.DW_refreshChemicalSelectors() ;
            obj.DW_refreshReactiveContext() ;
            result = obj.App.getStructField(obj.DesignState.lastSolutions, 'reactiveResult', []) ;
            concDD = obj.App.getDisplayControl('DesignReactive', 'concentration') ;
            if isempty(result)
                obj.DesignUI.Reactive.ResultTable.Data = cell(0, 4) ;
                obj.DesignUI.Reactive.CoutTable.Data = cell(0, 6) ;
                obj.DesignUI.Reactive.CoutTable.ColumnName = obj.DW_buildReactiveCoutColumnNames(concDD) ;
                obj.DesignUI.Reactive.SummaryLabel.Text = obj.DW_getReactiveMetricFormulaText() ;
                cla(obj.DesignUI.Reactive.Axes) ;
                [~, titleText, yLabel] = obj.DW_getReactiveMetricSpec() ;
                title(obj.DesignUI.Reactive.Axes, titleText) ;
                ylabel(obj.DesignUI.Reactive.Axes, yLabel) ;
                grid(obj.DesignUI.Reactive.Axes, 'on') ;
                return
            end
            RS = obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', []) ;
            feedStream = obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', []) ;
            C0 = [] ;
            if ~isempty(feedStream) && isa(feedStream, 'Stream')
                C0 = feedStream.concentration(:)' ;
            end

            obj.DesignUI.Reactive.ResultTable.Data = obj.DW_buildReactiveSummaryTable(result) ;
            obj.DesignUI.Reactive.CoutTable.ColumnName = obj.DW_buildReactiveCoutColumnNames(concDD) ;
            obj.DesignUI.Reactive.CoutTable.Data = obj.DW_buildReactiveCoutTable(result, RS, C0, concDD) ;
            obj.DesignUI.Reactive.SummaryLabel.Text = obj.DW_getReactiveMetricFormulaText() ;
            obj.DW_refreshReactivePlot(result) ;
        end

        function DW_refreshOptimization(obj)
            obj.DW_refreshOptimizationContext() ;
            result = obj.App.getStructField(obj.DesignState.lastSolutions, 'optimizationResult', []) ;
            if isempty(result)
                obj.DesignUI.Optimization.ComparisonTable.Data = cell(0, 3) ;
                obj.DesignUI.Optimization.ModelTable.Data = cell(0, 9) ;
                obj.DesignUI.Optimization.ModelTable.ColumnName = obj.DW_buildOptimizationModelColumnNames() ;
                obj.DesignUI.Optimization.SummaryLabel.Text = 'Awaiting optimization.' ;
            else
                obj.DesignUI.Optimization.SummaryLabel.Text = result.summaryText ;
                obj.DesignUI.Optimization.ComparisonTable.Data = obj.DW_buildOptimizationComparisonTable(result) ;
                obj.DesignUI.Optimization.ModelTable.ColumnName = obj.DW_buildOptimizationModelColumnNames() ;
                obj.DesignUI.Optimization.ModelTable.Data = obj.DW_buildOptimizationModelTable(result) ;
            end
        end
    end

    methods (Access = private)
        function defs = DW_fitConstraintDefinitions(~)
            defs = struct( ...
                'key', {'N', 'Bo', 'bypassFraction', 'tau_pfr_active', 'tau_cstr_active', 'splitToPFR', 'referenceTau', 'totalVolume'}, ...
                'label', {'N', 'Bo', 'bypassFraction', 'tau_pfr_active', 'tau_cstr_active', 'splitToPFR', 'Ref. tau_total', 'Total volume'}, ...
                'category', {'dimensionless', 'dimensionless', 'fraction', 'time', 'time', 'fraction', 'time', 'volume'}, ...
                'mode', {'bounds', 'bounds', 'bounds', 'bounds', 'bounds', 'bounds', 'scalar', 'scalar'}) ;
        end

        function rowIndices = DW_fitConstraintRowsByMode(obj, mode)
            defs = obj.DW_fitConstraintDefinitions() ;
            rowIndices = find(strcmp({defs.mode}, char(string(mode)))) ;
        end

        function tables = DW_getFitConstraintTableHandles(obj)
            tables = {} ;
            fieldNames = {'VariableTable', 'ScalarVariableTable'} ;
            for i = 1:numel(fieldNames)
                if isfield(obj.DesignUI, 'Fit') && isfield(obj.DesignUI.Fit, fieldNames{i})
                    table = obj.DesignUI.Fit.(fieldNames{i}) ;
                    if ~isempty(table) && isvalid(table)
                        tables{end + 1} = table ; %#ok<AGROW>
                    end
                end
            end
        end

        function table = DW_getPrimaryFitConstraintTable(obj)
            table = [] ;
            tables = obj.DW_getFitConstraintTableHandles() ;
            if ~isempty(tables)
                table = tables{1} ;
            end
        end

        function state = DW_defaultFitConstraintState(obj)
            defs = obj.DW_fitConstraintDefinitions() ;
            state = repmat(struct( ...
                'variable', '', ...
                'use', false, ...
                'minSI', NaN, ...
                'maxSI', NaN, ...
                'manual', false, ...
                'defaultInitialized', false, ...
                'defaultValueSI', NaN), numel(defs), 1) ;
            for i = 1:numel(defs)
                state(i).variable = defs(i).key ;
            end
            state(obj.DW_findFitConstraintRow('N')).minSI = 1 ;
            state(obj.DW_findFitConstraintRow('N')).maxSI = 25 ;
            state(obj.DW_findFitConstraintRow('Bo')).minSI = 1e-5 ;
            state(obj.DW_findFitConstraintRow('Bo')).maxSI = 5 ;
            state(obj.DW_findFitConstraintRow('bypassFraction')).minSI = 0 ;
            state(obj.DW_findFitConstraintRow('bypassFraction')).maxSI = 0.95 ;
            state(obj.DW_findFitConstraintRow('splitToPFR')).minSI = 0 ;
            state(obj.DW_findFitConstraintRow('splitToPFR')).maxSI = 1 ;
        end

        function idx = DW_findFitConstraintRow(obj, key)
            defs = obj.DW_fitConstraintDefinitions() ;
            idx = find(strcmp({defs.key}, key), 1, 'first') ;
        end

        function relevant = DW_relevantFitConstraintVariables(~, family)
            relevant = {} ;
            switch char(string(family))
                case 'Tanks-in-Series'
                    relevant = {'N'} ;
                case 'Axial Dispersion'
                    relevant = {'Bo'} ;
                case {'CSTR (dead volume)', 'PFR (dead volume)'}
                    relevant = {'referenceTau', 'totalVolume'} ;
                case 'PFR + CSTR (series, dead volume)'
                    relevant = {'tau_pfr_active', 'tau_cstr_active', 'referenceTau', 'totalVolume'} ;
                case 'PFR + CSTR (parallel, dead volume)'
                    relevant = {'splitToPFR', 'tau_pfr_active', 'tau_cstr_active', 'referenceTau', 'totalVolume'} ;
                case 'CSTR + Bypass (dead volume)'
                    relevant = {'bypassFraction', 'referenceTau', 'totalVolume'} ;
            end
        end

        function DW_initializeFitConstraintTable(obj)
            tables = obj.DW_getFitConstraintTableHandles() ;
            if isempty(tables)
                return
            end
            defs = obj.DW_fitConstraintDefinitions() ;
            state = obj.DW_defaultFitConstraintState() ;
            for i = 1:numel(tables)
                table = tables{i} ;
                tableMode = 'bounds' ;
                if isfield(obj.DesignUI.Fit, 'ScalarVariableTable') && isequal(table, obj.DesignUI.Fit.ScalarVariableTable)
                    tableMode = 'scalar' ;
                end
                table.UserData = struct( ...
                    'definitions', defs, ...
                    'state', state, ...
                    'relevantRows', [], ...
                    'family', '', ...
                    'isRendering', false, ...
                    'suspendReferenceTauTracking', false, ...
                    'rowIndices', obj.DW_fitConstraintRowsByMode(tableMode), ...
                    'tableMode', tableMode) ;
            end
            obj.DW_refreshFitConstraintTable() ;
        end

        function state = DW_getFitConstraintState(obj)
            state = obj.DW_defaultFitConstraintState() ;
            table = obj.DW_getPrimaryFitConstraintTable() ;
            if isempty(table) || ~isvalid(table) || ~isstruct(table.UserData)
                return
            end
            if isfield(table.UserData, 'state') && ~isempty(table.UserData.state)
                state = table.UserData.state ;
            end
        end

        function DW_setFitConstraintState(obj, state)
            tables = obj.DW_getFitConstraintTableHandles() ;
            if isempty(tables)
                return
            end
            for i = 1:numel(tables)
                table = tables{i} ;
                userData = table.UserData ;
                if ~isstruct(userData)
                    userData = struct() ;
                end
                userData.state = state ;
                table.UserData = userData ;
            end
        end

        function valueDisplay = DW_convertFitConstraintToDisplay(obj, category, siValue)
            if isempty(siValue) || ~isscalar(siValue) || ~isfinite(siValue)
                valueDisplay = '' ;
                return
            end
            switch category
                case 'time'
                    valueDisplay = obj.App.convertOutputScalar('Time', siValue, obj.App.getDisplayControl('DesignFit', 'time')) ;
                case 'volume'
                    valueDisplay = obj.App.convertOutputScalar('Volume', siValue, obj.App.getDisplayControl('DesignFit', 'volume')) ;
                otherwise
                    valueDisplay = siValue ;
            end
        end

        function valueSI = DW_parseFitConstraintDisplayValue(obj, category, rawValue)
            valueSI = NaN ;
            if isempty(rawValue)
                return
            end
            if isstring(rawValue) || ischar(rawValue)
                txt = strtrim(char(string(rawValue))) ;
                if isempty(txt) || strcmpi(txt, 'n/a')
                    return
                end
                numericValue = str2double(txt) ;
            else
                numericValue = double(rawValue) ;
            end
            if ~isscalar(numericValue) || ~isfinite(numericValue)
                return
            end
            switch category
                case 'time'
                    valueSI = UnitConverterHelper.convertToSI('Time', numericValue, ...
                        obj.App.getControlValue(obj.App.getDisplayControl('DesignFit', 'time'), 's')) ;
                case 'volume'
                    valueSI = UnitConverterHelper.convertToSI('Volume', numericValue, ...
                        obj.App.getControlValue(obj.App.getDisplayControl('DesignFit', 'volume'), 'm^3')) ;
                otherwise
                    valueSI = numericValue ;
            end
        end

        function DW_seedFitConstraintDefaults(obj)
            state = obj.DW_getFitConstraintState() ;
            tauActive = NaN ;
            if ~isempty(obj.App.rtd) && isa(obj.App.rtd, 'RTD') && ~isempty(obj.App.rtd.tau) && isfinite(obj.App.rtd.tau) && obj.App.rtd.tau > 0
                tauActive = obj.App.rtd.tau ;
            end
            for key = {'tau_pfr_active', 'tau_cstr_active'}
                rowIdx = obj.DW_findFitConstraintRow(key{1}) ;
                if isempty(rowIdx)
                    continue
                end
                if ~isfinite(state(rowIdx).minSI) || state(rowIdx).minSI <= 0
                    state(rowIdx).minSI = 1e-6 ;
                end
                if isfinite(tauActive) && tauActive > 0 && (~isfinite(state(rowIdx).maxSI) || state(rowIdx).maxSI <= 0)
                    state(rowIdx).maxSI = tauActive ;
                end
            end
            obj.DW_setFitConstraintState(state) ;
        end

        function DW_renderFitConstraintTable(obj, table, defs, state, relevantRows, family, tableMode)
            if isempty(table) || ~isvalid(table)
                return
            end

            rowIndices = obj.DW_fitConstraintRowsByMode(tableMode) ;
            localRelevantRows = find(ismember(rowIndices, relevantRows)) ;
            switch tableMode
                case 'scalar'
                    data = cell(numel(rowIndices), 3) ;
                    for i = 1:numel(rowIndices)
                        rowIdx = rowIndices(i) ;
                        data{i, 1} = logical(state(rowIdx).use) ;
                        data{i, 2} = defs(rowIdx).label ;
                        data{i, 3} = obj.DW_convertFitConstraintToDisplay(defs(rowIdx).category, state(rowIdx).minSI) ;
                    end
                otherwise
                    data = cell(numel(rowIndices), 4) ;
                    for i = 1:numel(rowIndices)
                        rowIdx = rowIndices(i) ;
                        data{i, 1} = logical(state(rowIdx).use) ;
                        data{i, 2} = defs(rowIdx).label ;
                        data{i, 3} = obj.DW_convertFitConstraintToDisplay(defs(rowIdx).category, state(rowIdx).minSI) ;
                        data{i, 4} = obj.DW_convertFitConstraintToDisplay(defs(rowIdx).category, state(rowIdx).maxSI) ;
                    end
            end

            userData = table.UserData ;
            if ~isstruct(userData)
                userData = struct() ;
            end
            userData.definitions = defs ;
            userData.state = state ;
            userData.relevantRows = relevantRows ;
            userData.family = family ;
            userData.rowIndices = rowIndices ;
            userData.tableMode = tableMode ;
            userData.isRendering = true ;
            table.UserData = userData ;
            table.Data = data ;
            userData = table.UserData ;
            userData.isRendering = false ;
            table.UserData = userData ;
            obj.DW_applyFitConstraintTableStyles(table, localRelevantRows) ;
        end

        function DW_applyFitConstraintTableStyles(~, table, relevantRows)
            if isempty(table) || ~isvalid(table)
                return
            end
            try
                removeStyle(table) ;
            catch
            end
            inactiveRows = setdiff(1:size(table.Data, 1), relevantRows) ;
            if isempty(inactiveRows)
                return
            end
            try
                style = uistyle('BackgroundColor', [0.94 0.94 0.94], 'FontColor', [0.45 0.45 0.45]) ;
                addStyle(table, style, 'row', inactiveRows) ;
            catch
            end
        end

        function state = DW_captureFitConstraintState(obj)
            state = obj.DW_getFitConstraintState() ;
        end

        function DW_applyFitConstraintSnapshot(obj, storedState, legacyReferenceTau, legacyTotalVolume)
            state = obj.DW_defaultFitConstraintState() ;
            if isstruct(storedState) && ~isempty(storedState)
                defs = obj.DW_fitConstraintDefinitions() ;
                for i = 1:numel(state)
                    key = defs(i).key ;
                    idx = find(arrayfun(@(s) isfield(s, 'variable') && strcmp(s.variable, key), storedState), 1, 'first') ;
                    if isempty(idx)
                        continue
                    end
                    incoming = storedState(idx) ;
                    state(i).use = logical(obj.App.getStructField(incoming, 'use', state(i).use)) ;
                    state(i).minSI = obj.App.getStructField(incoming, 'minSI', state(i).minSI) ;
                    state(i).maxSI = obj.App.getStructField(incoming, 'maxSI', state(i).maxSI) ;
                    state(i).manual = logical(obj.App.getStructField(incoming, 'manual', state(i).manual)) ;
                    state(i).defaultInitialized = logical(obj.App.getStructField(incoming, 'defaultInitialized', state(i).defaultInitialized)) ;
                    state(i).defaultValueSI = obj.App.getStructField(incoming, 'defaultValueSI', state(i).defaultValueSI) ;
                end
            else
                refIdx = obj.DW_findFitConstraintRow('referenceTau') ;
                totalIdx = obj.DW_findFitConstraintRow('totalVolume') ;
                if isstruct(legacyReferenceTau) && isfield(legacyReferenceTau, 'value')
                    state(refIdx).minSI = obj.DW_parseLegacyConstraintField(legacyReferenceTau, 'Time') ;
                    state(refIdx).manual = true ;
                    state(refIdx).defaultInitialized = true ;
                end
                if isstruct(legacyTotalVolume) && isfield(legacyTotalVolume, 'value')
                    state(totalIdx).minSI = obj.DW_parseLegacyConstraintField(legacyTotalVolume, 'Volume') ;
                    state(totalIdx).manual = true ;
                end
            end
            obj.DW_setFitConstraintState(state) ;
            obj.DW_syncDefaultReferenceTau() ;
            obj.DW_refreshFitConstraintTable() ;
        end

        function valueSI = DW_parseLegacyConstraintField(~, state, category)
            valueSI = NaN ;
            if ~isstruct(state) || ~isfield(state, 'value')
                return
            end
            if isempty(state.value)
                return
            end
            if isfield(state, 'unit') && ~isempty(state.unit)
                valueSI = UnitConverterHelper.convertToSI(category, state.value, state.unit) ;
            else
                valueSI = state.value ;
            end
        end

        function dropdown = createDisplayChoiceControl(~, parentGrid, row, col, ...
                labelText, items, defaultValue, callbackFcn, dropdownWidth)
            if nargin < 9 || isempty(dropdownWidth)
                dropdownWidth = 110 ;
            end
            subGrid = uigridlayout(parentGrid, [1 2], ...
                'ColumnWidth', {'fit', dropdownWidth}, ...
                'Padding', [0 0 0 0], ...
                'ColumnSpacing', 4) ;
            subGrid.Layout.Row = row ;
            subGrid.Layout.Column = col ;

            labelArgs = {'Text', labelText, 'FontSize', 11} ;
            if contains(labelText, '<')
                labelArgs = [labelArgs, {'Interpreter', 'html'}] ;
            elseif contains(labelText, '$')
                labelArgs = [labelArgs, {'Interpreter', 'latex'}] ;
            end
            label = uilabel(subGrid, labelArgs{:}) ;
            dropdown = uidropdown(subGrid, ...
                'Items', items, ...
                'Value', defaultValue, ...
                'FontSize', 11, ...
                'Tooltip', sprintf('Choose the option used for %s.', ...
                    lower(strrep(labelText, ':', ''))), ...
                'ValueChangedFcn', callbackFcn) ;
            dropdown.Layout.Row = 1 ;
            dropdown.Layout.Column = 2 ;
            label.Tooltip = dropdown.Tooltip ;
        end

        function text = buildTooltipFromColumns(~, introText, columnNames)
            if isempty(columnNames)
                text = introText ;
                return
            end
            text = sprintf('%s Columns: %s.', introText, strjoin(columnNames, ', ')) ;
        end

        function text = buildFitSummaryTextWithUnits(obj, result, timeDropdown)
            rmseDisplay = obj.App.convertOutputFromTime('timeInverse', result.rmse, timeDropdown) ;
            rmseUnit = obj.App.timeInverseUnitName(timeDropdown) ;
            if isfield(result, 'mode') && strcmp(result.mode, 'search')
                nOk = numel(result.searchResults) ;
                nSkipped = sum(strcmp({result.searchEntries.status}, 'Skipped')) ;
                text = sprintf([ ...
                    'Search completed. Best family: %s. ' ...
                    'Evaluated = %d. Omitted = %d. ' ...
                    'Best RMSE = %.6g %s. Best score = %.6g'], ...
                    result.searchBestFamily, nOk, nSkipped, rmseDisplay, rmseUnit, result.score) ;
                return
            end
            text = sprintf([ ...
                '%s fitted. RMSE = %.6g %s. ' ...
                'Score = %.6g'], ...
                result.family, rmseDisplay, rmseUnit, result.score) ;
        end

        function [labelText, valueText] = DW_formatFitParameter(obj, fieldName, fieldValue, timeDropdown, volumeDropdown)
            timeUnit = obj.App.getControlValue(timeDropdown, 's') ;
            switch fieldName
                case {'tau', 'tau_nominal', 'tau_active', 'tau_total', 'tau_pfr', 'tau_cstr', 'tau_pfr_active', 'tau_cstr_active'}
                    labelText = sprintf('%s [%s]', fieldName, timeUnit) ;
                    valueDisplay = obj.App.convertOutputFromTime('time', fieldValue, timeDropdown) ;
                    valueText = sprintf('%.6g', valueDisplay) ;
                case {'N', 'Pe', 'activeFraction', 'deadFraction', 'bypassFraction', 'pfrFraction', 'cstrFraction', 'pfrResidenceFraction', 'cstrResidenceFraction', 'splitToPFR', 'splitToCSTR'}
                    labelText = sprintf('%s [-]', fieldName) ;
                    valueText = sprintf('%.6g', fieldValue) ;
                case 'Bo'
                    labelText = 'Bo [-]' ;
                    valueText = sprintf('%.6g', fieldValue) ;
                case {'V_total', 'V_active', 'V_dead'}
                    labelText = sprintf('%s [%s]', fieldName, obj.App.getControlValue(volumeDropdown, 'm^3')) ;
                    valueText = sprintf('%.6g', obj.App.convertOutputScalar('Volume', fieldValue, volumeDropdown)) ;
                otherwise
                    labelText = fieldName ;
                    if isnumeric(fieldValue) && isscalar(fieldValue)
                        valueText = sprintf('%.6g', fieldValue) ;
                    else
                        valueText = char(string(fieldValue)) ;
                    end
            end
        end

        function labelText = DW_fitParameterHtmlLabel(obj, fieldName, timeDropdown, volumeDropdown)
            timeUnitText = obj.App.getControlValue(timeDropdown, 's') ;
            volumeUnitText = obj.App.getControlValue(volumeDropdown, 'm^3') ;
            switch fieldName
                case 'tau'
                    labelText = sprintf('$\\tau$ [%s]:', timeUnitText) ;
                case 'tau_nominal'
                    labelText = sprintf('$\\tau_{\\mathrm{nominal}}$ [%s]:', timeUnitText) ;
                case 'tau_active'
                    labelText = sprintf('$\\tau_{\\mathrm{active}}$ [%s]:', timeUnitText) ;
                case 'tau_total'
                    labelText = sprintf('$\\tau_{\\mathrm{total}}$ [%s]:', timeUnitText) ;
                case 'tau_pfr'
                    labelText = sprintf('$\\tau_{\\mathrm{PFR}}$ [%s]:', timeUnitText) ;
                case 'tau_cstr'
                    labelText = sprintf('$\\tau_{\\mathrm{CSTR}}$ [%s]:', timeUnitText) ;
                case 'tau_pfr_active'
                    labelText = sprintf('$\\tau_{\\mathrm{PFR,active}}$ [%s]:', timeUnitText) ;
                case 'tau_cstr_active'
                    labelText = sprintf('$\\tau_{\\mathrm{CSTR,active}}$ [%s]:', timeUnitText) ;
                case 'N'
                    labelText = '$N$ [-]:' ;
                case 'Bo'
                    labelText = '$Bo$ [-]:' ;
                case 'Pe'
                    labelText = '$Pe$ [-]:' ;
                case 'splitToPFR'
                    labelText = '$\phi_{\mathrm{PFR}}$ [-]:' ;
                case 'splitToCSTR'
                    labelText = '$\phi_{\mathrm{CSTR}}$ [-]:' ;
                case 'bypassFraction'
                    labelText = '$\beta_{\mathrm{bypass}}$ [-]:' ;
                case 'deadFraction'
                    labelText = '$\phi_{\mathrm{dead}}$ [-]:' ;
                case 'V_total'
                    labelText = sprintf('$V_{\\mathrm{total}}$ [%s]:', volumeUnitText) ;
                case 'V_active'
                    labelText = sprintf('$V_{\\mathrm{active}}$ [%s]:', volumeUnitText) ;
                case 'V_dead'
                    labelText = sprintf('$V_{\\mathrm{dead}}$ [%s]:', volumeUnitText) ;
                case 'deadVolumeNote'
                    labelText = 'Note:' ;
                otherwise
                    labelText = sprintf('%s:', fieldName) ;
            end
        end

        function tooltipText = DW_fitParameterTooltip(~, fieldName)
            switch fieldName
                case 'tau'
                    tooltipText = 'Mean residence time of the fitted equivalent RTD.' ;
                case 'tau_nominal'
                    tooltipText = 'Nominal residence time reported by the fitted family before any dead-volume interpretation.' ;
                case 'tau_active'
                    tooltipText = 'Residence time associated with the active volume that effectively exchanges tracer.' ;
                case 'tau_total'
                    tooltipText = 'Total space time V/Q. It can come from Total volume and Qv, or from Ref. tau_total as fallback.' ;
                case 'tau_pfr'
                    tooltipText = 'Residence-time contribution assigned to the plug-flow segment of the fitted family.' ;
                case 'tau_cstr'
                    tooltipText = 'Residence-time contribution assigned to the perfectly mixed segment of the fitted family.' ;
                case 'tau_pfr_active'
                    tooltipText = 'Active residence time of the PFR branch or PFR segment inside the fitted family.' ;
                case 'tau_cstr_active'
                    tooltipText = 'Active residence time of the CSTR branch or CSTR segment inside the fitted family.' ;
                case 'N'
                    tooltipText = 'Equivalent number of tanks in series. Larger N means behavior closer to plug flow.' ;
                case 'Bo'
                    tooltipText = 'Axial dispersion number. Smaller Bo indicates weaker axial mixing and behavior closer to plug flow.' ;
                case 'Pe'
                    tooltipText = 'Peclet number, equal to 1/Bo in this model. Larger Pe means weaker axial dispersion.' ;
                case 'splitToPFR'
                    tooltipText = 'Fraction of the inlet flow that is routed to the PFR branch in the parallel PFR + CSTR family.' ;
                case 'splitToCSTR'
                    tooltipText = 'Fraction of the inlet flow that is routed to the CSTR branch in the parallel PFR + CSTR family.' ;
                case 'bypassFraction'
                    tooltipText = 'Fraction of the feed that bypasses the active reactor volume and leaves almost immediately.' ;
                case 'deadFraction'
                    tooltipText = 'Fraction of total reactor volume that is interpreted as dead or hydraulically inactive volume.' ;
                case 'V_total'
                    tooltipText = 'Total reactor volume provided by the user for dead-volume interpretation.' ;
                case 'V_active'
                    tooltipText = 'Effective active volume computed from the fitted active residence time and the total-volume interpretation.' ;
                case 'V_dead'
                    tooltipText = 'Estimated dead volume, computed as the inactive fraction of the total reactor volume.' ;
                case 'deadVolumeNote'
                    tooltipText = 'Consistency note for the dead-volume interpretation, shown when total and active times are incompatible.' ;
                otherwise
                    tooltipText = sprintf('Fitted value of %s for the selected hydrodynamic family.', fieldName) ;
            end
        end

        function text = DW_formatFitDisplayNumber(~, value)
            if isempty(value) || any(~isfinite(value))
                text = '-' ;
            else
                text = sprintf('%.6g', value) ;
            end
        end

        function DW_createFitResultFields(obj)
            panel = obj.DesignUI.Fit.ParameterFieldsPanel ;
            fieldGrid = uigridlayout(panel, [1 3], ...
                'RowHeight', {'1x'}, ...
                'ColumnWidth', {'1x', '1x', 220}, ...
                'Padding', [0 0 0 0], ...
                'RowSpacing', 0, ...
                'ColumnSpacing', 10) ;
            obj.DesignUI.Fit.ParameterFieldsGrid = fieldGrid ;

            tauPanel = uipanel(fieldGrid, 'Title', 'Residence Times', 'FontWeight', 'bold') ;
            tauPanel.Layout.Row = 1 ;
            tauPanel.Layout.Column = 1 ;
            obj.DesignUI.Fit.TauPanel = tauPanel ;
            tauGrid = uigridlayout(tauPanel, [7 2], ...
                'RowHeight', repmat({'fit'}, 1, 7), ...
                'ColumnWidth', {160, '1x'}, ...
                'Padding', [6 6 6 6], ...
                'RowSpacing', 4, ...
                'ColumnSpacing', 8) ;
            obj.DesignUI.Fit.TauFieldLabels = gobjects(7, 1) ;
            obj.DesignUI.Fit.TauFieldValues = gobjects(7, 1) ;
            for i = 1:7
                nameLabel = uilabel(tauGrid, 'Text', '', 'FontWeight', 'bold', 'Visible', 'off', ...
                    'Interpreter', 'latex') ;
                nameLabel.Layout.Row = i ;
                nameLabel.Layout.Column = 1 ;
                valueLabel = uilabel(tauGrid, 'Text', '', 'Visible', 'off', 'WordWrap', 'on') ;
                valueLabel.Layout.Row = i ;
                valueLabel.Layout.Column = 2 ;
                obj.DesignUI.Fit.TauFieldLabels(i) = nameLabel ;
                obj.DesignUI.Fit.TauFieldValues(i) = valueLabel ;
            end

            deadPanel = uipanel(fieldGrid, 'Title', 'Dead Volume', 'FontWeight', 'bold') ;
            deadPanel.Layout.Row = 1 ;
            deadPanel.Layout.Column = 2 ;
            obj.DesignUI.Fit.DeadPanel = deadPanel ;
            deadGrid = uigridlayout(deadPanel, [5 2], ...
                'RowHeight', repmat({'fit'}, 1, 5), ...
                'ColumnWidth', {145, '1x'}, ...
                'Padding', [6 6 6 6], ...
                'RowSpacing', 4, ...
                'ColumnSpacing', 8) ;
            obj.DesignUI.Fit.DeadFieldLabels = gobjects(5, 1) ;
            obj.DesignUI.Fit.DeadFieldValues = gobjects(5, 1) ;
            for i = 1:5
                nameLabel = uilabel(deadGrid, 'Text', '', 'FontWeight', 'bold', 'Visible', 'off', ...
                    'Interpreter', 'latex') ;
                nameLabel.Layout.Row = i ;
                nameLabel.Layout.Column = 1 ;
                valueLabel = uilabel(deadGrid, 'Text', '', 'Visible', 'off', 'WordWrap', 'on') ;
                valueLabel.Layout.Row = i ;
                valueLabel.Layout.Column = 2 ;
                obj.DesignUI.Fit.DeadFieldLabels(i) = nameLabel ;
                obj.DesignUI.Fit.DeadFieldValues(i) = valueLabel ;
            end

            miscPanel = uipanel(fieldGrid, 'Title', 'Family Parameters', 'FontWeight', 'bold') ;
            miscPanel.Layout.Row = 1 ;
            miscPanel.Layout.Column = 3 ;
            obj.DesignUI.Fit.MiscPanel = miscPanel ;
            miscGrid = uigridlayout(miscPanel, [8 2], ...
                'RowHeight', repmat({'fit'}, 1, 8), ...
                'ColumnWidth', {150, '1x'}, ...
                'Padding', [6 6 6 6], ...
                'RowSpacing', 4, ...
                'ColumnSpacing', 8) ;
            obj.DesignUI.Fit.MiscFieldLabels = gobjects(8, 1) ;
            obj.DesignUI.Fit.MiscFieldValues = gobjects(8, 1) ;
            for i = 1:8
                nameLabel = uilabel(miscGrid, 'Text', '', 'FontWeight', 'bold', 'Visible', 'off', ...
                    'Interpreter', 'latex') ;
                nameLabel.Layout.Row = i ;
                nameLabel.Layout.Column = 1 ;
                valueLabel = uilabel(miscGrid, 'Text', '', 'Visible', 'off', 'WordWrap', 'on') ;
                valueLabel.Layout.Row = i ;
                valueLabel.Layout.Column = 2 ;
                obj.DesignUI.Fit.MiscFieldLabels(i) = nameLabel ;
                obj.DesignUI.Fit.MiscFieldValues(i) = valueLabel ;
            end
        end

        function entries = DW_collectFitParameterEntries(obj, result, timeDropdown, volumeDropdown)
            params = obj.App.getStructField(result, 'parameters', struct()) ;
            if isempty(params)
                entries = struct('fieldName', {}, 'label', {}, 'value', {}) ;
                return
            end

            hiddenFields = {'pfrResidenceFraction', 'cstrResidenceFraction', 'activeFraction'} ;
            orderedFields = {'tau', 'tau_active', 'tau_total', 'tau_pfr', 'tau_cstr', ...
                'tau_pfr_active', 'tau_cstr_active', 'N', 'Bo', 'Pe', 'splitToPFR', ...
                'splitToCSTR', 'bypassFraction', 'deadFraction', 'V_total', 'V_active', ...
                'V_dead', 'deadVolumeNote'} ;
            availableFields = fieldnames(params) ;
            orderedVisible = orderedFields(ismember(orderedFields, availableFields)) ;
            remainingFields = setdiff(availableFields(:)', [orderedFields, hiddenFields], 'stable') ;
            fields = [orderedVisible, remainingFields] ;
            fields = fields(~ismember(fields, hiddenFields)) ;

            entries = repmat(struct('fieldName', '', 'label', '', 'value', ''), 1, numel(fields)) ;
            for i = 1:numel(fields)
                fieldName = fields{i} ;
                fieldValue = params.(fieldName) ;
                [labelText, valueText] = obj.DW_formatFitParameter(fieldName, fieldValue, timeDropdown, volumeDropdown) ;
                entries(i).fieldName = fieldName ;
                entries(i).label = labelText ;
                entries(i).value = valueText ;
            end
        end

        function DW_clearFitResultFields(obj)
            if ~isfield(obj.DesignUI.Fit, 'TauFieldLabels')
                return
            end
            for i = 1:numel(obj.DesignUI.Fit.TauFieldLabels)
                if isvalid(obj.DesignUI.Fit.TauFieldLabels(i))
                    obj.DesignUI.Fit.TauFieldLabels(i).Text = '' ;
                    obj.DesignUI.Fit.TauFieldLabels(i).Visible = 'off' ;
                    obj.DesignUI.Fit.TauFieldLabels(i).Tooltip = '' ;
                end
                if isvalid(obj.DesignUI.Fit.TauFieldValues(i))
                    obj.DesignUI.Fit.TauFieldValues(i).Text = '' ;
                    obj.DesignUI.Fit.TauFieldValues(i).Visible = 'off' ;
                    obj.DesignUI.Fit.TauFieldValues(i).Tooltip = '' ;
                end
            end
            for i = 1:numel(obj.DesignUI.Fit.DeadFieldLabels)
                if isvalid(obj.DesignUI.Fit.DeadFieldLabels(i))
                    obj.DesignUI.Fit.DeadFieldLabels(i).Text = '' ;
                    obj.DesignUI.Fit.DeadFieldLabels(i).Visible = 'off' ;
                    obj.DesignUI.Fit.DeadFieldLabels(i).Tooltip = '' ;
                end
                if isvalid(obj.DesignUI.Fit.DeadFieldValues(i))
                    obj.DesignUI.Fit.DeadFieldValues(i).Text = '' ;
                    obj.DesignUI.Fit.DeadFieldValues(i).Visible = 'off' ;
                    obj.DesignUI.Fit.DeadFieldValues(i).Tooltip = '' ;
                end
            end
            for i = 1:numel(obj.DesignUI.Fit.MiscFieldLabels)
                if isvalid(obj.DesignUI.Fit.MiscFieldLabels(i))
                    obj.DesignUI.Fit.MiscFieldLabels(i).Text = '' ;
                    obj.DesignUI.Fit.MiscFieldLabels(i).Visible = 'off' ;
                    obj.DesignUI.Fit.MiscFieldLabels(i).Tooltip = '' ;
                end
                if isvalid(obj.DesignUI.Fit.MiscFieldValues(i))
                    obj.DesignUI.Fit.MiscFieldValues(i).Text = '' ;
                    obj.DesignUI.Fit.MiscFieldValues(i).Visible = 'off' ;
                    obj.DesignUI.Fit.MiscFieldValues(i).Tooltip = '' ;
                end
            end
            if isfield(obj.DesignUI.Fit, 'TauPanel') && isvalid(obj.DesignUI.Fit.TauPanel)
                obj.DesignUI.Fit.TauPanel.Visible = 'on' ;
            end
            if isfield(obj.DesignUI.Fit, 'DeadPanel') && isvalid(obj.DesignUI.Fit.DeadPanel)
                obj.DesignUI.Fit.DeadPanel.Visible = 'off' ;
            end
            if isfield(obj.DesignUI.Fit, 'MiscPanel') && isvalid(obj.DesignUI.Fit.MiscPanel)
                obj.DesignUI.Fit.MiscPanel.Visible = 'off' ;
            end
            if isfield(obj.DesignUI.Fit, 'ParameterFieldsGrid') && isvalid(obj.DesignUI.Fit.ParameterFieldsGrid)
                obj.DesignUI.Fit.ParameterFieldsGrid.ColumnWidth = {'1x', 0, 0} ;
            end
        end

        function DW_populateFitResultFields(obj, result, timeDropdown, volumeDropdown)
            entries = obj.DW_collectFitParameterEntries(result, timeDropdown, volumeDropdown) ;
            tauFields = {'tau', 'tau_nominal', 'tau_active', 'tau_total', 'tau_pfr', 'tau_cstr', 'tau_pfr_active', 'tau_cstr_active'} ;
            deadFields = {'deadFraction', 'V_total', 'V_active', 'V_dead', 'deadVolumeNote'} ;
            tauEntries = entries(ismember({entries.fieldName}, tauFields)) ;
            deadEntries = entries(ismember({entries.fieldName}, deadFields)) ;
            miscEntries = entries(~ismember({entries.fieldName}, [tauFields, deadFields])) ;

            obj.DW_clearFitResultFields() ;
            maxRows = min(numel(tauEntries), numel(obj.DesignUI.Fit.TauFieldLabels)) ;
            for i = 1:maxRows
                obj.DesignUI.Fit.TauFieldLabels(i).Text = obj.DW_fitParameterHtmlLabel(tauEntries(i).fieldName, timeDropdown, volumeDropdown) ;
                obj.DesignUI.Fit.TauFieldLabels(i).Visible = 'on' ;
                tooltipText = obj.DW_fitParameterTooltip(tauEntries(i).fieldName) ;
                obj.DesignUI.Fit.TauFieldLabels(i).Tooltip = tooltipText ;
                obj.DesignUI.Fit.TauFieldValues(i).Text = tauEntries(i).value ;
                obj.DesignUI.Fit.TauFieldValues(i).Visible = 'on' ;
                obj.DesignUI.Fit.TauFieldValues(i).Tooltip = tooltipText ;
            end
            if isfield(obj.DesignUI.Fit, 'TauPanel') && isvalid(obj.DesignUI.Fit.TauPanel)
                obj.DesignUI.Fit.TauPanel.Visible = obj.ternary(~isempty(tauEntries), 'on', 'off') ;
            end

            maxRows = min(numel(deadEntries), numel(obj.DesignUI.Fit.DeadFieldLabels)) ;
            for i = 1:maxRows
                obj.DesignUI.Fit.DeadFieldLabels(i).Text = obj.DW_fitParameterHtmlLabel(deadEntries(i).fieldName, timeDropdown, volumeDropdown) ;
                obj.DesignUI.Fit.DeadFieldLabels(i).Visible = 'on' ;
                tooltipText = obj.DW_fitParameterTooltip(deadEntries(i).fieldName) ;
                obj.DesignUI.Fit.DeadFieldLabels(i).Tooltip = tooltipText ;
                obj.DesignUI.Fit.DeadFieldValues(i).Text = deadEntries(i).value ;
                obj.DesignUI.Fit.DeadFieldValues(i).Visible = 'on' ;
                obj.DesignUI.Fit.DeadFieldValues(i).Tooltip = tooltipText ;
            end
            if isfield(obj.DesignUI.Fit, 'DeadPanel') && isvalid(obj.DesignUI.Fit.DeadPanel)
                obj.DesignUI.Fit.DeadPanel.Visible = obj.ternary(~isempty(deadEntries), 'on', 'off') ;
            end

            maxRows = min(numel(miscEntries), numel(obj.DesignUI.Fit.MiscFieldLabels)) ;
            for i = 1:maxRows
                obj.DesignUI.Fit.MiscFieldLabels(i).Text = obj.DW_fitParameterHtmlLabel(miscEntries(i).fieldName, timeDropdown, volumeDropdown) ;
                obj.DesignUI.Fit.MiscFieldLabels(i).Visible = 'on' ;
                tooltipText = obj.DW_fitParameterTooltip(miscEntries(i).fieldName) ;
                obj.DesignUI.Fit.MiscFieldLabels(i).Tooltip = tooltipText ;
                obj.DesignUI.Fit.MiscFieldValues(i).Text = miscEntries(i).value ;
                obj.DesignUI.Fit.MiscFieldValues(i).Visible = 'on' ;
                obj.DesignUI.Fit.MiscFieldValues(i).Tooltip = tooltipText ;
            end
            if isfield(obj.DesignUI.Fit, 'MiscPanel') && isvalid(obj.DesignUI.Fit.MiscPanel)
                obj.DesignUI.Fit.MiscPanel.Visible = obj.ternary(~isempty(miscEntries), 'on', 'off') ;
            end
            if isfield(obj.DesignUI.Fit, 'ParameterFieldsGrid') && isvalid(obj.DesignUI.Fit.ParameterFieldsGrid)
                obj.DesignUI.Fit.ParameterFieldsGrid.ColumnWidth = { ...
                    obj.ternary(~isempty(tauEntries), '1x', 0), ...
                    obj.ternary(~isempty(deadEntries), '1x', 0), ...
                    obj.ternary(~isempty(miscEntries), 220, 0)} ;
            end
        end

        function DW_showFitResultPresentation(obj, modeName)
            showSearchTable = strcmp(modeName, 'search') ;
            if isfield(obj.DesignUI.Fit, 'ParameterTable') && isvalid(obj.DesignUI.Fit.ParameterTable)
                obj.DesignUI.Fit.ParameterTable.Visible = obj.ternary(showSearchTable, 'on', 'off') ;
            end
            if isfield(obj.DesignUI.Fit, 'ParameterFieldsPanel') && isvalid(obj.DesignUI.Fit.ParameterFieldsPanel)
                obj.DesignUI.Fit.ParameterFieldsPanel.Visible = obj.ternary(showSearchTable, 'off', 'on') ;
            end
        end

        function tableData = DW_buildFitSearchSummaryTable(obj, result, timeDropdown)
            entries = obj.App.getStructField(result, 'searchEntries', struct([])) ;
            tableData = cell(numel(entries), 3) ;
            for i = 1:numel(entries)
                tableData{i, 1} = entries(i).displayName ;
                rmseDisplay = obj.App.convertOutputFromTime('timeInverse', entries(i).rmse, timeDropdown) ;
                tableData{i, 2} = obj.DW_formatFitDisplayNumber(rmseDisplay) ;
                tableData{i, 3} = obj.DW_formatFitDisplayNumber(entries(i).score) ;
            end
        end

        function names = DW_fitSearchColumnNames(obj, timeDropdown)
            names = {'Family', sprintf('RMSE [%s]', obj.App.timeInverseUnitName(timeDropdown)), 'Score [-]'} ;
        end

        function DW_applyFitAxesLabels(obj, titleText)
            timeDD = obj.App.getDisplayControl('DesignFit', 'time') ;
            title(obj.DesignUI.Fit.CompareAxes, titleText) ;
            xlabel(obj.DesignUI.Fit.CompareAxes, obj.App.axisLabelWithUnit('t', timeDD)) ;
            ylabel(obj.DesignUI.Fit.CompareAxes, obj.App.axisLabelWithUnitName('E(t)', obj.App.timeInverseUnitName(timeDD))) ;
        end

        function tableData = DW_buildReactiveSummaryTable(obj, result)
            metrics = obj.App.getStructField(result, 'metrics', struct()) ;
            tableData = { ...
                'Ideal CSTR', obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'cstr', struct()), 'conversion', NaN)), ...
                obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'cstr', struct()), 'selectivity', NaN)), ...
                obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'cstr', struct()), 'yield', NaN)) ; ...
                'Segregation', obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'segregation', struct()), 'conversion', NaN)), ...
                obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'segregation', struct()), 'selectivity', NaN)), ...
                obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'segregation', struct()), 'yield', NaN)) ; ...
                'Max Mixedness', obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'maxMixedness', struct()), 'conversion', NaN)), ...
                obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'maxMixedness', struct()), 'selectivity', NaN)), ...
                obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'maxMixedness', struct()), 'yield', NaN)) ; ...
                'Ideal PFR', obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'pfr', struct()), 'conversion', NaN)), ...
                obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'pfr', struct()), 'selectivity', NaN)), ...
                obj.DW_formatFitDisplayNumber(obj.App.getStructField(obj.App.getStructField(metrics, 'pfr', struct()), 'yield', NaN))} ;
        end

        function tableData = DW_buildReactiveCoutTable(obj, result, RS, C0, concDropdown)
            if isempty(RS) || isempty(C0)
                tableData = obj.App.getStructField(result, 'coutTable', cell(0, 6)) ;
                return
            end

            nComp = numel(C0) ;
            rowLabels = cell(1, nComp) ;
            for i = 1:nComp
                rowLabels{i} = obj.getComponentLabel(RS, i) ;
            end
            seriesData = [C0(:), result.segregation.C_exit(:), result.maxMixedness.C_exit(:), ...
                result.cstr.C_out(:), result.pfr.C_out(:)] ;
            concDisplay = reshape(obj.App.convertOutputConcentration(seriesData(:)', concDropdown), size(seriesData)) ;
            tableData = cell(nComp, 6) ;
            for i = 1:nComp
                tableData{i, 1} = rowLabels{i} ;
                for j = 1:5
                    tableData{i, j + 1} = obj.DW_formatFitDisplayNumber(concDisplay(i, j)) ;
                end
            end
        end

        function [metricName, titleText, yLabel] = DW_getReactiveMetricSpec(obj)
            metricDropdown = obj.App.getDisplayControl('DesignReactive', 'metric') ;
            metricName = obj.App.getControlValue(metricDropdown, 'Conversion') ;
            switch char(string(metricName))
                case 'Selectivity'
                    titleText = 'Selectivity comparison' ;
                    yLabel = 'Selectivity (-)' ;
                case 'Yield'
                    titleText = 'Yield comparison' ;
                    yLabel = 'Yield (-)' ;
                otherwise
                    metricName = 'Conversion' ;
                    titleText = 'Conversion comparison' ;
                    yLabel = 'Conversion X (-)' ;
            end
        end

        function values = DW_getReactiveMetricValues(obj, result, metricName)
            metrics = obj.App.getStructField(result, 'metrics', struct()) ;
            switch char(string(metricName))
                case 'Selectivity'
                    fieldName = 'selectivity' ;
                case 'Yield'
                    fieldName = 'yield' ;
                otherwise
                    fieldName = 'conversion' ;
            end
            values = [ ...
                obj.App.getStructField(obj.App.getStructField(metrics, 'cstr', struct()), fieldName, NaN), ...
                obj.App.getStructField(obj.App.getStructField(metrics, 'segregation', struct()), fieldName, NaN), ...
                obj.App.getStructField(obj.App.getStructField(metrics, 'maxMixedness', struct()), fieldName, NaN), ...
                obj.App.getStructField(obj.App.getStructField(metrics, 'pfr', struct()), fieldName, NaN)] ;
        end

        function DW_refreshReactivePlot(obj, result)
            cla(obj.DesignUI.Reactive.Axes) ;
            [metricName, titleText, yLabel] = obj.DW_getReactiveMetricSpec() ;
            values = obj.DW_getReactiveMetricValues(result, metricName) ;
            finiteValues = values(isfinite(values)) ;
            if isempty(finiteValues)
                text(obj.DesignUI.Reactive.Axes, 0.5, 0.5, 'No reactive metrics available', ...
                    'Units', 'normalized', 'HorizontalAlignment', 'center') ;
                title(obj.DesignUI.Reactive.Axes, titleText) ;
                ylabel(obj.DesignUI.Reactive.Axes, yLabel) ;
                grid(obj.DesignUI.Reactive.Axes, 'on') ;
                return
            end

            [~, colors] = obj.App.getPredictionModelLegendSpec() ;
            b = bar(obj.DesignUI.Reactive.Axes, 1:numel(values), values, 'FaceColor', 'flat') ;
            b.CData = colors(1:numel(values), :) ;
            obj.DesignUI.Reactive.Axes.XTick = 1:numel(values) ;
            obj.DesignUI.Reactive.Axes.XTickLabel = {'CSTR', 'Seg', 'MM', 'PFR'} ;
            obj.App.setPredictionAnnotatedYLimits(obj.DesignUI.Reactive.Axes, values(:), 1) ;
            obj.App.annotatePredictionBars(obj.DesignUI.Reactive.Axes, b, values(:), '%.4f') ;
            title(obj.DesignUI.Reactive.Axes, titleText) ;
            ylabel(obj.DesignUI.Reactive.Axes, yLabel) ;
            grid(obj.DesignUI.Reactive.Axes, 'on') ;
        end

        function names = DW_buildReactiveCoutColumnNames(obj, concDropdown)
            unitName = obj.App.concentrationUnitName(concDropdown) ;
            names = {'Component', ...
                sprintf('C_in [%s]', unitName), ...
                sprintf('Seg [%s]', unitName), ...
                sprintf('MM [%s]', unitName), ...
                sprintf('CSTR [%s]', unitName), ...
                sprintf('PFR [%s]', unitName)} ;
        end

        function tableData = DW_buildOptimizationComparisonTable(obj, result)
            rows = obj.App.getStructField(result, 'comparisonRows', struct([])) ;
            tableData = cell(numel(rows), 3) ;
            concDropdown = obj.App.getDisplayControl('DesignOptimization', 'concentration') ;
            for i = 1:numel(rows)
                tableData{i, 1} = obj.App.getStructField(rows(i), 'label', '-') ;
                tableData{i, 2} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'baseValue', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
                tableData{i, 3} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'optimumValue', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
            end
        end

        function tableData = DW_buildOptimizationModelTable(obj, result)
            rows = obj.App.getStructField(result, 'modelComparisonRows', struct([])) ;
            concDropdown = obj.App.getDisplayControl('DesignOptimization', 'concentration') ;
            tableData = cell(numel(rows), 9) ;
            for i = 1:numel(rows)
                tableData{i, 1} = obj.App.getStructField(rows(i), 'label', '-') ;
                tableData{i, 2} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'cstrBase', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
                tableData{i, 3} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'cstrOptimum', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
                tableData{i, 4} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'segBase', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
                tableData{i, 5} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'segOptimum', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
                tableData{i, 6} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'mmBase', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
                tableData{i, 7} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'mmOptimum', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
                tableData{i, 8} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'pfrBase', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
                tableData{i, 9} = obj.DW_formatOptimizationDisplayValue( ...
                    obj.App.getStructField(rows(i), 'pfrOptimum', NaN), ...
                    obj.App.getStructField(rows(i), 'valueType', 'dimensionless'), ...
                    concDropdown) ;
            end
        end

        function text = DW_formatOptimizationDisplayValue(obj, valueSI, valueType, concDropdown)
            switch char(string(valueType))
                case 'concentration'
                    valueDisplay = obj.App.convertOutputScalar('Concentration', valueSI, concDropdown) ;
                otherwise
                    valueDisplay = valueSI ;
            end
            text = obj.DW_formatFitDisplayNumber(valueDisplay) ;
        end

        function columnNames = DW_buildOptimizationModelColumnNames(~)
            columnNames = {'Variable', ...
                'CSTR Base', 'CSTR Optimum', ...
                'Seg Base', 'Seg Optimum', ...
                'MM Base', 'MM Optimum', ...
                'PFR Base', 'PFR Optimum'} ;
        end

        function noticeText = DW_buildOptimizationInputUnitNotice(obj)
            feedStream = obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', []) ;
            if isempty(feedStream) || ~isa(feedStream, 'Stream')
                noticeText = ['Input units are inherited from the Feed Stream. ' ...
                    'Load a Feed Stream to define the C_in,i units used in optimization.'] ;
                return
            end
            concUnit = obj.DW_getOptimizationInputConcentrationUnit() ;
            noticeText = sprintf([ ...
                'Input concentrations inherited from Feed Stream: C_in,i [%s]. ' ...
                'Change them in defineStreamApp if needed.'], concUnit) ;
        end

        function columnNames = DW_buildOptimizationDecisionColumnNames(obj)
            concUnit = obj.DW_getOptimizationInputConcentrationUnit() ;
            columnNames = {'Use', 'Variable', ...
                sprintf('Lower [%s]', concUnit), ...
                sprintf('Upper [%s]', concUnit)} ;
        end

        function concUnit = DW_getOptimizationInputConcentrationUnit(obj)
            concUnit = 'mol/m^3' ;
            feedStream = obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', []) ;
            if isempty(feedStream) || ~isa(feedStream, 'Stream')
                return
            end
            try
                if ~isempty(feedStream.concentration_Units)
                    concUnit = char(string(feedStream.concentration_Units)) ;
                end
            catch
            end
        end

        function valueSI = DW_convertOptimizationInputToSI(~, valueDisplay, def, concUnit)
            unitCategory = '' ;
            if isstruct(def) && isfield(def, 'unitCategory')
                unitCategory = char(string(def.unitCategory)) ;
            end
            switch unitCategory
                case 'Concentration'
                    valueSI = UnitConverterHelper.convertToSI('Concentration', valueDisplay, concUnit) ;
                otherwise
                    valueSI = valueDisplay ;
            end
        end

        function valueDisplay = DW_convertOptimizationInputFromSI(~, valueSI, def, concUnit)
            unitCategory = '' ;
            if isstruct(def) && isfield(def, 'unitCategory')
                unitCategory = char(string(def.unitCategory)) ;
            end
            switch unitCategory
                case 'Concentration'
                    valueDisplay = UnitConverterHelper.convertFromSI('Concentration', valueSI, concUnit) ;
                otherwise
                    valueDisplay = valueSI ;
            end
        end

        function DW_createFitTab(obj)
            tab = uitab(obj.DesignUI.TabGroup, 'Title', 'Diagnosis & Fit') ;
            grid = uigridlayout(tab, [1 2]) ;
            grid.ColumnWidth = {340, '1x'} ;

            left = uipanel(grid, 'Title', 'Fit Setup') ;
            left.Layout.Column = 1 ;
            leftGrid = uigridlayout(left, [9 2]) ;
            leftGrid.RowHeight = {'fit','fit',0,180,82,34,34,'fit',0} ;
            leftGrid.ColumnWidth = {120, '1x'} ;
            obj.DesignUI.Fit.SetupGrid = leftGrid ;

            lbl = uilabel(leftGrid, 'Text', 'RTD source:') ;
            obj.DesignUI.Fit.SourceDropdown = uidropdown(leftGrid, 'Items', {'Tab 1 RTD'}) ;
            obj.DesignUI.Fit.SourceDropdown.Layout.Row = 1 ; obj.DesignUI.Fit.SourceDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Choose which RTD is fitted in this workspace. At present the source is the RTD from Tab 1.', ...
                lbl, obj.DesignUI.Fit.SourceDropdown) ;

            lbl = uilabel(leftGrid, 'Text', 'Family:') ;
            obj.DesignUI.Fit.FamilyLabel = lbl ;
            obj.DesignUI.Fit.FamilyDropdown = uidropdown(leftGrid, ...
                'Items', {'Tanks-in-Series', 'Axial Dispersion', 'CSTR (dead volume)', 'PFR (dead volume)', ...
                'PFR + CSTR (series, dead volume)', 'PFR + CSTR (parallel, dead volume)', ...
                'CSTR + Bypass (dead volume)'}) ;
            obj.DesignUI.Fit.FamilyDropdown.Layout.Row = 2 ; obj.DesignUI.Fit.FamilyDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Equivalent hydrodynamic family used to approximate the RTD from Tab 1.', ...
                lbl, obj.DesignUI.Fit.FamilyDropdown) ;

            lbl = uilabel(leftGrid, 'Text', 'Boundary:') ;
            obj.DesignUI.Fit.BoundaryLabel = lbl ;
            obj.DesignUI.Fit.BoundaryDropdown = uidropdown(leftGrid, 'Items', {'closed-closed', 'open-open'}) ;
            obj.DesignUI.Fit.BoundaryDropdown.Layout.Row = 3 ; obj.DesignUI.Fit.BoundaryDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Boundary condition used when the selected family needs an axial dispersion assumption.', ...
                lbl, obj.DesignUI.Fit.BoundaryDropdown) ;

            obj.DesignUI.Fit.VariableTable = uitable(leftGrid, ...
                'ColumnName', {'Use', 'Variable', 'Min', 'Max'}, ...
                'ColumnEditable', [true false true true], ...
                'ColumnWidth', {42, 112, 78, 78}, ...
                'RowName', {}, ...
                'CellEditCallback', @(src, event) obj.DW_handleFitConstraintTableEdit(src, event)) ;
            obj.DesignUI.Fit.VariableTable.Layout.Row = 4 ;
            obj.DesignUI.Fit.VariableTable.Layout.Column = [1 2] ;
            obj.DesignUI.Fit.VariableTable.Tooltip = obj.buildTooltipFromColumns( ...
                'Optional bounds for the simple fit. Mark Use to constrain that family parameter between Min and Max.', ...
                {'Use', 'Variable', 'Min', 'Max'}) ;
            obj.DesignUI.Fit.ScalarVariableTable = uitable(leftGrid, ...
                'ColumnName', {'Use', 'Variable', 'Value'}, ...
                'ColumnEditable', [true false true], ...
                'ColumnWidth', {42, 112, 134}, ...
                'RowName', {}, ...
                'CellEditCallback', @(src, event) obj.DW_handleFitConstraintTableEdit(src, event)) ;
            obj.DesignUI.Fit.ScalarVariableTable.Layout.Row = 5 ;
            obj.DesignUI.Fit.ScalarVariableTable.Layout.Column = [1 2] ;
            obj.DesignUI.Fit.ScalarVariableTable.Tooltip = obj.buildTooltipFromColumns( ...
                ['Scalar fit inputs for dead-volume families. Activate at most one row: ' ...
                'either Ref. tau_total or Total volume.'], ...
                {'Use', 'Variable', 'Value'}) ;
            obj.DW_initializeFitConstraintTable() ;
            obj.DW_syncDefaultReferenceTau() ;

            obj.DesignUI.Fit.SearchButton = uibutton(leftGrid, 'push', 'Text', 'Search best family', ...
                'ButtonPushedFcn', @(~,~) obj.DW_runFitSearch()) ;
            obj.DesignUI.Fit.SearchButton.Layout.Row = 6 ; obj.DesignUI.Fit.SearchButton.Layout.Column = [1 2] ;
            obj.DesignUI.Fit.SearchButton.Tooltip = 'Fit every supported family, compare RMSE and score, and overlay the selected fitted RTDs.' ;

            obj.DesignUI.Fit.RunButton = uibutton(leftGrid, 'push', 'Text', 'Run Diagnosis & Fit', ...
                'ButtonPushedFcn', @(~,~) obj.DW_runFit()) ;
            obj.DesignUI.Fit.RunButton.Layout.Row = 7 ; obj.DesignUI.Fit.RunButton.Layout.Column = [1 2] ;
            obj.DesignUI.Fit.RunButton.Tooltip = 'Run the heuristic diagnosis and fit the selected equivalent hydrodynamic model.' ;

            fitUnitsGrid = uigridlayout(leftGrid, [2 1], ...
                'ColumnWidth', {'fit'}, ...
                'RowHeight', {'fit', 'fit'}, ...
                'Padding', [0 0 0 0], ...
                'RowSpacing', 4, ...
                'ColumnSpacing', 0) ;
            fitUnitsGrid.Layout.Row = 8 ;
            fitUnitsGrid.Layout.Column = [1 2] ;
            obj.App.DisplayControls.DesignFit.time = obj.App.createDisplayUnitControl( ...
                fitUnitsGrid, 1, 1, 'Display time:', 'Time', 's', @(~,~) obj.App.refreshDisplayUnits('DesignFit'), 92) ;
            obj.App.DisplayControls.DesignFit.volume = obj.App.createDisplayUnitControl( ...
                fitUnitsGrid, 2, 1, 'Volume:', 'Volume', 'm^3', @(~,~) obj.App.refreshDisplayUnits('DesignFit'), 92) ;

            obj.DesignUI.Fit.FamilySearchList = obj.App.createDisplayMultiSelectControl( ...
                leftGrid, 9, [1 2], 'Families:', @(~,~) obj.DW_handleFitSearchSelection(), 176) ;
            obj.clearMultiSelectListbox(obj.DesignUI.Fit.FamilySearchList) ;
            obj.DesignUI.Fit.FamilySearchList.Tooltip = 'Select which fitted families are displayed on the comparison plot.' ;
            obj.DesignUI.Fit.FamilySearchList.UserData = struct('familyNames', {{}}, 'pendingSelection', []) ;

            right = uipanel(grid, 'Title', 'Fit Results') ;
            right.Layout.Column = 2 ;
            rightGrid = uigridlayout(right, [3 1]) ;
            rightGrid.RowHeight = {'fit', 250, '1x'} ;

            obj.DesignUI.Fit.SummaryLabel = uilabel(rightGrid, 'Text', 'Awaiting RTD fit.', 'WordWrap', 'on') ;
            obj.DesignUI.Fit.SummaryLabel.Layout.Row = 1 ;
            obj.DesignUI.Fit.SummaryLabel.Tooltip = ['Fit summary. RMSE is the root mean square error between the input and fitted E(t). ' ...
                'Score is a dimensionless similarity indicator based on curve SSE.'] ;

            obj.DesignUI.Fit.ResultContainer = uigridlayout(rightGrid, [1 1], ...
                'Padding', [0 0 0 0], 'RowSpacing', 0, 'ColumnSpacing', 0) ;
            obj.DesignUI.Fit.ResultContainer.Layout.Row = 2 ;
            obj.DesignUI.Fit.ParameterTable = uitable(obj.DesignUI.Fit.ResultContainer, 'ColumnName', {'Parameter', 'Value'}, 'RowName', {}) ;
            obj.DesignUI.Fit.ParameterTable.Layout.Row = 1 ;
            obj.DesignUI.Fit.ParameterTable.Layout.Column = 1 ;
            obj.DesignUI.Fit.ParameterTable.Tooltip = obj.buildTooltipFromColumns( ...
                'Estimated hydrodynamic parameters obtained from the RTD fit.', {'Parameter', 'Value'}) ;
            obj.DesignUI.Fit.ParameterFieldsPanel = uipanel(obj.DesignUI.Fit.ResultContainer, 'BorderType', 'none') ;
            obj.DesignUI.Fit.ParameterFieldsPanel.Layout.Row = 1 ;
            obj.DesignUI.Fit.ParameterFieldsPanel.Layout.Column = 1 ;
            obj.DesignUI.Fit.ParameterFieldsPanel.Tooltip = 'Key fitted parameters for the selected hydrodynamic family.' ;
            obj.DW_createFitResultFields() ;
            obj.DesignUI.Fit.CompareAxes = uiaxes(rightGrid) ; title(obj.DesignUI.Fit.CompareAxes, 'Input vs fitted E(t)') ;
            obj.DesignUI.Fit.CompareAxes.Layout.Row = 3 ;
            obj.DW_applyFitAxesLabels('Input vs fitted E(t)') ;
            obj.DesignUI.Fit.FamilyDropdown.ValueChangedFcn = @(~,~) obj.DW_refreshFitContext() ;
            obj.DW_refreshFitContext() ;
        end

        function DW_createReactiveTab(obj)
            tab = uitab(obj.DesignUI.TabGroup, 'Title', 'Reactive Performance') ;
            grid = uigridlayout(tab, [1 2]) ;
            grid.ColumnWidth = {360, '1x'} ;

            left = uipanel(grid, 'Title', 'Reaction Inputs') ;
            left.Layout.Column = 1 ;
            leftGrid = uigridlayout(left, [12 2]) ;
            leftGrid.RowHeight = {'fit','fit','fit','fit','fit','fit','fit','fit',34,'fit','fit','1x'} ;
            leftGrid.ColumnWidth = {130, '1x'} ;

            lbl = uilabel(leftGrid, 'Text', 'RTD source:') ;
            obj.DesignUI.Reactive.RTDSourceDropdown = uidropdown(leftGrid, 'Items', {'Fitted RTD', 'Tab 1 RTD'}) ;
            obj.DesignUI.Reactive.RTDSourceDropdown.Layout.Row = 1 ; obj.DesignUI.Reactive.RTDSourceDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Choose whether reactive calculations use the RTD fitted in this tab or the original RTD from Tab 1.', ...
                lbl, obj.DesignUI.Reactive.RTDSourceDropdown) ;

            lbl = uilabel(leftGrid, 'Text', 'ReactionSys var:') ;
            obj.DesignUI.Reactive.RSNameField = uieditfield(leftGrid, 'text', 'Value', 'RS') ;
            obj.DesignUI.Reactive.RSNameField.Layout.Row = 2 ; obj.DesignUI.Reactive.RSNameField.Layout.Column = 2 ;
            obj.App.setTooltip('Workspace variable name of the ReactionSys object used for reactive calculations.', ...
                lbl, obj.DesignUI.Reactive.RSNameField) ;
            lbl = uilabel(leftGrid, 'Text', 'Feed Stream var:') ;
            obj.DesignUI.Reactive.StreamNameField = uieditfield(leftGrid, 'text', 'Value', 'Feed') ;
            obj.DesignUI.Reactive.StreamNameField.Layout.Row = 3 ; obj.DesignUI.Reactive.StreamNameField.Layout.Column = 2 ;
            obj.App.setTooltip('Workspace variable name of the feed Stream used for reactive calculations.', ...
                lbl, obj.DesignUI.Reactive.StreamNameField) ;

            obj.DesignUI.Reactive.RSLoadButton = uibutton(leftGrid, 'push', 'Text', 'Load ReactionSys', ...
                'ButtonPushedFcn', @(~,~) obj.DW_loadReactionSystem()) ;
            obj.DesignUI.Reactive.RSLoadButton.Layout.Row = 4 ; obj.DesignUI.Reactive.RSLoadButton.Layout.Column = [1 2] ;
            obj.DesignUI.Reactive.RSLoadButton.Tooltip = 'Load the ReactionSys object named above from the MATLAB workspace.' ;
            obj.DesignUI.Reactive.StreamLoadButton = uibutton(leftGrid, 'push', 'Text', 'Load Feed Stream', ...
                'ButtonPushedFcn', @(~,~) obj.DW_loadFeedStream()) ;
            obj.DesignUI.Reactive.StreamLoadButton.Layout.Row = 5 ; obj.DesignUI.Reactive.StreamLoadButton.Layout.Column = [1 2] ;
            obj.DesignUI.Reactive.StreamLoadButton.Tooltip = 'Load the feed Stream object named above from the MATLAB workspace.' ;

            lbl = uilabel(leftGrid, 'Text', 'Key reactant:') ;
            obj.DesignUI.Reactive.KeyComponentLabel = lbl ;
            obj.DesignUI.Reactive.KeyComponentDropdown = uidropdown(leftGrid, 'Items', {'1'}, 'ItemsData', 1, 'Value', 1) ;
            obj.DesignUI.Reactive.KeyComponentDropdown.Layout.Row = 6 ; obj.DesignUI.Reactive.KeyComponentDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Main reactant used to report conversion X across the reactive models. In reversible or bidirectional systems this can default to a consumed intermediate acting as a functional reactant.', ...
                lbl, obj.DesignUI.Reactive.KeyComponentDropdown) ;
            lbl = uilabel(leftGrid, 'Text', 'Desired product:') ;
            obj.DesignUI.Reactive.DesiredProductLabel = lbl ;
            obj.DesignUI.Reactive.DesiredProductDropdown = uidropdown(leftGrid, 'Items', {'2'}, 'ItemsData', 2, 'Value', 2) ;
            obj.DesignUI.Reactive.DesiredProductDropdown.Layout.Row = 7 ; obj.DesignUI.Reactive.DesiredProductDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Product used to compute selectivity as desired product over reacted key reactant, and yield as desired product over feed key reactant.', ...
                lbl, obj.DesignUI.Reactive.DesiredProductDropdown) ;
            lbl = uilabel(leftGrid, 'Text', 'Byproduct:') ;
            obj.DesignUI.Reactive.ByproductLabel = lbl ;
            obj.DesignUI.Reactive.ByproductDropdown = uidropdown(leftGrid, 'Items', {'3'}, 'ItemsData', 3, 'Value', 3) ;
            obj.DesignUI.Reactive.ByproductDropdown.Layout.Row = 8 ; obj.DesignUI.Reactive.ByproductDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Optional side-product reference kept for compatibility. Current selectivity and yield use the desired product and the key-reactant consumption.', ...
                lbl, obj.DesignUI.Reactive.ByproductDropdown) ;

            obj.DesignUI.Reactive.ComputeButton = uibutton(leftGrid, 'push', 'Text', 'Compute Reactive Performance', ...
                'ButtonPushedFcn', @(~,~) obj.DW_computeReactive()) ;
            obj.DesignUI.Reactive.ComputeButton.Layout.Row = 9 ; obj.DesignUI.Reactive.ComputeButton.Layout.Column = [1 2] ;
            obj.DesignUI.Reactive.ComputeButton.Tooltip = 'Compute conversion, selectivity, yield and outlet concentrations for the reactive reference models.' ;

            lbl = uilabel(leftGrid, 'Text', 'Display units:') ;
            lbl.Layout.Row = 10 ; lbl.Layout.Column = [1 2] ;
            unitsGrid = uigridlayout(leftGrid, [2 1], ...
                'RowHeight', {'fit', 'fit'}, ...
                'Padding', [0 0 0 0], ...
                'RowSpacing', 6, ...
                'ColumnSpacing', 0) ;
            unitsGrid.Layout.Row = 11 ;
            unitsGrid.Layout.Column = [1 2] ;
            obj.App.DisplayControls.DesignReactive.concentration = obj.App.createDisplayUnitControl( ...
                unitsGrid, 1, 1, 'Concentration:', 'Concentration', 'mol/m^3', @(~,~) obj.App.refreshDisplayUnits('DesignReactive'), 92) ;
            obj.App.DisplayControls.DesignReactive.metric = obj.createDisplayChoiceControl( ...
                unitsGrid, 2, 1, 'Chart metric:', {'Conversion', 'Selectivity', 'Yield'}, ...
                'Conversion', @(~,~) obj.App.refreshDisplayUnits('DesignReactive'), 110) ;
            obj.App.DisplayControls.DesignReactive.metric.Tooltip = 'Select which reactive metric is compared in the bar chart: conversion, selectivity or yield.' ;

            right = uipanel(grid, 'Title', 'Reactive Results') ;
            right.Layout.Column = 2 ;
            rightGrid = uigridlayout(right, [4 1]) ;
            rightGrid.RowHeight = {'fit', 150, 180, '1x'} ;

            obj.DesignUI.Reactive.SummaryLabel = uilabel(rightGrid, ...
                'Text', obj.DW_getReactiveMetricFormulaText(), ...
                'WordWrap', 'off', ...
                'Interpreter', 'latex') ;
            obj.DesignUI.Reactive.SummaryLabel.Layout.Row = 1 ;
            obj.DesignUI.Reactive.SummaryLabel.Tooltip = 'Reactive metrics are computed as Selectivity = C_desired / (C_in,key - C_out,key) and Yield = C_desired / C_in,key.' ;
            obj.DesignUI.Reactive.ResultTable = uitable(rightGrid, 'ColumnName', {'Model', 'X', 'Selectivity', 'Yield'}, 'RowName', {}) ;
            obj.DesignUI.Reactive.ResultTable.Layout.Row = 2 ;
            obj.DesignUI.Reactive.ResultTable.Tooltip = obj.buildTooltipFromColumns( ...
                'Reactive-performance summary by model. X denotes conversion of the key reactant, Selectivity = C_desired / (C_in,key - C_out,key), and Yield = C_desired / C_in,key.', ...
                {'Model', 'X', 'Selectivity', 'Yield'}) ;
            obj.DesignUI.Reactive.CoutTable = uitable(rightGrid, 'ColumnName', {'Component', 'C_in', 'Seg', 'MM', 'CSTR', 'PFR'}, 'RowName', {}) ;
            obj.DesignUI.Reactive.CoutTable.Layout.Row = 3 ;
            obj.DesignUI.Reactive.CoutTable.Tooltip = obj.buildTooltipFromColumns( ...
                'Outlet concentration table. C_in is the feed concentration and each model column is the predicted outlet concentration.', ...
                {'Component', 'C_in', 'Seg', 'MM', 'CSTR', 'PFR'}) ;
            obj.DesignUI.Reactive.Axes = uiaxes(rightGrid) ; title(obj.DesignUI.Reactive.Axes, 'Conversion comparison') ;
            obj.DesignUI.Reactive.Axes.Layout.Row = 4 ;
            obj.DW_refreshReactiveContext() ;
        end

        function DW_createOptimizationTab(obj)
            tab = uitab(obj.DesignUI.TabGroup, 'Title', 'Optimization') ;
            grid = uigridlayout(tab, [1 2]) ;
            grid.ColumnWidth = {470, '1x'} ;

            left = uipanel(grid, 'Title', 'Optimization Setup') ;
            left.Layout.Column = 1 ;
            leftGrid = uigridlayout(left, [11 1]) ;
            leftGrid.RowHeight = {'fit', 'fit', 'fit', 'fit', 'fit', 'fit', 180, 140, 34, 'fit', 'fit'} ;
            leftGrid.Padding = [8 8 8 8] ;

            headerGrid = uigridlayout(leftGrid, [6 2]) ;
            headerGrid.ColumnWidth = {132, '1x'} ;
            headerGrid.RowHeight = {'fit', 'fit', 'fit', 'fit', 'fit', 'fit'} ;
            headerGrid.Layout.Row = 1 ;
            obj.DesignUI.Optimization.SetupGrid = headerGrid ;

            lbl = uilabel(headerGrid, 'Text', 'RTD source:') ;
            obj.DesignUI.Optimization.RTDSourceDropdown = uidropdown(headerGrid, ...
                'Items', {'Tab 1 RTD', 'Fitted RTD'}) ;
            obj.DesignUI.Optimization.RTDSourceDropdown.Layout.Row = 1 ;
            obj.DesignUI.Optimization.RTDSourceDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Choose which RTD remains fixed during process optimization.', ...
                lbl, obj.DesignUI.Optimization.RTDSourceDropdown) ;

            lbl = uilabel(headerGrid, 'Text', 'Reaction mode:') ;
            obj.DesignUI.Optimization.ReactionModeDropdown = uidropdown(headerGrid, ...
                'Items', {'Segregation', 'Max Mixedness'}) ;
            obj.DesignUI.Optimization.ReactionModeDropdown.Layout.Row = 2 ;
            obj.DesignUI.Optimization.ReactionModeDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Reactive model used to evaluate each process scenario on the fixed RTD.', ...
                lbl, obj.DesignUI.Optimization.ReactionModeDropdown) ;

            lbl = uilabel(headerGrid, 'Text', 'Objective:') ;
            obj.DesignUI.Optimization.ObjectiveLabel = lbl ;
            obj.DesignUI.Optimization.ObjectiveDropdown = uidropdown(headerGrid, ...
                'Items', {'Max conversion', 'Max selectivity', 'Max yield', ...
                'Max outlet concentration', 'Min outlet concentration'}) ;
            obj.DesignUI.Optimization.ObjectiveDropdown.Layout.Row = 3 ;
            obj.DesignUI.Optimization.ObjectiveDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Process objective optimized with fixed RTD, fixed ReactionSys and a duplicated Feed Stream.', ...
                lbl, obj.DesignUI.Optimization.ObjectiveDropdown) ;

            lbl = uilabel(headerGrid, 'Text', 'Key reactant:') ;
            obj.DesignUI.Optimization.KeyReactantLabel = lbl ;
            obj.DesignUI.Optimization.KeyReactantDropdown = uidropdown(headerGrid, ...
                'Items', {'CA'}, 'Value', 'CA') ;
            obj.DesignUI.Optimization.KeyReactantDropdown.Layout.Row = 4 ;
            obj.DesignUI.Optimization.KeyReactantDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Species used to define conversion and the reference reactant for selectivity and yield.', ...
                lbl, obj.DesignUI.Optimization.KeyReactantDropdown) ;

            lbl = uilabel(headerGrid, 'Text', 'Desired product:') ;
            obj.DesignUI.Optimization.DesiredProductLabel = lbl ;
            obj.DesignUI.Optimization.DesiredProductDropdown = uidropdown(headerGrid, ...
                'Items', {'CB'}, 'Value', 'CB') ;
            obj.DesignUI.Optimization.DesiredProductDropdown.Layout.Row = 5 ;
            obj.DesignUI.Optimization.DesiredProductDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Species used for selectivity, yield and maximum outlet concentration objectives.', ...
                lbl, obj.DesignUI.Optimization.DesiredProductDropdown) ;

            lbl = uilabel(headerGrid, 'Text', 'Byproduct:') ;
            obj.DesignUI.Optimization.ByproductLabel = lbl ;
            obj.DesignUI.Optimization.ByproductDropdown = uidropdown(headerGrid, ...
                'Items', {'CC'}, 'Value', 'CC') ;
            obj.DesignUI.Optimization.ByproductDropdown.Layout.Row = 6 ;
            obj.DesignUI.Optimization.ByproductDropdown.Layout.Column = 2 ;
            obj.App.setTooltip('Species used for minimum outlet concentration objective.', ...
                lbl, obj.DesignUI.Optimization.ByproductDropdown) ;

            obj.DesignUI.Optimization.DecisionTable = uitable(leftGrid, ...
                'ColumnName', {'Use', 'Variable', 'Lower', 'Upper'}, ...
                'ColumnEditable', [true false true true], ...
                'ColumnWidth', {42, 150, 100, 100}, ...
                'RowName', {}, ...
                'Data', {false, 'Load Feed Stream first', NaN, NaN}, ...
                'CellEditCallback', @(src,event) obj.DW_handleDecisionTableEdit(src, event)) ;
            obj.DesignUI.Optimization.DecisionTable.Layout.Row = 7 ;
            obj.DesignUI.Optimization.DecisionTable.Tooltip = obj.buildTooltipFromColumns( ...
                ['Dynamic inlet concentration variables built from the loaded Feed Stream. ' ...
                'Only C_in,i rows are optimizable because, with fixed RTD, they are the process inputs that affect the reactive result.'], ...
                {'Use', 'Variable', 'Lower', 'Upper'}) ;

            obj.DesignUI.Optimization.ConstraintTable = uitable(leftGrid, ...
                'ColumnName', {'Use', 'Variable', 'Species', 'Type', 'Value'}, ...
                'ColumnEditable', [true true true true true], ...
                'ColumnWidth', {42, 124, 90, 98, 92}, ...
                'RowName', {}, ...
                'Data', {false, 'Conversion', 'CA', 'Lower bound', 0.5}) ;
            obj.DesignUI.Optimization.ConstraintTable.Layout.Row = 8 ;
            obj.DesignUI.Optimization.ConstraintTable.Tooltip = obj.buildTooltipFromColumns( ...
                'Optional constraints on reactive metrics or outlet concentration at the optimized solution.', ...
                {'Use', 'Variable', 'Species', 'Type', 'Value'}) ;
            obj.DesignUI.Optimization.ConstraintTable.CellEditCallback = @(src,event) obj.DW_handleOptimizationConstraintEdit(src, event) ;

            obj.DesignUI.Optimization.RunButton = uibutton(leftGrid, 'push', 'Text', 'Run Optimization', ...
                'ButtonPushedFcn', @(~,~) obj.DW_runOptimization()) ;
            obj.DesignUI.Optimization.RunButton.Layout.Row = 9 ;
            obj.DesignUI.Optimization.RunButton.Tooltip = 'Run the constrained optimization using the active decision variables and objective.' ;

            obj.DesignUI.Optimization.InputUnitsNotice = uilabel(leftGrid, ...
                'Text', obj.DW_buildOptimizationInputUnitNotice(), ...
                'WordWrap', 'on') ;
            obj.DesignUI.Optimization.InputUnitsNotice.Layout.Row = 10 ;
            obj.DesignUI.Optimization.InputUnitsNotice.Tooltip = ...
                'Optimization inherits its input units from the loaded Feed Stream.' ;

            unitsGrid = uigridlayout(leftGrid, [1 1], ...
                'Padding', [0 0 0 0], ...
                'RowSpacing', 6, ...
                'ColumnSpacing', 0) ;
            unitsGrid.Layout.Row = 11 ;
            unitsGrid.RowHeight = {'fit'} ;
            obj.App.DisplayControls.DesignOptimization.concentration = obj.App.createDisplayUnitControl( ...
                unitsGrid, 1, 1, 'Concentration:', 'Concentration', 'mol/m^3', @(~,~) obj.App.refreshDisplayUnits('DesignOptimization'), 110) ;

            right = uipanel(grid, 'Title', 'Optimization Results') ;
            right.Layout.Column = 2 ;
            rightGrid = uigridlayout(right, [3 1]) ;
            rightGrid.RowHeight = {'fit', 190, '1x'} ;

            obj.DesignUI.Optimization.SummaryLabel = uilabel(rightGrid, 'Text', 'Awaiting optimization.', 'WordWrap', 'on') ;
            obj.DesignUI.Optimization.SummaryLabel.Layout.Row = 1 ;
            obj.DesignUI.Optimization.SummaryLabel.Tooltip = 'Optimization summary comparing baseline and optimum performance for the selected objective.' ;
            obj.DesignUI.Optimization.ComparisonTable = uitable(rightGrid, ...
                'ColumnName', {'Variable', 'Base', 'Optimum'}, ...
                'RowName', {}) ;
            obj.DesignUI.Optimization.ComparisonTable.Layout.Row = 2 ;
            obj.DesignUI.Optimization.ComparisonTable.Tooltip = obj.buildTooltipFromColumns( ...
                'Comparison of objective, optimized variables and active constraints before and after optimization.', ...
                {'Variable', 'Base', 'Optimum'}) ;
            obj.DesignUI.Optimization.ModelTable = uitable(rightGrid, ...
                'ColumnName', obj.DW_buildOptimizationModelColumnNames(), ...
                'RowName', {}) ;
            obj.DesignUI.Optimization.ModelTable.Layout.Row = 3 ;
            obj.DesignUI.Optimization.ModelTable.Tooltip = obj.buildTooltipFromColumns( ...
                'Single wide table comparing inlet concentration, conversion and outlet concentration across the four reactive models for base and optimized feeds.', ...
                obj.DW_buildOptimizationModelColumnNames()) ;

            obj.DesignUI.Optimization.RTDSourceDropdown.ValueChangedFcn = @(~,~) obj.DW_handleOptimizationSetupChanged() ;
            obj.DesignUI.Optimization.ReactionModeDropdown.ValueChangedFcn = @(~,~) obj.DW_handleOptimizationSetupChanged() ;
            obj.DesignUI.Optimization.ObjectiveDropdown.ValueChangedFcn = @(~,~) obj.DW_handleOptimizationObjectiveChanged() ;
            obj.DesignUI.Optimization.KeyReactantDropdown.ValueChangedFcn = @(~,~) obj.DW_handleOptimizationSetupChanged() ;
            obj.DesignUI.Optimization.DesiredProductDropdown.ValueChangedFcn = @(~,~) obj.DW_handleOptimizationSetupChanged() ;
            obj.DesignUI.Optimization.ByproductDropdown.ValueChangedFcn = @(~,~) obj.DW_handleOptimizationSetupChanged() ;
            obj.DW_resetOptimizationTables() ;
        end

        function DW_runFit(obj)
            try
                obj.App.updateStatus('Running diagnosis and fit...') ;
                rtdObj = obj.DW_resolveRTDSource(obj.DesignUI.Fit.SourceDropdown.Value) ;
                fitConfig = obj.DW_collectFitConstraintConfig(true) ;
                spec = struct( ...
                    'rtd', rtdObj, ...
                    'family', obj.DesignUI.Fit.FamilyDropdown.Value, ...
                    'boundaryType', obj.DesignUI.Fit.BoundaryDropdown.Value, ...
                    'referenceTau', fitConfig.referenceTau, ...
                    'totalVolume', fitConfig.totalVolume, ...
                    'fitConstraints', fitConfig.constraints, ...
                    'flowRate', obj.DW_getFitFlowRate()) ;
                obj.DesignState.fitResult = DesignWorkspaceHelper.solveHydroFit(spec) ;
                obj.DW_refreshFitContext() ;
                obj.DW_refreshFit() ;
                obj.App.updateStatus('Diagnosis and fit completed') ;
            catch ME
                obj.App.updateStatus('Error') ;
                obj.App.showDetailedError(ME, 'Diagnosis & Fit Error') ;
            end
        end

        function DW_runFitSearch(obj)
            try
                obj.App.updateStatus('Searching best fit family...') ;
                rtdObj = obj.DW_resolveRTDSource(obj.DesignUI.Fit.SourceDropdown.Value) ;
                spec = struct( ...
                    'rtd', rtdObj, ...
                    'boundaryType', obj.DesignUI.Fit.BoundaryDropdown.Value, ...
                    'flowRate', obj.DW_getFitFlowRate()) ;
                obj.DesignState.fitResult = DesignWorkspaceHelper.solveHydroFitSearch(spec) ;
                obj.DW_refreshFitContext() ;
                obj.DW_refreshFit() ;
                obj.App.updateStatus('Best-family search completed') ;
            catch ME
                obj.App.updateStatus('Error') ;
                obj.App.showDetailedError(ME, 'Diagnosis & Fit Error') ;
            end
        end

        function DW_loadReactionSystem(obj)
            try
                RS = evalin('base', obj.DesignUI.Reactive.RSNameField.Value) ;
                if ~isa(RS, 'ReactionSys')
                    error('Workspace variable is not a ReactionSys object.') ;
                end
                obj.DesignState.reactionSpec.rs = RS ;
                obj.DW_refreshChemicalSelectors() ;
                obj.DW_refreshOptimizationDecisionTable(true) ;
                obj.DW_refreshOptimizationConstraintTable(true) ;
                obj.DesignState.lastSolutions.optimizationResult = [] ;
                obj.DW_refreshOptimization() ;
                obj.DesignState.lastSolutions.reactiveResult = [] ;
                obj.DW_refreshReactive() ;
                obj.App.updateStatus('ReactionSys loaded for Design workspace') ;
            catch ME
                uialert(obj.App.UIFigure, ME.message, 'Reaction System Error') ;
            end
        end

        function DW_loadFeedStream(obj)
            try
                F = evalin('base', obj.DesignUI.Reactive.StreamNameField.Value) ;
                if ~isa(F, 'Stream')
                    error('Workspace variable is not a Stream object.') ;
                end
                obj.DesignState.reactionSpec.feedStream = F ;
                obj.DW_refreshChemicalSelectors() ;
                obj.DW_resetOptimizationTables() ;
                obj.DesignState.lastSolutions.reactiveResult = [] ;
                obj.DW_refreshReactive() ;
                obj.App.updateStatus('Feed Stream loaded for Design workspace') ;
            catch ME
                uialert(obj.App.UIFigure, ME.message, 'Feed Stream Error') ;
            end
        end

        function DW_computeReactive(obj)
            try
                obj.App.updateStatus('Computing reactive performance...') ;
                rtdObj = obj.DW_resolveRTDSource(obj.DesignUI.Reactive.RTDSourceDropdown.Value) ;
                RS = obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', []) ;
                F = obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', []) ;
                if isempty(RS) || isempty(F)
                    error('Load both ReactionSys and Feed Stream first.') ;
                end
                obj.DesignState.reactionSpec.keyComponentIndex = obj.DesignUI.Reactive.KeyComponentDropdown.Value ;
                obj.DesignState.reactionSpec.desiredProductIndex = obj.DesignUI.Reactive.DesiredProductDropdown.Value ;
                obj.DesignState.reactionSpec.byproductIndex = obj.DesignUI.Reactive.ByproductDropdown.Value ;
                spec = struct( ...
                    'rtd', rtdObj, ...
                    'RS', RS, ...
                    'C0', F.concentration(:)', ...
                    'keyComponentIndex', obj.DesignState.reactionSpec.keyComponentIndex, ...
                    'desiredProductIndex', obj.DesignState.reactionSpec.desiredProductIndex, ...
                    'byproductIndex', obj.DesignState.reactionSpec.byproductIndex) ;
                obj.DesignState.lastSolutions.reactiveResult = DesignWorkspaceHelper.solveReactivePerformance(spec) ;
                obj.DW_refreshReactive() ;
                obj.App.updateStatus('Reactive performance updated') ;
            catch ME
                obj.App.updateStatus('Error') ;
                uialert(obj.App.UIFigure, ME.message, 'Reactive Performance Error') ;
            end
        end

        function DW_runOptimization(obj)
            obj.DesignUI.Optimization.RunButton.Enable = 'off' ;
            drawnow limitrate ;
            cleanupObj = onCleanup(@() obj.DW_finishOptimizationRun()) ;
            try
                obj.App.updateStatus('Running optimization...') ;
                rtdObj = obj.DW_resolveRTDSource(obj.DesignUI.Optimization.RTDSourceDropdown.Value) ;
                RS = obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', []) ;
                F = obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', []) ;
                if isempty(RS) || isempty(F)
                    error('Optimization reuses the chemistry loaded in Reactive Performance. Load RS and Feed first.') ;
                end
                decisionVariables = obj.DW_parseDecisionTable() ;
                constraints = obj.DW_parseConstraintTable() ;
                obj.DW_validateOptimizationSetup(decisionVariables, constraints) ;
                spec = struct( ...
                    'rtd', rtdObj, ...
                    'rtdSource', obj.DesignUI.Optimization.RTDSourceDropdown.Value, ...
                    'reactionMode', obj.DesignUI.Optimization.ReactionModeDropdown.Value, ...
                    'objective', obj.DesignUI.Optimization.ObjectiveDropdown.Value, ...
                    'RS', RS, ...
                    'feedStream', F, ...
                    'keyComponentIndex', obj.DW_getOptimizationSelectorIndex(obj.DesignUI.Optimization.KeyReactantDropdown), ...
                    'desiredProductIndex', obj.DW_getOptimizationSelectorIndex(obj.DesignUI.Optimization.DesiredProductDropdown), ...
                    'byproductIndex', obj.DW_getOptimizationSelectorIndex(obj.DesignUI.Optimization.ByproductDropdown), ...
                    'decisionVariables', decisionVariables, ...
                    'constraints', constraints) ;
                obj.DesignState.lastSolutions.optimizationResult = DesignWorkspaceHelper.solveOptimization(spec) ;
                obj.DW_refreshOptimization() ;
                obj.App.updateStatus('Optimization completed') ;
            catch ME
                obj.App.updateStatus('Error') ;
                uialert(obj.App.UIFigure, ME.message, 'Optimization Error') ;
            end
        end

        function DW_finishOptimizationRun(obj)
            try
                obj.DW_refreshOptimizationContext() ;
            catch
            end
        end

        function rtdObj = DW_resolveRTDSource(obj, sourceLabel)
            switch char(string(sourceLabel))
                case 'Fitted RTD'
                    result = obj.DesignState.fitResult ;
                    if isempty(result), error('Fitted RTD is not available yet.') ; end
                    rtdObj = result.fittedRTD ;
                otherwise
                    if isempty(obj.App.rtd), error('Tab 1 does not hold a valid RTD.') ; end
                    rtdObj = obj.App.rtd ;
            end
        end

        function rows = DW_parseDecisionTable(obj)
            data = obj.DesignUI.Optimization.DecisionTable.Data ;
            definitions = obj.DW_getOptimizationDecisionDefinitions() ;
            inputUnit = obj.DW_getOptimizationInputConcentrationUnit() ;
            if isempty(definitions) || size(data, 1) ~= numel(definitions)
                rows = struct('use', {}, 'variable', {}, 'displayName', {}, 'group', {}, ...
                    'speciesIndex', {}, 'initialValue', {}, 'lowerBound', {}, 'upperBound', {}) ;
                return
            end
            rows = repmat(struct('use', false, 'variable', '', 'displayName', '', 'group', '', ...
                'speciesIndex', NaN, 'initialValue', 0, 'lowerBound', 0, 'upperBound', 0), size(data, 1), 1) ;
            for i = 1:size(data, 1)
                rows(i).use = logical(data{i, 1}) ;
                rows(i).variable = char(string(definitions(i).variable)) ;
                rows(i).displayName = char(string(definitions(i).displayName)) ;
                rows(i).group = char(string(definitions(i).group)) ;
                rows(i).speciesIndex = definitions(i).speciesIndex ;
                rows(i).initialValue = definitions(i).defaultValue ;
                rows(i).lowerBound = obj.DW_convertOptimizationInputToSI(double(data{i, 3}), definitions(i), inputUnit) ;
                rows(i).upperBound = obj.DW_convertOptimizationInputToSI(double(data{i, 4}), definitions(i), inputUnit) ;
            end
        end

        function rows = DW_parseConstraintTable(obj)
            data = obj.DesignUI.Optimization.ConstraintTable.Data ;
            speciesLabels = obj.DW_getOptimizationSpeciesLabels() ;
            rows = repmat(struct('use', false, 'metric', '', 'speciesIndex', 1, 'speciesLabel', '', 'type', 'Lower bound', 'value', 0), size(data, 1), 1) ;
            for i = 1:size(data, 1)
                rows(i).use = logical(data{i, 1}) ;
                rows(i).metric = char(string(data{i, 2})) ;
                rows(i).speciesLabel = char(string(data{i, 3})) ;
                rows(i).speciesIndex = find(strcmp(speciesLabels, rows(i).speciesLabel), 1) ;
                if isempty(rows(i).speciesIndex)
                    rows(i).speciesIndex = 1 ;
                end
                rows(i).type = char(string(data{i, 4})) ;
                rows(i).value = double(data{i, 5}) ;
            end
        end

        function DW_validateOptimizationSetup(~, decisionVariables, constraints)
            activeCount = 0 ;
            for i = 1:numel(decisionVariables)
                row = decisionVariables(i) ;
                if ~row.use
                    continue
                end
                activeCount = activeCount + 1 ;
                if ~isfinite(row.lowerBound) || ~isfinite(row.upperBound)
                    error('All active optimization bounds must be finite.') ;
                end
                if row.lowerBound > row.upperBound
                    error('Each active optimization variable requires Lower <= Upper.') ;
                end
            end
            if activeCount < 1
                error('Select at least one optimization variable.') ;
            end
            for i = 1:numel(constraints)
                row = constraints(i) ;
                if row.use && ~isfinite(row.value)
                    error('All active constraints require a finite Value.') ;
                end
            end
        end

        function defs = DW_getOptimizationDecisionDefinitions(obj)
            defs = struct('variable', {}, 'displayName', {}, 'group', {}, ...
                'speciesIndex', {}, 'defaultValue', {}, 'lowerBound', {}, 'upperBound', {}, 'unitCategory', {}) ;
            feedStream = obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', []) ;
            if isempty(feedStream) || ~isa(feedStream, 'Stream')
                return
            end
            try
                concentration = reshape(double(feedStream.concentration), 1, []) ;
            catch
                return
            end
            if isempty(concentration) || any(~isfinite(concentration))
                return
            end
            nComp = numel(concentration) ;
            defs(nComp) = obj.DW_makeOptimizationDecisionDef('', '', 'concentration', NaN, 0, 'Concentration') ;
            for i = 1:nComp
                compLabel = obj.DW_getOptimizationComponentLabel(i) ;
                compToken = obj.DW_getOptimizationComponentToken(compLabel) ;
                defs(i) = obj.DW_makeOptimizationDecisionDef( ...
                    sprintf('C_in_%d', i), sprintf('C_%s,in', compToken), 'concentration', i, concentration(i), 'Concentration') ;
            end
        end

        function def = DW_makeOptimizationDecisionDef(~, variable, displayName, group, speciesIndex, defaultValue, unitCategory)
            magnitude = max(abs(defaultValue), 1e-12) ;
            lowerBound = 0 ;
            upperBound = max(2 * magnitude, magnitude + 1) ;
            def = struct( ...
                'variable', char(string(variable)), ...
                'displayName', char(string(displayName)), ...
                'group', char(string(group)), ...
                'speciesIndex', speciesIndex, ...
                'defaultValue', double(defaultValue), ...
                'lowerBound', lowerBound, ...
                'upperBound', upperBound, ...
                'unitCategory', char(string(unitCategory))) ;
        end

        function label = DW_getOptimizationComponentLabel(obj, idx)
            RS = obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', []) ;
            label = obj.App.getComponentLabels(idx) ;
            label = label{end} ;
            if ~isempty(RS)
                label = obj.getComponentLabel(RS, idx) ;
            end
        end

        function token = DW_getOptimizationComponentToken(~, compLabel)
            token = char(string(compLabel)) ;
            if ~isempty(regexp(token, '^C[A-Z]+$', 'once'))
                token = token(2:end) ;
            end
        end

        function DW_refreshOptimizationDecisionTable(obj, preserveExisting)
            if nargin < 2
                preserveExisting = false ;
            end
            state = struct('variable', {}, 'use', {}, 'lowerBound', {}, 'upperBound', {}) ;
            if preserveExisting
                state = obj.DW_captureOptimizationDecisionState() ;
            end
            defs = obj.DW_getOptimizationDecisionDefinitions() ;
            if isempty(defs)
                obj.DesignUI.Optimization.DecisionTable.ColumnName = {'Use', 'Variable', 'Lower', 'Upper'} ;
                obj.DesignUI.Optimization.DecisionTable.Data = {false, 'Load Feed Stream first', NaN, NaN} ;
                obj.DesignUI.Optimization.DecisionTable.UserData = struct( ...
                    'definitions', struct([]), 'isPlaceholder', true, 'inactiveRows', 1) ;
                obj.DW_applyOptimizationTableStyles() ;
                return
            end

            inputUnit = obj.DW_getOptimizationInputConcentrationUnit() ;
            obj.DesignUI.Optimization.DecisionTable.ColumnName = obj.DW_buildOptimizationDecisionColumnNames() ;
            data = cell(numel(defs), 4) ;
            for i = 1:numel(defs)
                rowState = obj.DW_findOptimizationDecisionState(state, defs(i).variable) ;
                useValue = false ;
                lowerBound = defs(i).lowerBound ;
                upperBound = defs(i).upperBound ;
                if ~isempty(rowState)
                    useValue = rowState.use ;
                    lowerBound = rowState.lowerBound ;
                    upperBound = rowState.upperBound ;
                end
                data(i, :) = {useValue, defs(i).displayName, ...
                    obj.DW_convertOptimizationInputFromSI(lowerBound, defs(i), inputUnit), ...
                    obj.DW_convertOptimizationInputFromSI(upperBound, defs(i), inputUnit)} ;
            end
            obj.DesignUI.Optimization.DecisionTable.Data = data ;
            obj.DesignUI.Optimization.DecisionTable.UserData = struct( ...
                'definitions', defs, 'isPlaceholder', false, 'inactiveRows', []) ;
            obj.DW_refreshOptimizationContext() ;
        end

        function DW_resetOptimizationTables(obj)
            obj.DW_refreshOptimizationDecisionTable(false) ;
            obj.DW_refreshOptimizationConstraintTable(false) ;
            obj.DesignState.lastSolutions.optimizationResult = [] ;
            obj.DW_refreshOptimization() ;
        end

        function state = DW_captureOptimizationDecisionState(obj)
            state = struct('variable', {}, 'use', {}, 'lowerBound', {}, 'upperBound', {}) ;
            table = obj.DesignUI.Optimization.DecisionTable ;
            if isempty(table) || ~isvalid(table) || ~isstruct(table.UserData) || ...
                    ~isfield(table.UserData, 'definitions') || isempty(table.UserData.definitions)
                return
            end
            defs = table.UserData.definitions ;
            data = table.Data ;
            inputUnit = obj.DW_getOptimizationInputConcentrationUnit() ;
            if size(data, 1) ~= numel(defs)
                return
            end
            state = repmat(struct('variable', '', 'use', false, 'lowerBound', 0, 'upperBound', 0), numel(defs), 1) ;
            for i = 1:numel(defs)
                state(i).variable = defs(i).variable ;
                state(i).use = logical(data{i, 1}) ;
                state(i).lowerBound = obj.DW_convertOptimizationInputToSI(double(data{i, 3}), defs(i), inputUnit) ;
                state(i).upperBound = obj.DW_convertOptimizationInputToSI(double(data{i, 4}), defs(i), inputUnit) ;
            end
        end

        function rowState = DW_findOptimizationDecisionState(~, state, variableName)
            rowState = [] ;
            for i = 1:numel(state)
                if strcmp(state(i).variable, variableName)
                    rowState = state(i) ;
                    return
                end
            end
        end

        function DW_applyOptimizationDecisionSnapshot(obj, snapshotData)
            if isempty(snapshotData) || ~iscell(snapshotData)
                return
            end
            table = obj.DesignUI.Optimization.DecisionTable ;
            if isempty(table) || ~isvalid(table) || ~isstruct(table.UserData) || ...
                    ~isfield(table.UserData, 'definitions') || isempty(table.UserData.definitions)
                return
            end
            defs = table.UserData.definitions ;
            data = table.Data ;
            for i = 1:size(snapshotData, 1)
                if size(snapshotData, 2) < 4
                    continue
                end
                label = char(string(snapshotData{i, 2})) ;
                idx = find(strcmp({defs.displayName}, label), 1) ;
                if isempty(idx)
                    continue
                end
                data{idx, 1} = logical(snapshotData{i, 1}) ;
                if size(snapshotData, 2) >= 5
                    data{idx, 3} = snapshotData{i, 4} ;
                    data{idx, 4} = snapshotData{i, 5} ;
                else
                    data{idx, 3} = snapshotData{i, 3} ;
                    data{idx, 4} = snapshotData{i, 4} ;
                end
            end
            table.Data = data ;
            obj.DW_refreshOptimizationContext() ;
        end

        function DW_refreshOptimizationConstraintTable(obj, preserveExisting)
            if nargin < 2
                preserveExisting = false ;
            end
            state = struct('metric', {}, 'use', {}, 'speciesLabel', {}, 'type', {}, 'value', {}) ;
            if preserveExisting
                state = obj.DW_captureOptimizationConstraintState() ;
            end
            speciesLabels = obj.DW_getOptimizationSpeciesLabels() ;
            metricLabels = {'Conversion', 'Selectivity', 'Yield', 'Outlet concentration'} ;
            defaultSpecies = obj.DW_getOptimizationDefaultConstraintSpecies(metricLabels, speciesLabels) ;
            if isempty(speciesLabels)
                obj.DesignUI.Optimization.ConstraintTable.Data = {false, 'Load ReactionSys first', 'CA', 'Lower bound', NaN} ;
                obj.DesignUI.Optimization.ConstraintTable.UserData = struct('isPlaceholder', true) ;
                obj.DesignUI.Optimization.ConstraintTable.ColumnFormat = {'logical', {'Load ReactionSys first'}, {'CA'}, {'Lower bound'}, 'short g'} ;
                return
            end

            data = cell(numel(metricLabels), 5) ;
            for i = 1:numel(metricLabels)
                rowState = obj.DW_findOptimizationConstraintState(state, metricLabels{i}) ;
                useValue = false ;
                speciesLabel = defaultSpecies{i} ;
                typeValue = 'Lower bound' ;
                metricValue = obj.DW_defaultOptimizationConstraintValue(metricLabels{i}) ;
                if ~isempty(rowState)
                    useValue = rowState.use ;
                    speciesLabel = rowState.speciesLabel ;
                    typeValue = rowState.type ;
                    metricValue = rowState.value ;
                end
                if ~any(strcmp(speciesLabels, speciesLabel))
                    speciesLabel = defaultSpecies{i} ;
                end
                data(i, :) = {useValue, metricLabels{i}, speciesLabel, typeValue, metricValue} ;
            end
            obj.DesignUI.Optimization.ConstraintTable.Data = data ;
            obj.DesignUI.Optimization.ConstraintTable.ColumnFormat = { ...
                'logical', metricLabels, speciesLabels, {'Lower bound', 'Upper bound'}, 'short g'} ;
            obj.DesignUI.Optimization.ConstraintTable.UserData = struct( ...
                'isPlaceholder', false, ...
                'speciesLabels', {speciesLabels}, ...
                'metricLabels', {metricLabels}) ;
        end

        function state = DW_captureOptimizationConstraintState(obj)
            state = struct('metric', {}, 'use', {}, 'speciesLabel', {}, 'type', {}, 'value', {}) ;
            table = obj.DesignUI.Optimization.ConstraintTable ;
            if isempty(table) || ~isvalid(table) || ~iscell(table.Data)
                return
            end
            data = table.Data ;
            state = repmat(struct('metric', '', 'use', false, 'speciesLabel', '', 'type', 'Lower bound', 'value', 0), size(data, 1), 1) ;
            for i = 1:size(data, 1)
                state(i).metric = char(string(data{i, 2})) ;
                state(i).use = logical(data{i, 1}) ;
                state(i).speciesLabel = char(string(data{i, 3})) ;
                state(i).type = char(string(data{i, 4})) ;
                state(i).value = double(data{i, 5}) ;
            end
        end

        function rowState = DW_findOptimizationConstraintState(~, state, metricName)
            rowState = [] ;
            for i = 1:numel(state)
                if strcmp(state(i).metric, metricName)
                    rowState = state(i) ;
                    return
                end
            end
        end

        function DW_applyOptimizationConstraintSnapshot(obj, snapshotData)
            if isempty(snapshotData) || ~iscell(snapshotData)
                return
            end
            table = obj.DesignUI.Optimization.ConstraintTable ;
            if isempty(table) || ~isvalid(table)
                return
            end
            userData = table.UserData ;
            if isstruct(userData) && obj.App.getStructField(userData, 'isPlaceholder', false)
                return
            end
            data = table.Data ;
            speciesLabels = obj.DW_getOptimizationSpeciesLabels() ;
            for i = 1:size(snapshotData, 1)
                if size(snapshotData, 2) < 5
                    continue
                end
                metricLabel = obj.DW_normalizeOptimizationConstraintMetric(char(string(snapshotData{i, 2}))) ;
                idx = find(strcmp(data(:, 2), metricLabel), 1) ;
                if isempty(idx)
                    continue
                end
                speciesValue = snapshotData{i, 3} ;
                speciesLabel = obj.DW_resolveOptimizationSpeciesLabel(speciesValue, speciesLabels) ;
                if isempty(speciesLabel)
                    speciesLabel = data{idx, 3} ;
                end
                data{idx, 1} = logical(snapshotData{i, 1}) ;
                data{idx, 3} = speciesLabel ;
                data{idx, 4} = char(string(snapshotData{i, 4})) ;
                data{idx, 5} = double(snapshotData{i, 5}) ;
            end
            table.Data = data ;
        end

        function metric = DW_normalizeOptimizationConstraintMetric(~, metric)
            metric = char(string(metric)) ;
            switch metric
                case 'C_out'
                    metric = 'Outlet concentration' ;
            end
        end

        function speciesLabel = DW_resolveOptimizationSpeciesLabel(~, speciesValue, speciesLabels)
            speciesLabel = '' ;
            if isempty(speciesLabels)
                return
            end
            if isnumeric(speciesValue) || islogical(speciesValue)
                idx = round(double(speciesValue)) ;
                if isfinite(idx) && idx >= 1 && idx <= numel(speciesLabels)
                    speciesLabel = speciesLabels{idx} ;
                end
                return
            end
            speciesLabel = char(string(speciesValue)) ;
            if ~any(strcmp(speciesLabels, speciesLabel))
                speciesLabel = '' ;
            end
        end

        function speciesLabels = DW_getOptimizationSpeciesLabels(obj)
            RS = obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', []) ;
            if isempty(RS) || ~isa(RS, 'ReactionSys') || RS.nComponents < 1
                speciesLabels = {} ;
                return
            end
            speciesLabels = obj.App.getReactionComponentLabels(RS) ;
        end

        function defaults = DW_getOptimizationDefaultConstraintSpecies(obj, metricLabels, speciesLabels)
            defaults = cell(size(metricLabels)) ;
            if isempty(speciesLabels)
                defaults(:) = {'CA'} ;
                return
            end
            keyIdx = obj.DW_getOptimizationSelectorIndex(obj.DesignUI.Optimization.KeyReactantDropdown) ;
            desiredIdx = obj.DW_getOptimizationSelectorIndex(obj.DesignUI.Optimization.DesiredProductDropdown) ;
            for i = 1:numel(metricLabels)
                switch metricLabels{i}
                    case 'Conversion'
                        idx = keyIdx ;
                    otherwise
                        idx = desiredIdx ;
                end
                idx = min(max(idx, 1), numel(speciesLabels)) ;
                defaults{i} = speciesLabels{idx} ;
            end
        end

        function value = DW_defaultOptimizationConstraintValue(~, metricLabel)
            switch metricLabel
                case 'Conversion'
                    value = 0.5 ;
                case 'Selectivity'
                    value = 0.5 ;
                case 'Yield'
                    value = 0.2 ;
                otherwise
                    value = 0 ;
            end
        end

        function idx = DW_getOptimizationSelectorIndex(obj, dropdown)
            speciesLabels = obj.DW_getOptimizationSpeciesLabels() ;
            if isempty(dropdown) || ~isvalid(dropdown) || isempty(speciesLabels)
                idx = 1 ;
                return
            end
            idx = find(strcmp(speciesLabels, char(string(dropdown.Value))), 1) ;
            if isempty(idx)
                idx = 1 ;
            end
        end

        function DW_applyOptimizationSelectorSnapshot(obj, optSnapshot)
            speciesLabels = obj.DW_getOptimizationSpeciesLabels() ;
            if isempty(speciesLabels)
                return
            end
            keyLabel = obj.DW_resolveOptimizationSpeciesLabel( ...
                obj.App.getStructField(optSnapshot, 'keyReactant', speciesLabels{1}), speciesLabels) ;
            desiredLabel = obj.DW_resolveOptimizationSpeciesLabel( ...
                obj.App.getStructField(optSnapshot, 'desiredProduct', speciesLabels{min(2, numel(speciesLabels))}), speciesLabels) ;
            byproductLabel = obj.DW_resolveOptimizationSpeciesLabel( ...
                obj.App.getStructField(optSnapshot, 'byproduct', speciesLabels{min(max(numel(speciesLabels), 1), numel(speciesLabels))}), speciesLabels) ;
            if isempty(keyLabel)
                keyLabel = speciesLabels{1} ;
            end
            if isempty(desiredLabel)
                desiredLabel = speciesLabels{min(2, numel(speciesLabels))} ;
            end
            if isempty(byproductLabel)
                byproductLabel = speciesLabels{min(max(numel(speciesLabels), 1), numel(speciesLabels))} ;
            end
            obj.DesignUI.Optimization.KeyReactantDropdown.Value = keyLabel ;
            obj.DesignUI.Optimization.DesiredProductDropdown.Value = desiredLabel ;
            obj.DesignUI.Optimization.ByproductDropdown.Value = byproductLabel ;
        end

        function DW_handleOptimizationSetupChanged(obj)
            obj.DesignState.lastSolutions.optimizationResult = [] ;
            obj.DW_refreshOptimization() ;
        end

        function DW_handleOptimizationObjectiveChanged(obj)
            obj.DW_refreshOptimizationConstraintTable(true) ;
            obj.DW_handleOptimizationSetupChanged() ;
        end

        function DW_handleOptimizationConstraintEdit(obj, src, event)
            if ~iscell(src.Data) || ~isstruct(src.UserData) || ...
                    obj.App.getStructField(src.UserData, 'isPlaceholder', false)
                src.Data{event.Indices(1), event.Indices(2)} = event.PreviousData ;
                obj.App.updateStatus('Load a ReactionSys before editing optimization constraints') ;
                return
            end
            obj.DesignState.lastSolutions.optimizationResult = [] ;
            obj.DW_refreshOptimizationContext() ;
            obj.DW_refreshOptimization() ;
        end

        function basis = DW_getOptimizationActiveBasis(~, ~, ~)
            basis = 'concentration' ;
        end

        function tf = DW_familyNeedsBoundary(~, family)
            tf = strcmp(char(string(family)), 'Axial Dispersion') ;
        end

        function family = DW_mapLegacyFitFamily(~, family)
            family = char(string(family)) ;
            switch family
                case 'Search best family'
                    family = 'Tanks-in-Series' ;
                case 'PFR + CSTR'
                    family = 'PFR + CSTR (series, dead volume)' ;
                case 'CSTR + Dead Volume'
                    family = 'CSTR (dead volume)' ;
                case 'CSTR + Bypass'
                    family = 'CSTR + Bypass (dead volume)' ;
                case 'CSTR + Dead Volume + Bypass'
                    family = 'CSTR + Bypass (dead volume)' ;
            end
        end

        function result = DW_normalizeFitResultFamilies(obj, result)
            if isempty(result) || ~isstruct(result)
                return
            end
            if isfield(result, 'family')
                result.family = obj.DW_mapLegacyFitFamily(result.family) ;
            end
            if isfield(result, 'searchBestFamily')
                result.searchBestFamily = obj.DW_mapLegacyFitFamily(result.searchBestFamily) ;
            end
            if isfield(result, 'searchResults') && isstruct(result.searchResults)
                for i = 1:numel(result.searchResults)
                    if isfield(result.searchResults(i), 'family')
                        result.searchResults(i).family = obj.DW_mapLegacyFitFamily(result.searchResults(i).family) ;
                    end
                end
            end
            if isfield(result, 'searchEntries') && isstruct(result.searchEntries)
                for i = 1:numel(result.searchEntries)
                    if isfield(result.searchEntries(i), 'family')
                        result.searchEntries(i).family = obj.DW_mapLegacyFitFamily(result.searchEntries(i).family) ;
                    end
                    if isfield(result.searchEntries(i), 'displayName')
                        result.searchEntries(i).displayName = obj.DW_mapLegacyFitFamily(result.searchEntries(i).displayName) ;
                    end
                end
            end
        end

        function flowRate = DW_getFitFlowRate(obj)
            flowRate = [] ;
            if isempty(obj.App.RTD_QvField) || ~isvalid(obj.App.RTD_QvField)
                return
            end
            try
                flowRate = obj.App.readInputField(obj.App.RTD_QvField) ;
            catch
                flowRate = [] ;
            end
        end

        function DW_setVisiblePair(~, labelHandle, controlHandle, isVisible)
            state = 'off' ;
            if isVisible
                state = 'on' ;
            end
            if ~isempty(labelHandle) && isvalid(labelHandle)
                labelHandle.Visible = state ;
            end
            if ~isempty(controlHandle) && isvalid(controlHandle)
                controlHandle.Visible = state ;
            end
            if ~isempty(controlHandle) && isvalid(controlHandle) && isprop(controlHandle, 'Enable')
                controlHandle.Enable = state ;
            end
            if ~isempty(controlHandle) && isvalid(controlHandle)
                userData = controlHandle.UserData ;
                if isstruct(userData) && isfield(userData, 'unitDropdown')
                    dd = userData.unitDropdown ;
                    if ~isempty(dd) && isvalid(dd)
                        dd.Visible = state ;
                        dd.Enable = state ;
                    end
                end
            end
        end

        function config = DW_collectFitConstraintConfig(obj, includeConstraints)
            if nargin < 2
                includeConstraints = true ;
            end
            config = struct('referenceTau', [], 'totalVolume', [], 'constraints', struct('variable', {}, 'lowerBound', {}, 'upperBound', {})) ;
            if ~includeConstraints
                return
            end
            state = obj.DW_getFitConstraintState() ;
            defs = obj.DW_fitConstraintDefinitions() ;
            family = obj.DesignUI.Fit.FamilyDropdown.Value ;
            relevant = obj.DW_relevantFitConstraintVariables(family) ;
            activeScalarKeys = {} ;
            constraints = struct('variable', {}, 'lowerBound', {}, 'upperBound', {}) ;
            for i = 1:numel(defs)
                if ~any(strcmp(defs(i).key, relevant))
                    continue
                end
                if ~logical(state(i).use)
                    continue
                end
                if strcmp(defs(i).mode, 'scalar')
                    if ~isfinite(state(i).minSI) || state(i).minSI <= 0
                        error('Enter a positive value for %s.', defs(i).label) ;
                    end
                    activeScalarKeys{end + 1} = defs(i).key ; %#ok<AGROW>
                    switch defs(i).key
                        case 'referenceTau'
                            config.referenceTau = state(i).minSI ;
                        case 'totalVolume'
                            config.totalVolume = state(i).minSI ;
                    end
                    continue
                end

                lb = state(i).minSI ;
                ub = state(i).maxSI ;
                if ~isfinite(lb) || ~isfinite(ub)
                    error('Enter both Min and Max for %s.', defs(i).label) ;
                end
                if ~(lb < ub)
                    error('Min must be smaller than Max for %s.', defs(i).label) ;
                end
                if any(strcmp(defs(i).category, {'time', 'volume'})) && (lb <= 0 || ub <= 0)
                    error('%s requires positive bounds.', defs(i).label) ;
                end
                if strcmp(defs(i).key, 'N') && (lb <= 0 || ub <= 0)
                    error('N requires positive bounds.') ;
                end
                if strcmp(defs(i).key, 'Bo') && (lb <= 0 || ub <= 0)
                    error('Bo requires positive bounds.') ;
                end
                if strcmp(defs(i).category, 'fraction') && (lb < 0 || ub > 1)
                    error('%s must stay inside the physical range [0, 1].', defs(i).label) ;
                end
                constraints(end + 1) = struct( ... %#ok<AGROW>
                    'variable', defs(i).key, ...
                    'lowerBound', lb, ...
                    'upperBound', ub) ;
            end
            if numel(activeScalarKeys) > 1
                error('Ref. tau_total and Total volume are mutually exclusive. Activate only one of them.') ;
            end
            config.constraints = constraints ;
        end

        function DW_handleFitConstraintTableEdit(obj, src, event)
            if ~isstruct(src.UserData) || (isfield(src.UserData, 'isRendering') && src.UserData.isRendering)
                return
            end
            defs = src.UserData.definitions ;
            state = src.UserData.state ;
            relevantRows = src.UserData.relevantRows ;
            rowIndices = src.UserData.rowIndices ;
            localRowIdx = event.Indices(1) ;
            rowIdx = rowIndices(localRowIdx) ;
            colIdx = event.Indices(2) ;
            def = defs(rowIdx) ;

            if ~any(relevantRows == rowIdx)
                src.Data{localRowIdx, colIdx} = event.PreviousData ;
                obj.App.updateStatus('That fit variable is inactive for the selected family') ;
                return
            end

            switch colIdx
                case 1
                    state(rowIdx).use = logical(src.Data{localRowIdx, 1}) ;
                    if strcmp(def.mode, 'scalar') && state(rowIdx).use
                        for otherKey = {'referenceTau', 'totalVolume'}
                            otherIdx = obj.DW_findFitConstraintRow(otherKey{1}) ;
                            if otherIdx ~= rowIdx
                                state(otherIdx).use = false ;
                            end
                        end
                    end
                    if strcmp(def.key, 'referenceTau')
                        obj.DW_markReferenceTauEdited() ;
                    end
                case 3
                    parsedValue = obj.DW_parseFitConstraintDisplayValue(def.category, src.Data{localRowIdx, 3}) ;
                    state(rowIdx).minSI = parsedValue ;
                    state(rowIdx).manual = true ;
                    if strcmp(def.key, 'referenceTau')
                        obj.DW_markReferenceTauEdited() ;
                    end
                case 4
                    parsedValue = obj.DW_parseFitConstraintDisplayValue(def.category, src.Data{localRowIdx, 4}) ;
                    state(rowIdx).maxSI = parsedValue ;
                    state(rowIdx).manual = true ;
            end

            obj.DW_setFitConstraintState(state) ;
            obj.DW_refreshFitConstraintTable() ;
        end

        function DW_refreshFitContext(obj)
            obj.DW_syncDefaultReferenceTau() ;
            family = obj.DesignUI.Fit.FamilyDropdown.Value ;
            showBoundary = obj.DW_familyNeedsBoundary(family) ;
            showSearchSelector = ~isempty(obj.DesignState.fitResult) && strcmp(obj.App.getStructField(obj.DesignState.fitResult, 'mode', 'single'), 'search') ;
            obj.DW_setVisiblePair(obj.DesignUI.Fit.BoundaryLabel, obj.DesignUI.Fit.BoundaryDropdown, showBoundary) ;
            obj.DW_refreshFitConstraintTable() ;
            if isfield(obj.DesignUI.Fit, 'SetupGrid') && ~isempty(obj.DesignUI.Fit.SetupGrid) && isvalid(obj.DesignUI.Fit.SetupGrid)
                rowHeights = {'fit','fit',0,180,82,34,34,'fit',0} ;
                if showBoundary
                    rowHeights{3} = 'fit' ;
                end
                if showSearchSelector
                    rowHeights{9} = '1x' ;
                end
                obj.DesignUI.Fit.SetupGrid.RowHeight = rowHeights ;
            end
            if isfield(obj.DesignUI.Fit, 'FamilySearchList') && ~isempty(obj.DesignUI.Fit.FamilySearchList) && isvalid(obj.DesignUI.Fit.FamilySearchList)
                obj.DesignUI.Fit.FamilySearchList.Visible = obj.ternary(showSearchSelector, 'on', 'off') ;
                obj.DesignUI.Fit.FamilySearchList.Enable = obj.ternary(showSearchSelector, 'on', 'off') ;
                parentGrid = obj.DesignUI.Fit.FamilySearchList.Parent ;
                if ~isempty(parentGrid) && isvalid(parentGrid)
                    parentGrid.Visible = obj.ternary(showSearchSelector, 'on', 'off') ;
                end
            end
        end

        function DW_refreshReactiveContext(obj)
            obj.DW_syncReactiveVariableNameDefaults() ;
            RS = obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', []) ;
            hasRS = ~isempty(RS) && isa(RS, 'ReactionSys') ;
            obj.DesignUI.Reactive.KeyComponentDropdown.Enable = obj.ternary(hasRS, 'on', 'off') ;
            obj.DesignUI.Reactive.DesiredProductDropdown.Enable = obj.ternary(hasRS, 'on', 'off') ;
            obj.DesignUI.Reactive.ByproductDropdown.Enable = obj.ternary(hasRS, 'on', 'off') ;
            if ~hasRS
                return
            end

            nComp = max(RS.nComponents, 1) ;
            obj.DesignUI.Reactive.KeyComponentDropdown.Enable = obj.ternary(nComp >= 1, 'on', 'off') ;
            obj.DesignUI.Reactive.DesiredProductDropdown.Enable = obj.ternary(nComp >= 2, 'on', 'off') ;
            obj.DesignUI.Reactive.ByproductDropdown.Enable = obj.ternary(nComp >= 3, 'on', 'off') ;
        end

        function DW_syncReactiveVariableNameDefaults(obj)
            rsLoaded = ~isempty(obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', [])) ;
            feedLoaded = ~isempty(obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', [])) ;

            if ~rsLoaded && ~isempty(obj.App.RTD_RSNameField) && isvalid(obj.App.RTD_RSNameField)
                rtdRSName = strtrim(char(string(obj.App.RTD_RSNameField.Value))) ;
                currentRSName = strtrim(char(string(obj.DesignUI.Reactive.RSNameField.Value))) ;
                if ~isempty(rtdRSName) && (isempty(currentRSName) || strcmp(currentRSName, 'RS'))
                    obj.DesignUI.Reactive.RSNameField.Value = rtdRSName ;
                end
            end

            if ~feedLoaded && ~isempty(obj.App.RTD_StreamNameField) && isvalid(obj.App.RTD_StreamNameField)
                rtdStreamName = strtrim(char(string(obj.App.RTD_StreamNameField.Value))) ;
                currentStreamName = strtrim(char(string(obj.DesignUI.Reactive.StreamNameField.Value))) ;
                if ~isempty(rtdStreamName) && (isempty(currentStreamName) || strcmp(currentStreamName, 'Feed'))
                    obj.DesignUI.Reactive.StreamNameField.Value = rtdStreamName ;
                end
            end
        end

        function txt = DW_getReactiveMetricFormulaText(obj) %#ok<MANU>
            txt = ['$Selectivity = \frac{C_{\mathrm{desired}}}{C_{\mathrm{in,key}} - C_{\mathrm{out,key}}}' ...
                '\qquad Yield = \frac{C_{\mathrm{desired}}}{C_{\mathrm{in,key}}}$'] ;
        end

        function DW_applyOptimizationTableStyles(obj)
            table = obj.DesignUI.Optimization.DecisionTable ;
            try
                removeStyle(table) ;
            catch
            end
            if isempty(table) || ~isvalid(table) || ~isstruct(table.UserData)
                return
            end
            inactiveRows = obj.App.getStructField(table.UserData, 'inactiveRows', []) ;
            try
                if isempty(inactiveRows)
                    return
                end
                style = uistyle('BackgroundColor', [0.94 0.94 0.94], 'FontColor', [0.45 0.45 0.45]) ;
                addStyle(table, style, 'row', inactiveRows) ;
            catch
            end
        end

        function DW_setOptimizationDropdownEnabled(~, labelHandle, dropdownHandle, isEnabled)
            labelColor = [0.15 0.15 0.15] ;
            dropdownState = 'on' ;
            if ~isEnabled
                labelColor = [0.55 0.55 0.55] ;
                dropdownState = 'off' ;
            end
            if ~isempty(labelHandle) && isvalid(labelHandle)
                labelHandle.FontColor = labelColor ;
            end
            if ~isempty(dropdownHandle) && isvalid(dropdownHandle)
                dropdownHandle.Enable = dropdownState ;
            end
        end

        function DW_refreshOptimizationContext(obj)
            table = obj.DesignUI.Optimization.DecisionTable ;
            if isempty(table) || ~isvalid(table)
                return
            end
            obj.DesignUI.Optimization.InputUnitsNotice.Text = obj.DW_buildOptimizationInputUnitNotice() ;

            objective = obj.DesignUI.Optimization.ObjectiveDropdown.Value ;
            hasSpecies = ~isempty(obj.DW_getOptimizationSpeciesLabels()) ;
            showKey = strcmp(objective, 'Max conversion') || any(strcmp(objective, {'Max selectivity', 'Max yield'})) ;
            showDesired = any(strcmp(objective, {'Max selectivity', 'Max yield', 'Max outlet concentration'})) ;
            showByproduct = strcmp(objective, 'Min outlet concentration') ;
            obj.DW_setOptimizationDropdownEnabled(obj.DesignUI.Optimization.KeyReactantLabel, ...
                obj.DesignUI.Optimization.KeyReactantDropdown, showKey && hasSpecies) ;
            obj.DW_setOptimizationDropdownEnabled(obj.DesignUI.Optimization.DesiredProductLabel, ...
                obj.DesignUI.Optimization.DesiredProductDropdown, showDesired && hasSpecies) ;
            obj.DW_setOptimizationDropdownEnabled(obj.DesignUI.Optimization.ByproductLabel, ...
                obj.DesignUI.Optimization.ByproductDropdown, showByproduct && hasSpecies) ;

            userData = table.UserData ;
            if ~isstruct(userData) || obj.App.getStructField(userData, 'isPlaceholder', false)
                if ~isstruct(userData)
                    userData = struct() ;
                end
                if ~isfield(userData, 'inactiveRows')
                    userData.inactiveRows = 1:size(table.Data, 1) ;
                end
                table.UserData = userData ;
                obj.DW_applyOptimizationTableStyles() ;
                obj.DesignUI.Optimization.RunButton.Enable = 'off' ;
                return
            end

            data = table.Data ;
            defs = obj.App.getStructField(userData, 'definitions', struct([])) ;
            if size(data, 1) ~= numel(defs)
                obj.DesignUI.Optimization.RunButton.Enable = 'off' ;
                return
            end
            activeBasis = obj.DW_getOptimizationActiveBasis(defs, data) ;
            inactiveMask = false(1, numel(defs)) ;
            table.Data = data ;
            userData.inactiveRows = find(inactiveMask) ;
            userData.activeBasis = activeBasis ;
            table.UserData = userData ;
            obj.DW_applyOptimizationTableStyles() ;
            activeRows = arrayfun(@(i) logical(data{i, 1}), 1:size(data, 1)) ;
            hasRS = ~isempty(obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', [])) ;
            hasFeed = ~isempty(obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', [])) ;
            obj.DesignUI.Optimization.RunButton.Enable = obj.ternary(any(activeRows) && hasRS && hasFeed, 'on', 'off') ;
        end

        function DW_handleDecisionTableEdit(obj, src, event)
            if ~isstruct(src.UserData) || obj.App.getStructField(src.UserData, 'isPlaceholder', false)
                src.Data{event.Indices(1), event.Indices(2)} = event.PreviousData ;
                obj.App.updateStatus('Load a Feed Stream before editing optimization variables') ;
                return
            end
            defs = obj.App.getStructField(src.UserData, 'definitions', struct([])) ;
            rowIdx = event.Indices(1) ;
            if rowIdx > numel(defs)
                src.Data{rowIdx, event.Indices(2)} = event.PreviousData ;
                return
            end
            colIdx = event.Indices(2) ;
            if colIdx >= 3
                currentValue = double(src.Data{rowIdx, colIdx}) ;
                if ~isfinite(currentValue)
                    src.Data{rowIdx, colIdx} = event.PreviousData ;
                    obj.App.updateStatus('Optimization bounds must be finite numeric values') ;
                    return
                end
            end
            inputUnit = obj.DW_getOptimizationInputConcentrationUnit() ;
            lowerValueSI = obj.DW_convertOptimizationInputToSI(double(src.Data{rowIdx, 3}), defs(rowIdx), inputUnit) ;
            upperValueSI = obj.DW_convertOptimizationInputToSI(double(src.Data{rowIdx, 4}), defs(rowIdx), inputUnit) ;
            if lowerValueSI > upperValueSI
                src.Data{rowIdx, 4} = src.Data{rowIdx, 3} ;
            end
            obj.DesignState.lastSolutions.optimizationResult = [] ;
            obj.DW_refreshOptimizationContext() ;
            obj.DW_refreshOptimization() ;
        end

        function out = ternary(~, condition, trueValue, falseValue)
            if condition
                out = trueValue ;
            else
                out = falseValue ;
            end
        end

        function DW_refreshAll(obj)
            obj.DW_refreshFitContext() ;
            obj.DW_refreshReactiveContext() ;
            obj.DW_refreshOptimizationContext() ;
            obj.DW_refreshFit() ;
            obj.DW_refreshReactive() ;
            obj.DW_refreshOptimization() ;
        end

        function DW_refreshFitSearchSelector(obj, result)
            if isempty(obj.DesignUI.Fit.FamilySearchList) || ~isvalid(obj.DesignUI.Fit.FamilySearchList)
                return
            end
            familyNames = {result.searchResults.family} ;
            listbox = obj.DesignUI.Fit.FamilySearchList ;
            previousSelection = obj.App.captureListboxSelection(listbox) ;
            listbox.Items = familyNames ;
            listbox.ItemsData = 1:numel(familyNames) ;
            pending = [] ;
            if isstruct(listbox.UserData) && isfield(listbox.UserData, 'pendingSelection')
                pending = listbox.UserData.pendingSelection ;
            end
            if isempty(pending)
                pending = previousSelection ;
            end
            if isempty(pending)
                pending = obj.App.getStructField(result, 'searchSelection', 1) ;
            end
            obj.App.restoreListboxSelection(listbox, pending) ;
            if isempty(listbox.Value) && ~isempty(listbox.ItemsData)
                listbox.Value = listbox.ItemsData(1) ;
            end
            listbox.UserData = struct('familyNames', {familyNames}, 'pendingSelection', []) ;
        end

        function DW_handleFitSearchSelection(obj)
            result = obj.DesignState.fitResult ;
            if isempty(result) || ~strcmp(obj.App.getStructField(result, 'mode', 'single'), 'search')
                return
            end
            obj.DW_refreshFitSearchPlot(result) ;
        end

        function DW_refreshFitSearchPlot(obj, result)
            timeDD = obj.App.getDisplayControl('DesignFit', 'time') ;
            selectedIdx = obj.App.captureListboxSelection(obj.DesignUI.Fit.FamilySearchList) ;
            if isempty(selectedIdx)
                selectedIdx = obj.App.getStructField(result, 'searchSelection', 1) ;
                if ~isempty(obj.DesignUI.Fit.FamilySearchList.ItemsData)
                    obj.App.restoreListboxSelection(obj.DesignUI.Fit.FamilySearchList, selectedIdx) ;
                end
            end
            selectedIdx = selectedIdx(selectedIdx >= 1 & selectedIdx <= numel(result.searchResults)) ;
            if isempty(selectedIdx)
                selectedIdx = 1 ;
            end
            cla(obj.DesignUI.Fit.CompareAxes) ;
            inputT = obj.App.convertOutputVectorFromTime('time', result.inputRTD.t, timeDD) ;
            inputE = obj.App.convertOutputVectorFromTime('timeInverse', result.inputRTD.Et, timeDD) ;
            plot(obj.DesignUI.Fit.CompareAxes, inputT, inputE, 'k-', 'LineWidth', 1.4) ;
            hold(obj.DesignUI.Fit.CompareAxes, 'on') ;
            legendEntries = {'Input'} ;
            colors = lines(max(numel(selectedIdx), 1)) ;
            for i = 1:numel(selectedIdx)
                fitItem = result.searchResults(selectedIdx(i)) ;
                fittedT = obj.App.convertOutputVectorFromTime('time', fitItem.fittedRTD.t, timeDD) ;
                fittedE = obj.App.convertOutputVectorFromTime('timeInverse', fitItem.fittedRTD.Et, timeDD) ;
                plot(obj.DesignUI.Fit.CompareAxes, fittedT, fittedE, '--', ...
                    'LineWidth', 1.2, 'Color', colors(i, :)) ;
                legendEntries{end + 1} = fitItem.family ; %#ok<AGROW>
            end
            hold(obj.DesignUI.Fit.CompareAxes, 'off') ;
            legend(obj.DesignUI.Fit.CompareAxes, legendEntries, 'Location', 'best') ;
            grid(obj.DesignUI.Fit.CompareAxes, 'on') ;
            obj.DW_applyFitAxesLabels('Input vs fitted E(t) by family') ;
        end

        function clearMultiSelectListbox(~, listbox)
            if isempty(listbox) || ~isvalid(listbox)
                return
            end
            try
                listbox.Value = {} ;
            catch
            end
            listbox.Items = {} ;
            if isprop(listbox, 'ItemsData')
                listbox.ItemsData = [] ;
            end
        end

        function DW_markReferenceTauEdited(obj)
            table = obj.DW_getPrimaryFitConstraintTable() ;
            if isempty(table) || ~isvalid(table) || ~isstruct(table.UserData)
                return
            end
            userData = table.UserData ;
            if ~isstruct(userData)
                return
            end
            if isfield(userData, 'suspendReferenceTauTracking') && userData.suspendReferenceTauTracking
                return
            end
            state = obj.DW_getFitConstraintState() ;
            idx = obj.DW_findFitConstraintRow('referenceTau') ;
            state(idx).manual = true ;
            state(idx).defaultInitialized = true ;
            obj.DW_setFitConstraintState(state) ;
        end

        function DW_syncDefaultReferenceTau(obj)
            state = obj.DW_getFitConstraintState() ;
            idx = obj.DW_findFitConstraintRow('referenceTau') ;
            if isempty(idx)
                return
            end
            if state(idx).manual
                return
            end

            defaultTauSI = 1 ;
            if ~isempty(obj.App.rtd) && isa(obj.App.rtd, 'RTD') && ~isempty(obj.App.rtd.tau) && isfinite(obj.App.rtd.tau) && obj.App.rtd.tau > 0
                defaultTauSI = ceil(obj.App.rtd.tau) ;
            end

            state(idx).minSI = defaultTauSI ;
            state(idx).defaultInitialized = true ;
            state(idx).defaultValueSI = defaultTauSI ;
            state(idx).manual = false ;
            obj.DW_setFitConstraintState(state) ;
        end

        function DW_refreshChemicalSelectors(obj)
            RS = obj.App.getStructField(obj.DesignState.reactionSpec, 'rs', []) ;
            if isempty(RS)
                obj.DW_refreshOptimizationConstraintTable(false) ;
                obj.DW_refreshReactiveContext() ;
                obj.DW_refreshOptimizationContext() ;
                return
            end
            nComp = RS.nComponents ;
            labels = obj.App.getReactionComponentLabels(RS) ;
            itemsData = 1:nComp ;
            obj.DesignUI.Reactive.KeyComponentDropdown.Items = labels ;
            obj.DesignUI.Reactive.KeyComponentDropdown.ItemsData = itemsData ;
            obj.DesignUI.Reactive.DesiredProductDropdown.Items = labels ;
            obj.DesignUI.Reactive.DesiredProductDropdown.ItemsData = itemsData ;
            obj.DesignUI.Reactive.ByproductDropdown.Items = labels ;
            obj.DesignUI.Reactive.ByproductDropdown.ItemsData = itemsData ;
            obj.DesignUI.Optimization.KeyReactantDropdown.Items = labels ;
            obj.DesignUI.Optimization.DesiredProductDropdown.Items = labels ;
            obj.DesignUI.Optimization.ByproductDropdown.Items = labels ;

            keyComponentIndex = obj.DW_resolveReactiveKeyComponentIndex(RS, ...
                obj.DesignState.reactionSpec.keyComponentIndex) ;
            obj.DesignState.reactionSpec.keyComponentIndex = keyComponentIndex ;
            obj.DesignUI.Reactive.KeyComponentDropdown.Value = keyComponentIndex ;
            obj.DesignUI.Reactive.DesiredProductDropdown.Value = min(max(obj.DesignState.reactionSpec.desiredProductIndex, 1), nComp) ;
            obj.DesignUI.Reactive.ByproductDropdown.Value = min(max(obj.DesignState.reactionSpec.byproductIndex, 1), nComp) ;
            obj.DesignUI.Optimization.KeyReactantDropdown.Value = labels{keyComponentIndex} ;
            obj.DesignUI.Optimization.DesiredProductDropdown.Value = labels{min(max(obj.DesignState.reactionSpec.desiredProductIndex, 1), nComp)} ;
            obj.DesignUI.Optimization.ByproductDropdown.Value = labels{min(max(obj.DesignState.reactionSpec.byproductIndex, 1), nComp)} ;
            obj.DW_refreshOptimizationConstraintTable(true) ;
            obj.DW_refreshReactiveContext() ;
            obj.DW_refreshOptimizationContext() ;
        end

        function keyComponentIndex = DW_resolveReactiveKeyComponentIndex(obj, RS, currentIndex)
            nComp = RS.nComponents ;
            keyComponentIndex = min(max(currentIndex, 1), nComp) ;
            feedStream = obj.App.getStructField(obj.DesignState.reactionSpec, 'feedStream', []) ;
            if isempty(feedStream) || ~isa(feedStream, 'Stream')
                return
            end

            feedConcentration = feedStream.concentration(:)' ;
            if numel(feedConcentration) ~= nComp
                return
            end

            functionalIndices = obj.App.getFunctionalReactantIndices(RS, feedConcentration) ;
            if isempty(functionalIndices)
                return
            end
            if ~any(functionalIndices == keyComponentIndex)
                keyComponentIndex = functionalIndices(1) ;
            end
        end

        function label = getComponentLabel(obj, RS, idx)
            label = obj.App.getComponentLabels(idx) ;
            label = label{end} ;
            try
                if ~isempty(RS.componentNames) && numel(RS.componentNames) >= idx
                    label = char(string(RS.componentNames{idx})) ;
                end
            catch
            end
        end
    end
end
