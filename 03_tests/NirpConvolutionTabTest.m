classdef NirpConvolutionTabTest < matlab.uitest.TestCase
    % NirpConvolutionTabTest verifies the app integration of nirp.conv.
    % =========================================================================
    % Javier Berenguer Sabater
    % Created: October 9, 2026. Last update: December 2, 2026
    % =========================================================================

    properties
        App
        Figure
        Folder
        Root
    end

    methods (TestMethodSetup)
        function openHiddenApp(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            fixture = testCase.applyFixture(TemporaryFolderFixture) ;
            testCase.Folder = fixture.Folder ;
            testCase.Root = fullfile(fileparts(fileparts( ...
                mfilename('fullpath'))), '02_modules') ;
            testCase.App = NonIdealReactorApp('ProgressFcn',@(~,~) [], ...
                'Visible','off') ;
            figures = findall(groot, 'Type', 'Figure', ...
                'Name', 'RTD Analysis') ;
            testCase.Figure = figures(1) ;
            testCase.Figure.Visible = 'off' ;
            testCase.addTeardown(@() closeFigures()) ;
        end
    end

    methods (Test, TestTags = {'Interactive'})
        function tabIsSixthAfterDesignWorkspace(testCase)
            testCase.showInteractiveApp() ;
            group = findall(testCase.Figure, 'Type', 'uitabgroup') ;
            mainGroup = group(arrayfun(@(g) any(strcmp({g.Children.Title}, ...
                'RTD Analysis')), group)) ;
            titles = string({mainGroup(1).Children.Title}) ;
            convolutionIndex = find(titles == "Convolution", 1) ;
            designIndex = find(titles == "Design & Optimization", 1) ;
            testCase.verifyEqual(titles, ["RTD Analysis", "Prediction Models", ...
                "Tanks-in-Series", "Dispersion Model", ...
                "Design & Optimization", "Convolution"]) ;
            testCase.verifyEqual(convolutionIndex, designIndex + 1) ;
        end

        function activeConvolutionTabRoundTripsByTitle(testCase)
            testCase.showInteractiveApp() ;
            group = findall(testCase.Figure, 'Type', 'uitabgroup') ;
            mainGroup = group(arrayfun(@(g) any(strcmp({g.Children.Title}, ...
                'RTD Analysis')), group)) ;
            convolutionTab = mainGroup(1).Children(strcmp( ...
                {mainGroup(1).Children.Title}, 'Convolution')) ;
            mainGroup(1).SelectedTab = convolutionTab ;
            saved = fullfile(testCase.Folder, 'active-tab.mat') ;
            testCase.App.saveSessionToFile(saved, 'active-tab') ;
            mainGroup(1).SelectedTab = mainGroup(1).Children(1) ;

            testCase.App.loadSessionFromFile(saved) ;

            testCase.verifyEqual(mainGroup(1).SelectedTab.Title, 'Convolution') ;
        end

        function manualTableUsesAvailableEditorHeight(testCase)
            testCase.showInteractiveApp() ;
            tableControl = testCase.control('ConvTableCin') ;
            testCase.verifyEqual(tableControl.Parent.RowHeight{4}, '1x') ;
            testCase.verifyEqual(tableControl.Layout.Row, 4) ;
        end

        function functionButtonsMatchTablePositionBelowEditor(testCase)
            testCase.showInteractiveApp() ;
            tableControl = testCase.control('ConvTableCin') ;
            addButton = testCase.control('ConvAddRowCin') ;
            buttonsGrid = addButton.Parent ;
            testCase.verifyEqual(tableControl.Layout.Row, 4) ;
            testCase.verifyEqual(buttonsGrid.Layout.Row, 5) ;
            drawnow ;
            tableButtonPosition = buttonsGrid.Position ;

            testCase.choose(testCase.control('ConvSourceCin'), 'Function') ;
            functionTable = testCase.control('ConvFunctionTableCin') ;
            functionGrid = functionTable.Parent ;
            drawnow ;

            testCase.verifyEqual(functionGrid.Layout.Row, 4) ;
            testCase.verifyEqual(buttonsGrid.Layout.Row, 5) ;
            testCase.verifyEqual(buttonsGrid.Position, tableButtonPosition, 'AbsTol', 1) ;
            testCase.verifyGreaterThan(functionGrid.Position(2), buttonsGrid.Position(2)) ;
        end

        function modeShowsOnlyItsDescriptiveSignalTabs(testCase)
            testCase.showInteractiveApp() ;
            tabs = testCase.control('ConvSignalTabs') ;
            testCase.verifyEqual(sort(string({tabs.Children.Title})), ...
                sort(["Inlet signal Cᵢₙ(t)", "RTD E(t)"])) ;
            testCase.verifyEqual(char(testCase.control('ConvVerificationAxes').Visible), 'off') ;
            testCase.verifyEqual(char(testCase.control('ConvUseAsRTD').Visible), 'on') ;
            testCase.verifySubstring(testCase.control('ConvUseAsRTD').Text, 'C_out') ;

            testCase.selectMode('Deconvolution') ;
            testCase.verifyEqual(sort(string({tabs.Children.Title})), ...
                sort(["Inlet signal Cᵢₙ(t)", "Outlet signal Cₒᵤₜ(t)"])) ;
            testCase.verifyEqual(char(testCase.control('ConvVerificationAxes').Visible), 'on') ;
            testCase.verifyEqual(char(testCase.control('ConvUseAsRTD').Visible), 'on') ;
            testCase.verifyEqual(char(testCase.control('ConvUseAsRTD').Enable), 'off') ;
            testCase.verifySubstring(testCase.control('ConvUseAsRTD').Text, 'Ê(t)') ;
            testCase.verifyEqual(char(testCase.control('ConvSupportPanel').Visible), 'on') ;
        end

        function supportedTextUsesLatex(testCase)
            testCase.showInteractiveApp() ;
            testCase.verifyEqual(testCase.control('ConvDescriptionCin').Interpreter, 'latex') ;
            testCase.verifySubstring(testCase.control('ConvDescriptionCin').Text, ...
                'C_{\mathrm{in}}(t)') ;
            axesControl = testCase.control('ConvAxes') ;
            testCase.verifyEqual(axesControl.XLabel.Interpreter, 'latex') ;
            testCase.verifyEqual(axesControl.YLabel.Interpreter, 'latex') ;
            testCase.verifyEqual(axesControl.Title.Interpreter, 'latex') ;
            testCase.verifyEqual(testCase.control('ConvDiagnostics').Interpreter, 'latex') ;
            testCase.verifyEqual(testCase.control('ConvResultsDescription').Interpreter, 'latex') ;
        end

        function resultsAreHorizontalVisibleAndDescribedInBothModes(testCase)
            testCase.showInteractiveApp() ;
            testCase.Figure.Position = [100 100 1200 750] ;
            testCase.control('ConvTableCin').Data = [0 0; 1 1; 2 0] ;
            testCase.control('ConvTableE').Data = [0 0; 1 1; 2 0] ;
            testCase.press(testCase.control('ConvCompute')) ;
            testCase.verifyResultGeometry(2, 'tracer\ balance') ;

            testCase.selectMode('Deconvolution') ;
            testCase.control('ConvTableCin').Data = [0 0; 1 1; 2 0] ;
            testCase.control('ConvTableCout').Data = [0 0; 1 1; 2 0] ;
            testCase.press(testCase.control('ConvCompute')) ;
            testCase.verifyResultGeometry(6, 'residual') ;
        end

        function functionIsTheOnlyExpressionSource(testCase)
            testCase.showInteractiveApp() ;
            source = testCase.control('ConvSourceCin') ;
            testCase.verifyEqual(string(source.Items), ["Table" "Function"]) ;
            testCase.verifyFalse(any(string(source.Items) == "Piecewise")) ;
            testCase.verifyEmpty(findall(testCase.Figure, 'Tag', 'ConvFunctionCin')) ;
            testCase.verifyEmpty(findall(testCase.Figure, 'Tag', 'ConvFunctionStartCin')) ;
            testCase.verifyEmpty(findall(testCase.Figure, 'Tag', 'ConvFunctionEndCin')) ;
            testCase.verifyEmpty(findall(testCase.Figure, 'Tag', 'ConvFunctionStepCin')) ;
            testCase.choose(source, 'Function') ;
            description = testCase.control('ConvFunctionDescriptionCin') ;
            testCase.verifySubstring(description.Tooltip, 'one or more intervals') ;
            testCase.verifyEqual(char(testCase.control('ConvFunctionTableCin').Visible), 'on') ;
        end

        function oneIntervalFunctionUsesCommonStep(testCase)
            testCase.showInteractiveApp() ;
            testCase.setDropdown('ConvSourceCin', 'Function') ;
            testCase.control('ConvFunctionTableCin').Data = {0 2 't'} ;
            testCase.control('ConvTableE').Data = [0 0; 1 1; 2 0] ;
            testCase.control('ConvDt').Value = 1 ;

            testCase.press(testCase.control('ConvCompute')) ;

            result = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(result(:, 1).', 0:4, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(result(:, 2).', [0 0 1 2 0], 'AbsTol', 1e-12) ;
        end

        function twoIntervalFunctionUsesEveryExpression(testCase)
            testCase.showInteractiveApp() ;
            testCase.setDropdown('ConvSourceCin', 'Function') ;
            testCase.control('ConvFunctionTableCin').Data = ...
                {0 1 't'; 1 2 '2.*t'} ;
            testCase.control('ConvTableE').Data = [0 0; 1 1; 2 0] ;
            testCase.control('ConvDt').Value = 1 ;

            testCase.press(testCase.control('ConvCompute')) ;

            result = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(result(:, 1).', 0:4, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(result(:, 2).', [0 0 2 4 0], 'AbsTol', 1e-12) ;
        end

        function automaticStepUsesTableBeforeBuildingFunction(testCase)
            testCase.showInteractiveApp() ;
            testCase.selectMode('Deconvolution') ;
            testCase.setDropdown('ConvSourceCin', 'Function') ;
            testCase.control('ConvFunctionTableCin').Data = ...
                {4 13 't.*exp(-t./2)'} ;
            testCase.control('ConvTableCout').Data = ...
                [(4:13).', [.9 1.8 2.1 5.2 3.6 4.5 1.7 .8 .7 .5].'] ;
            testCase.control('ConvDt').Value = 1 ;
            testCase.press(testCase.control('ConvCompute')) ;
            expected = testCase.control('ConvResultTable').Data ;

            testCase.control('ConvDt').Value = 0 ;
            testCase.press(testCase.control('ConvCompute')) ;

            actual = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(actual, expected, 'AbsTol', 1e-12) ;
        end

        function automaticStepDefaultsAcrossFunctionDomain(testCase)
            testCase.showInteractiveApp() ;
            testCase.setDropdown('ConvSourceCin', 'Function') ;
            testCase.setDropdown('ConvSourceE', 'Function') ;
            testCase.control('ConvFunctionTableCin').Data = {0 2 '1'} ;
            testCase.control('ConvFunctionTableE').Data = {0 2 'exp(-t)'} ;
            testCase.control('ConvDt').Value = 0 ;

            testCase.press(testCase.control('ConvCompute')) ;

            testCase.verifyNotEmpty(testCase.control('ConvResultTable').Data) ;
            labels = findall(testCase.Figure, 'Type', 'uilabel') ;
            testCase.verifyTrue(any(contains(string({labels.Text}), ...
                'automatic default dt'))) ;
        end

        function topicExampleOneUsesAddedTableRows(testCase)
            testCase.showInteractiveApp() ;
            Cin = [0:4; 0 8 4 6 0].' ;
            E = [2:6; 0 .05 .5 .35 0].' ;
            testCase.press(testCase.control('ConvAddRowCin')) ;
            testCase.press(testCase.control('ConvAddRowCin')) ;
            testCase.press(testCase.control('ConvAddRowE')) ;
            testCase.press(testCase.control('ConvAddRowE')) ;
            testCase.typeTable('ConvTableCin', Cin) ;
            testCase.typeTable('ConvTableE', E) ;

            cinData = testCase.asCells(testCase.control('ConvTableCin').Data) ;
            eData = testCase.asCells(testCase.control('ConvTableE').Data) ;
            testCase.verifyTrue(all(cellfun( ...
                @(value) isnumeric(value) && isscalar(value), cinData), 'all')) ;
            testCase.verifyTrue(all(cellfun( ...
                @(value) isnumeric(value) && isscalar(value), eData), 'all')) ;
            testCase.verifyEqual(cell2mat(cinData), Cin) ;
            testCase.verifyEqual(cell2mat(eData), E) ;

            testCase.press(testCase.control('ConvCompute')) ;

            result = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(result(:, 1).', 2:10, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(result(:, 2).', ...
                [0 0 .4 4.2 5.1 4.4 2.1 0 0], 'AbsTol', 1e-12) ;
            resultsText = testCase.resultValue('$C_{\mathrm{out}}(t)$') ;
            testCase.verifySubstring(resultsText, ...
                '[0,\;0,\;0.4,\;4.2,\;5.1,\;4.4,\;2.1,\;0,\;0]') ;
            testCase.verifySubstring(resultsText, '\mathrm{mol/m^3}') ;
            testCase.verifyNotEmpty(testCase.resultValue( ...
                '$m_{\mathrm{out}}/(m_{\mathrm{in}}A_E)$')) ;
            testCase.verifyEqual(char(testCase.control('ConvResultLabel3').Visible), ...
                'off') ;
            testCase.verifyEqual(testCase.control('ConvResultTable').ColumnName{2}, ...
                'Cₒᵤₜ(t) [mol/m^3]') ;
            testCase.verifyEqual(char(testCase.control('ConvDiagnostics').Visible), 'off') ;

            axesControl = testCase.control('ConvAxes') ;
            meanLines = findall(axesControl, 'Type', 'ConstantLine') ;
            testCase.verifyNumElements(meanLines, 3) ;
            testCase.verifyEqual(sort([meanLines.Value]), ...
                sort([1.8889 4.3333 6.2222]), 'AbsTol', 5e-5) ;
            testCase.verifyEqual(string({meanLines.LineStyle}), repmat("--", 1, 3)) ;
            curves = findall(axesControl, 'Type', 'Line') ;
            testCase.verifyEqual(sort(vertcat(meanLines.Color), 1), ...
                sort(vertcat(curves.Color), 1), 'AbsTol', 1e-12) ;

            testCase.choose(testCase.control('ConvOutputTimeUnit'), 'min') ;

            minuteLines = findall(axesControl, 'Type', 'ConstantLine') ;
            testCase.verifyNumElements(minuteLines, 3) ;
            testCase.verifyEqual(sort([minuteLines.Value]), ...
                sort([1.8889 4.3333 6.2222] / 60), 'AbsTol', 1e-6) ;
        end

        function excelImportMatchesRTDAnalysisAndStoresNumbers(testCase)
            testCase.showInteractiveApp() ;
            imported = [0 0; 1 8; 2 4; 3 6; 4 0] ;
            file = fullfile(testCase.Folder, 'tracer.xlsx') ;
            writematrix(imported, file) ;

            button = testCase.control('ConvImportCin') ;
            testCase.verifyEqual(button.Text, 'Import Experimental Data') ;
            button.UserData = file ;
            testCase.press(button) ;

            data = testCase.control('ConvTableCin').Data ;
            testCase.verifyClass(data, 'double') ;
            testCase.verifyEqual(data, imported) ;
        end

        function removeRowUsesSelectionAndKeepsOneRow(testCase)
            testCase.showInteractiveApp() ;
            tableControl = testCase.control('ConvTableCin') ;
            testCase.press(testCase.control('ConvAddRowCin')) ;
            testCase.type(tableControl, [2 1], '17') ;
            testCase.press(testCase.control('ConvRemoveRowCin')) ;
            testCase.verifySize(tableControl.Data, [3 2]) ;
            containsSeventeen = cellfun(@(v) isequal(v, 17) || isequal(v, '17'), ...
                testCase.asCells(tableControl.Data)) ;
            testCase.verifyFalse(any(containsSeventeen, 'all')) ;
            testCase.press(testCase.control('ConvRemoveRowCin')) ;
            testCase.press(testCase.control('ConvRemoveRowCin')) ;
            testCase.press(testCase.control('ConvRemoveRowCin')) ;
            testCase.verifySize(tableControl.Data, [1 2]) ;

            testCase.choose(testCase.control('ConvSourceCin'), 'Function') ;
            testCase.press(testCase.control('ConvAddRowCin')) ;
            functionTable = testCase.control('ConvFunctionTableCin') ;
            testCase.verifySize(functionTable.Data, [4 3]) ;
            testCase.press(testCase.control('ConvRemoveRowCin')) ;
            testCase.verifySize(functionTable.Data, [3 3]) ;
        end

        function modelCstrAndCurrentRTDAreAvailable(testCase)
            testCase.showInteractiveApp() ;
            testCase.control('ConvTableCin').Data = [0:10; ones(1, 11)].' ;
            testCase.setDropdown('ConvSourceE', 'Model') ;
            testCase.setDropdown('ConvModelE', 'CSTR') ;
            testCase.control('ConvTauE').Value = 5 ;
            testCase.press(testCase.control('ConvCompute')) ;
            lines = findall(testCase.control('ConvAxes'), 'Type', 'Line') ;
            eLine = lines(strcmp({lines.DisplayName}, '$E(t)$')) ;
            expected = nirp.conv.fromRTD(RTD.ideal_cstr(5), 1) ;
            testCase.verifyEqual(eLine.YData, expected.C, 'AbsTol', 1e-12) ;

            testCase.App.loadSessionFromFile(fullfile(testCase.Root, 'saves', 'SE51.mat')) ;
            copiedSession = fullfile(testCase.Folder, 'se51-copy.mat') ;
            testCase.App.saveSessionToFile(copiedSession, 'se51-copy') ;
            stored = load(copiedSession, 'sessionData') ;
            expectedRTD = RTD(stored.sessionData.shared.rtd.t, ...
                stored.sessionData.shared.rtd.Et) ;
            testCase.control('ConvTableCin').Data = [0:10; ones(1, 11)].' ;
            testCase.setDropdown('ConvSourceE', 'RTD from tab 1') ;
            testCase.press(testCase.control('ConvCompute')) ;
            lines = findall(testCase.control('ConvAxes'), 'Type', 'Line') ;
            eLine = lines(strcmp({lines.DisplayName}, '$E(t)$')) ;
            expected = nirp.conv.fromRTD(expectedRTD, 1) ;
            testCase.verifyEqual(eLine.XData, expected.t, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(eLine.YData, expected.C, 'AbsTol', 1e-12) ;
        end

        function deconvolutionFunctionMatchesCourseWithoutTabOneTransfer(testCase)
            testCase.showInteractiveApp() ;
            testCase.configureCourseDeconvolution('min') ;

            testCase.press(testCase.control('ConvCompute')) ;

            result = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(result(:, 1).', 4:9, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(result(:, 2).', [1.79 2.33 2.58 0 1.24 0], ...
                'AbsTol', 2e-2) ;
            testCase.verifyEqual(testCase.control('ConvResultTable').ColumnName{2}, ...
                'Ê(t) [min⁻¹]') ;
            testCase.verifyNotEmpty(testCase.resultValue( ...
                '$N\simeq1/\sigma_\theta^2$')) ;
            testCase.verifyNotEmpty(testCase.resultValue( ...
                '$\mathrm{Relative\ residual}$')) ;
            testCase.verifyEqual(char(testCase.control('ConvResultLabel7').Visible), 'off') ;
            testCase.verifyFalse(contains(testCase.control('ConvDiagnostics').Text, ...
                'Truncated')) ;
            testCase.verifyEqual(char(testCase.control('ConvDiagnostics').Visible), 'on') ;
            testCase.verifyEqual(char(testCase.control('ConvVerificationAxes').Visible), 'on') ;
            testCase.verifyEqual(char(testCase.control('ConvUseAsRTD').Visible), 'on') ;
            testCase.verifyEqual(char(testCase.control('ConvUseAsRTD').Enable), 'off') ;
            testCase.verifySubstring(testCase.control('ConvUseAsRTD').Tooltip, 'A_E') ;
            testCase.verifyNumElements(findall(testCase.control('ConvAxes'), ...
                'Type', 'ConstantLine'), 1) ;
            testCase.verifyEmpty(findall(testCase.control('ConvVerificationAxes'), ...
                'Type', 'ConstantLine')) ;
            testCase.verifyEqual(char(testCase.control('ConvMomentsTable').Visible), 'off') ;
        end

        function sec02SessionWithTruncatedOutletWindowComputes(testCase)
            testCase.showInteractiveApp() ;
            testCase.configureSec02Deconvolution() ;
            saved = fullfile(testCase.Folder, 'SEC02-sanitized.mat') ;
            testCase.App.saveSessionToFile(saved, 'SEC02-sanitized') ;
            testCase.control('ConvFunctionTableCin').Data = cell(3, 3) ;
            testCase.control('ConvTableCout').Data = cell(3, 2) ;

            testCase.App.loadSessionFromFile(saved) ;
            testCase.verifyEqual(testCase.control('ConvSourceCin').Value, 'Function') ;
            testCase.verifyEqual(testCase.control('ConvFunctionTableCin').Data, ...
                {'4' '13' 't.*exp(-t/2)'}) ;
            testCase.press(testCase.control('ConvCompute')) ;

            result = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(result(:, 1).', 0:9, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(result(:, 2).', ...
                [1.6681 2.0727 1.4144 6.5749 0 1.0635 0 0 0 0], ...
                'AbsTol', 5e-4) ;
            testCase.verifyFalse(contains(testCase.control('ConvDiagnostics').Text, ...
                'Truncated')) ;
            labels = findall(testCase.Figure, 'Type', 'uilabel') ;
            testCase.verifyFalse(any(contains(string({labels.Text}), ...
                'truncated window', 'IgnoreCase', true))) ;
        end

        function sec02InputsEnteredDirectlyCompute(testCase)
            testCase.showInteractiveApp() ;
            testCase.configureSec02Deconvolution() ;

            testCase.press(testCase.control('ConvCompute')) ;

            result = testCase.control('ConvResultTable').Data ;
            testCase.verifySize(result, [10 2]) ;
            testCase.verifyEqual(result(:, 1).', 0:9, 'AbsTol', 1e-12) ;
            testCase.verifyNotEmpty(testCase.resultValue( ...
                '$\mathrm{Relative\ residual}$')) ;
            testCase.verifyFalse(contains(testCase.control('ConvDiagnostics').Text, ...
                'Truncated')) ;

            saved = fullfile(testCase.Folder, 'SEC02-results.mat') ;
            testCase.App.saveSessionToFile(saved, 'SEC02-results') ;
            session = load(saved, 'sessionData') ;
            testCase.verifyFalse(isfield(session.sessionData.convolution.lastInfo, ...
                'truncatedWindow')) ;
            testCase.verifyTrue(isfield(session.sessionData.convolution.lastInfo, ...
                'relativeResidual')) ;
            testCase.verifyFalse(isfield(session.sessionData.convolution.lastInfo, ...
                'residualNorm')) ;
            testCase.verifyFalse(isfield(session.sessionData.convolution.lastInfo, ...
                'massBalance')) ;

            testCase.press(testCase.control('ConvExport')) ;
            exported = evalin('base', 'convolutionResult') ;
            testCase.verifyTrue(isfield(exported.info, 'relativeResidual')) ;
            testCase.verifyFalse(isfield(exported.info, 'residualNorm')) ;
            testCase.verifyFalse(isfield(exported.info, 'massBalance')) ;
        end

        function userWindowUsesDefaultSupportAndRatesResidual(testCase)
            testCase.showInteractiveApp() ;
            testCase.selectMode('Deconvolution') ;
            testCase.setDropdown('ConvSourceCin', 'Function') ;
            testCase.control('ConvFunctionTableCin').Data = ...
                {0 13 't.*exp(-t/2)'} ;
            testCase.control('ConvTableCout').Data = [(4:13).' ...
                [.9 1.8 2.1 5.2 3.6 4.5 1.7 .8 .7 .5].'] ;
            testCase.control('ConvDt').Value = 1 ;

            testCase.press(testCase.control('ConvCompute')) ;

            result = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(result(:, 1).', 0:13, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(testCase.control('ConvSupportMin').Value, 0, ...
                'AbsTol', 1e-12) ;
            testCase.verifyEqual(testCase.control('ConvSupportMax').Value, 13, ...
                'AbsTol', 1e-12) ;
            testCase.verifySubstring(testCase.resultValue( ...
                '$\mathrm{Relative\ residual}$'), ...
                'check data or E support') ;
            testCase.verifySubstring(testCase.control('ConvDiagnostics').Text, ...
                'Underdetermined') ;
            testCase.verifyFalse(contains(testCase.control('ConvDiagnostics').Text, ...
                'Truncated')) ;
        end

        function convolutionButtonLoadsTabOne(testCase)
            testCase.showInteractiveApp() ;
            testCase.control('ConvTableCin').Data = [0 0; 1 1; 2 0] ;
            testCase.control('ConvTableE').Data = [0 0; 1 1; 2 0] ;
            testCase.press(testCase.control('ConvCompute')) ;
            testCase.verifySubstring(testCase.control('ConvUseAsRTD').Tooltip, ...
                'only if C_in is an ideal pulse') ;
            testCase.press(testCase.control('ConvUseAsRTD')) ;
            convolutionFile = fullfile(testCase.Folder, 'convolution-to-tab-one.mat') ;
            testCase.App.saveSessionToFile(convolutionFile, 'convolution') ;
            convolutionSession = load(convolutionFile, 'sessionData') ;
            testCase.verifyEqual(convolutionSession.sessionData.shared.rtd.source, ...
                'experimental_pulse') ;
        end

        function deconvolutionResultsUseSelectedTimeUnitWithoutMomentsTable(testCase)
            testCase.showInteractiveApp() ;
            testCase.configureCourseDeconvolution('min') ;
            testCase.press(testCase.control('ConvCompute')) ;

            minuteTable = testCase.control('ConvMomentsTable') ;
            testCase.verifyEqual(char(minuteTable.Visible), 'off') ;
            testCase.verifyEmpty(minuteTable.Data) ;
            minuteTau = testCase.resultValue('$\tau$') ;
            testCase.verifyNotEmpty(testCase.resultValue('$A_E$')) ;
            testCase.verifyNotEmpty(testCase.resultValue('$\sigma_\theta^2$')) ;
            testCase.verifyNotEmpty(testCase.resultValue( ...
                '$N\simeq1/\sigma_\theta^2$')) ;
            testCase.verifySubstring(testCase.control('ConvDiagnostics').Text, 'Warning') ;

            testCase.configureCourseDeconvolution('s') ;
            testCase.press(testCase.control('ConvCompute')) ;

            secondTable = testCase.control('ConvMomentsTable') ;
            testCase.verifyEqual(char(secondTable.Visible), 'off') ;
            testCase.verifyNotEqual(testCase.resultValue('$\tau$'), minuteTau) ;
        end

        function oldSessionsLoadWithoutNewWarnings(testCase)
            testCase.showInteractiveApp() ;
            files = dir(fullfile(testCase.Root, 'saves', 'SE*.mat')) ;
            testCase.verifyGreaterThanOrEqual(numel(files), 10) ;
            for k = 1:numel(files)
                lastwarn('') ;
                testCase.App.loadSessionFromFile(fullfile(files(k).folder, files(k).name)) ;
                [message, identifier] = lastwarn() ;
                testCase.verifyEmpty(message, files(k).name) ;
                testCase.verifyEmpty(identifier, files(k).name) ;
                testCase.verifyEmpty(testCase.control('ConvResultTable').Data) ;
            end
        end

        function convolutionStateRoundTripsAllUnits(testCase)
            testCase.showInteractiveApp() ;
            input = [0 0; 1 2; 2 0] ;
            testCase.control('ConvTableCin').Data = input ;
            testCase.choose(testCase.control('ConvTimeUnitCin'), 'min') ;
            testCase.choose(testCase.control('ConvConcentrationUnitCin'), 'mol/L') ;
            testCase.choose(testCase.control('ConvTimeUnitE'), 'h') ;
            testCase.choose(testCase.control('ConvDtUnit'), 'min') ;
            testCase.choose(testCase.control('ConvOutputTimeUnit'), 'h') ;
            testCase.choose(testCase.control('ConvOutputConcentrationUnit'), 'mmol/L') ;
            testCase.control('ConvDt').Value = 0.25 ;
            saved = fullfile(testCase.Folder, 'convolution-session.mat') ;
            testCase.App.saveSessionToFile(saved, 'convolution-session') ;

            testCase.control('ConvTableCin').Data = cell(3, 2) ;
            testCase.choose(testCase.control('ConvTimeUnitCin'), 's') ;
            testCase.choose(testCase.control('ConvConcentrationUnitCin'), 'mol/m^3') ;
            testCase.choose(testCase.control('ConvOutputTimeUnit'), 's') ;
            testCase.control('ConvDt').Value = 0 ;
            testCase.App.loadSessionFromFile(saved) ;

            testCase.verifyEqual(testCase.control('ConvTableCin').Data, input) ;
            testCase.verifyEqual(testCase.control('ConvTimeUnitCin').Value, 'min') ;
            testCase.verifyEqual(testCase.control('ConvConcentrationUnitCin').Value, 'mol/L') ;
            testCase.verifyEqual(testCase.control('ConvTimeUnitE').Value, 'h') ;
            testCase.verifyEqual(testCase.control('ConvDtUnit').Value, 'min') ;
            testCase.verifyEqual(testCase.control('ConvOutputTimeUnit').Value, 'h') ;
            testCase.verifyEqual(testCase.control('ConvOutputConcentrationUnit').Value, 'mmol/L') ;
            testCase.verifyEqual(testCase.control('ConvDt').Value, 0.25) ;
        end

        function equivalentInputUnitsAndPresentationOnlyOutputUnits(testCase)
            testCase.showInteractiveApp() ;
            testCase.choose(testCase.control('ConvTimeUnitCin'), 'min') ;
            testCase.choose(testCase.control('ConvConcentrationUnitCin'), 'mol/L') ;
            testCase.choose(testCase.control('ConvTimeUnitE'), 'min') ;
            testCase.press(testCase.control('ConvAddRowCin')) ;
            testCase.press(testCase.control('ConvAddRowCin')) ;
            testCase.press(testCase.control('ConvAddRowE')) ;
            testCase.press(testCase.control('ConvAddRowE')) ;
            testCase.typeTable('ConvTableCin', [(0:4).' / 60 [0 8 4 6 0].']) ;
            testCase.typeTable('ConvTableE', [(2:6).' / 60 [0 .05 .5 .35 0].' * 60]) ;
            testCase.press(testCase.control('ConvCompute')) ;

            secondsResult = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(secondsResult(:, 1).', 2:10, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(secondsResult(:, 2).', ...
                [0 0 .4 4.2 5.1 4.4 2.1 0 0] * 1000, 'AbsTol', 1e-9) ;
            testCase.control('ConvTableCin').Data = [0 99; 1 99] ;
            testCase.choose(testCase.control('ConvOutputTimeUnit'), 'min') ;
            testCase.choose(testCase.control('ConvOutputConcentrationUnit'), 'mol/L') ;
            converted = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(converted(:, 1).', (2:10) / 60, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(converted(:, 2).', ...
                [0 0 .4 4.2 5.1 4.4 2.1 0 0], 'AbsTol', 1e-12) ;
        end

        function legacySnapshotAppliesOneTimeUnitEverywhere(testCase)
            testCase.showInteractiveApp() ;
            saved = fullfile(testCase.Folder, 'legacy-convolution.mat') ;
            testCase.App.saveSessionToFile(saved, 'legacy-convolution') ;
            loaded = load(saved, 'sessionData') ;
            loaded.sessionData.convolution.timeUnit = 'min' ;
            loaded.sessionData.convolution = rmfield(loaded.sessionData.convolution, ...
                {'dtUnit', 'outputTimeUnit', 'outputConcentrationUnit'}) ;
            names = fieldnames(loaded.sessionData.convolution.signals) ;
            for k = 1:numel(names)
                state = loaded.sessionData.convolution.signals.(names{k}) ;
                state = rmfield(state, {'timeUnit', 'concentrationUnit'}) ;
                loaded.sessionData.convolution.signals.(names{k}) = state ;
            end
            sessionData = loaded.sessionData ; %#ok<NASGU>
            save(saved, 'sessionData') ;
            testCase.App.loadSessionFromFile(saved) ;
            testCase.verifyEqual(testCase.control('ConvOutputTimeUnit').Value, 'min') ;
            testCase.verifyEqual(testCase.control('ConvDtUnit').Value, 'min') ;
            testCase.verifyEqual(testCase.control('ConvTimeUnitCin').Value, 'min') ;
            testCase.verifyEqual(testCase.control('ConvTimeUnitE').Value, 'min') ;
            testCase.verifyEqual(testCase.control('ConvConcentrationUnitCin').Value, 'mol/m^3') ;
            testCase.verifyEqual(testCase.control('ConvOutputConcentrationUnit').Value, 'mol/m^3') ;
        end

        function legacyFunctionSessionLoadsAsOneRowAndCalculates(testCase)
            testCase.showInteractiveApp() ;
            saved = fullfile(testCase.Folder, 'legacy-function.mat') ;
            testCase.control('ConvTableE').Data = [0 0; 1 1; 2 0] ;
            testCase.control('ConvDt').Value = 1 ;
            testCase.App.saveSessionToFile(saved, 'legacy-function') ;
            loaded = load(saved, 'sessionData') ;
            state = loaded.sessionData.convolution.signals.Cin ;
            state.source = 'Function' ;
            state.functionExpression = 't' ;
            state.functionStart = 0 ;
            state.functionEnd = 2 ;
            state.functionStep = 0.25 ;
            loaded.sessionData.convolution.signals.Cin = state ;
            sessionData = loaded.sessionData ; %#ok<NASGU>
            save(saved, 'sessionData') ;

            testCase.App.loadSessionFromFile(saved) ;
            testCase.verifyEqual(testCase.control('ConvSourceCin').Value, 'Function') ;
            testCase.verifyEqual(testCase.control('ConvFunctionTableCin').Data, {0 2 't'}) ;
            testCase.press(testCase.control('ConvCompute')) ;
            result = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(result(:, 2).', [0 0 1 2 0], 'AbsTol', 1e-12) ;
        end

        function legacyPiecewiseSessionLoadsAsFunctionAndCalculates(testCase)
            testCase.showInteractiveApp() ;
            saved = fullfile(testCase.Folder, 'legacy-piecewise.mat') ;
            testCase.control('ConvTableE').Data = [0 0; 1 1; 2 0] ;
            testCase.control('ConvDt').Value = 1 ;
            testCase.App.saveSessionToFile(saved, 'legacy-piecewise') ;
            loaded = load(saved, 'sessionData') ;
            state = loaded.sessionData.convolution.signals.Cin ;
            state.source = 'Piecewise' ;
            state.piecewiseData = {0 1 't'; 1 2 '2.*t'} ;
            loaded.sessionData.convolution.signals.Cin = state ;
            sessionData = loaded.sessionData ; %#ok<NASGU>
            save(saved, 'sessionData') ;

            testCase.App.loadSessionFromFile(saved) ;
            testCase.verifyEqual(testCase.control('ConvSourceCin').Value, 'Function') ;
            testCase.verifyEqual(testCase.control('ConvFunctionTableCin').Data, ...
                {0 1 't'; 1 2 '2.*t'}) ;
            testCase.press(testCase.control('ConvCompute')) ;
            result = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(result(:, 2).', [0 0 2 4 0], 'AbsTol', 1e-12) ;
        end
    end

    methods (Test)
        function resultTextCompactsOnlyLongVectors(testCase)
            testCase.control('ConvTableCin').Data = ...
                [(0:10).' ones(11, 1)] ;
            testCase.control('ConvTableE').Data = ...
                [(0:10).' [0 1 zeros(1, 9)].'] ;
            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;

            result = testCase.control('ConvResultTable').Data ;
            longText = testCase.resultValue('$C_{\mathrm{out}}(t)$') ;
            testCase.verifySize(result, [21 2]) ;
            testCase.verifySubstring(longText, '\ldots') ;
            testCase.verifySubstring(longText, '21\ points') ;
            testCase.verifyLessThanOrEqual(strlength(string(longText)), 140) ;
            outputLabel = testCase.control('ConvResultLabel1') ;
            outputValue = testCase.control('ConvResultValue1') ;
            balanceLabel = testCase.control('ConvResultLabel2') ;
            resultsGrid = testCase.control('ConvResultsRows') ;
            testCase.verifyNotEqual(outputLabel.Layout.Row, ...
                balanceLabel.Layout.Row) ;
            testCase.verifyEqual(outputValue.Layout.Column, [2 6]) ;
            testCase.verifyEqual(resultsGrid.RowHeight(2:4), {20, 20, 0}) ;
            exportButton = testCase.control('ConvExport') ;
            feval(exportButton.ButtonPushedFcn, exportButton, []) ;
            exported = evalin('base', 'convolutionResult') ;
            testCase.verifyNumElements(exported.result.C, 21) ;

            testCase.control('ConvTableCin').Data = ...
                [(0:4).' [0 8 4 6 0].'] ;
            testCase.control('ConvTableE').Data = ...
                [(0:4).' [0 .05 .5 .35 0].'] ;
            feval(compute.ButtonPushedFcn, compute, []) ;

            shortText = testCase.resultValue('$C_{\mathrm{out}}(t)$') ;
            testCase.verifyFalse(contains(shortText, '\ldots')) ;
            testCase.verifySubstring(shortText, ...
                '[0,\;0,\;0.4,\;4.2,\;5.1,\;4.4,\;2.1,\;0,\;0]') ;
            testCase.verifyNotEqual(outputLabel.Layout.Row, ...
                balanceLabel.Layout.Row) ;
            testCase.verifyEqual(outputValue.Layout.Column, [2 6]) ;
            testCase.verifyEqual(resultsGrid.RowHeight(2:4), {20, 20, 0}) ;
        end

        function nonIdealPulseRequiresConfirmationBeforeTransfer(testCase)
            testCase.control('ConvTableCin').Data = [0 0; 1 1; 2 0.5; 3 0] ;
            testCase.control('ConvTableE').Data = [0 0; 1 1; 2 0] ;
            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;
            transfer = testCase.control('ConvUseAsRTD') ;
            testCase.verifySubstring(transfer.Tooltip, ...
                'non-ideal pulse requires confirmation') ;

            beforeFile = fullfile(testCase.Folder, 'nonideal-before.mat') ;
            testCase.App.saveSessionToFile(beforeFile, 'nonideal-before') ;
            before = load(beforeFile, 'sessionData') ;
            overrideName = 'NirpConvolutionTracerConfirmOverride' ;
            clearTracerConfirmationOverride() ;
            testCase.addTeardown(@() clearTracerConfirmationOverride()) ;
            setappdata(groot, overrideName, ...
                @(message) recordTracerConfirmation(message, 'Cancel')) ;

            feval(transfer.ButtonPushedFcn, transfer, []) ;

            message = getappdata(groot, 'NirpConvolutionTracerConfirmMessage') ;
            testCase.verifyEqual(message, ['C_out is the response to the C_in you ' ...
                'entered, not the RTD of the vessel. RTD Analysis treats the loaded ' ...
                'data as the response to an ideal pulse, so the E(t) it computes ' ...
                'will also include the shape of C_in. Use deconvolution to obtain ' ...
                'the RTD.']) ;
            cancelledFile = fullfile(testCase.Folder, 'nonideal-cancelled.mat') ;
            testCase.App.saveSessionToFile(cancelledFile, 'nonideal-cancelled') ;
            cancelled = load(cancelledFile, 'sessionData') ;
            testCase.verifyEqual(cancelled.sessionData.shared.rtd, ...
                before.sessionData.shared.rtd) ;

            setappdata(groot, overrideName, ...
                @(message) recordTracerConfirmation(message, 'Load anyway')) ;
            feval(transfer.ButtonPushedFcn, transfer, []) ;

            acceptedFile = fullfile(testCase.Folder, 'nonideal-accepted.mat') ;
            testCase.App.saveSessionToFile(acceptedFile, 'nonideal-accepted') ;
            accepted = load(acceptedFile, 'sessionData') ;
            testCase.verifyEqual(accepted.sessionData.shared.rtd.source, ...
                'experimental_pulse') ;
            testCase.verifyEqual(getappdata(groot, ...
                'NirpConvolutionTracerConfirmCalls'), 2) ;
        end

        function oneSamplePulseTransfersWithoutConfirmation(testCase)
            testCase.control('ConvTableCin').Data = ...
                [0 1e-13; 1 1; 2 1e-13] ;
            testCase.control('ConvTableE').Data = [0 0; 1 1; 2 0] ;
            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;
            overrideName = 'NirpConvolutionTracerConfirmOverride' ;
            clearTracerConfirmationOverride() ;
            testCase.addTeardown(@() clearTracerConfirmationOverride()) ;
            setappdata(groot, overrideName, ...
                @(message) recordTracerConfirmation(message, 'Cancel')) ;

            transfer = testCase.control('ConvUseAsRTD') ;
            feval(transfer.ButtonPushedFcn, transfer, []) ;

            acceptedFile = fullfile(testCase.Folder, 'ideal-pulse-accepted.mat') ;
            testCase.App.saveSessionToFile(acceptedFile, 'ideal-pulse-accepted') ;
            accepted = load(acceptedFile, 'sessionData') ;
            testCase.verifyEqual(accepted.sessionData.shared.rtd.source, ...
                'experimental_pulse') ;
            testCase.verifyFalse(isappdata(groot, ...
                'NirpConvolutionTracerConfirmMessage')) ;
            testCase.verifyFalse(isappdata(groot, ...
                'NirpConvolutionTracerConfirmCalls')) ;
        end

        function suggestedSupportUsesCurrentGridAndComputes(testCase)
            testCase.App.loadSessionFromFile(fullfile(testCase.Root, ...
                'saves', 'SECT02.mat')) ;
            testCase.control('ConvDt').Value = 3 ;
            supportUnit = testCase.control('ConvSupportUnit') ;
            supportUnit.Value = 's' ;
            feval(supportUnit.ValueChangedFcn, supportUnit, []) ;
            suggest = testCase.control('ConvSuggestSupport') ;
            feval(suggest.ButtonPushedFcn, suggest, []) ;

            supportMin = testCase.control('ConvSupportMin') ;
            supportMax = testCase.control('ConvSupportMax') ;
            dt = testCase.control('ConvDt').Value * ...
                UnitConverterHelper.factorToSI('Time', ...
                testCase.control('ConvDtUnit').Value) ;
            testCase.verifyEqual(supportMin.Value, 0, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(supportMax.Value, 720, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(char(supportMin.Editable), 'on') ;
            testCase.verifyEqual(char(supportMax.Editable), 'on') ;
            intervals = (supportMax.Value - supportMin.Value) / dt ;
            testCase.verifyEqual(intervals, round(intervals), 'AbsTol', 1e-12) ;

            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;
            testCase.verifyNotEmpty(testCase.control('ConvResultTable').Data) ;
            saved = fullfile(testCase.Folder, 'suggested-support.mat') ;
            testCase.App.saveSessionToFile(saved, 'suggested-support') ;
            snapshot = load(saved, 'sessionData') ;
            testCase.verifyFalse( ...
                snapshot.sessionData.convolution.supportIsDefault) ;
        end

        function suggestedSupportUsesSelectedMinutes(testCase)
            testCase.App.loadSessionFromFile(fullfile(testCase.Root, ...
                'saves', 'SECT02.mat')) ;
            supportUnit = testCase.control('ConvSupportUnit') ;
            supportUnit.Value = 's' ;
            feval(supportUnit.ValueChangedFcn, supportUnit, []) ;
            supportUnit.Value = 'min' ;
            feval(supportUnit.ValueChangedFcn, supportUnit, []) ;
            suggest = testCase.control('ConvSuggestSupport') ;
            feval(suggest.ButtonPushedFcn, suggest, []) ;

            testCase.verifyEqual(testCase.control('ConvSupportMin').Value, ...
                0, 'AbsTol', 1e-12) ;
            testCase.verifyEqual(testCase.control('ConvSupportMax').Value, ...
                13, 'AbsTol', 1e-12) ;
        end

        function incompleteDataDoesNotChangeSuggestedSupport(testCase)
            testCase.App.loadSessionFromFile(fullfile(testCase.Root, ...
                'saves', 'SECT02.mat')) ;
            supportMin = testCase.control('ConvSupportMin') ;
            supportMax = testCase.control('ConvSupportMax') ;
            previousValues = [supportMin.Value supportMax.Value] ;
            testCase.control('ConvTableCout').Data = [] ;
            suggest = testCase.control('ConvSuggestSupport') ;
            feval(suggest.ButtonPushedFcn, suggest, []) ;

            testCase.verifyEqual([supportMin.Value supportMax.Value], ...
                previousValues, 'AbsTol', 0) ;
            labels = findall(testCase.Figure, 'Type', 'uilabel') ;
            messages = string({labels.Text}) ;
            testCase.verifyTrue(any(contains(messages, ...
                'Cannot suggest E support:'))) ;
        end

        function sec02FailsAreaQualityAndCannotTransferToTabOne(testCase)
            testCase.App.loadSessionFromFile(fullfile(testCase.Root, ...
                'saves', 'SECT02.mat')) ;
            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;
            transfer = testCase.control('ConvUseAsRTD') ;
            testCase.verifyEqual(char(transfer.Visible), 'on') ;
            testCase.verifyEqual(char(transfer.Enable), 'off') ;
            testCase.verifySubstring(transfer.Tooltip, 'A_E = 7.05') ;
            testCase.verifySubstring(transfer.Tooltip, ...
                'requires |A_E - 1| <= 5%') ;

            beforeFile = fullfile(testCase.Folder, 'before-transfer.mat') ;
            testCase.App.saveSessionToFile(beforeFile, 'before-transfer') ;
            before = load(beforeFile, 'sessionData') ;
            feval(transfer.ButtonPushedFcn, transfer, []) ;
            afterFile = fullfile(testCase.Folder, 'after-transfer.mat') ;
            testCase.App.saveSessionToFile(afterFile, 'after-transfer') ;
            after = load(afterFile, 'sessionData') ;
            testCase.verifyEqual(after.sessionData.shared.rtd, ...
                before.sessionData.shared.rtd) ;

            group = testCase.control('ConvModeGroup') ;
            convolution = group.Children(strcmp( ...
                {group.Children.Text}, 'Convolution')) ;
            group.SelectedObject = convolution ;
            feval(group.SelectionChangedFcn, group, []) ;
            testCase.verifyEqual(char(transfer.Visible), 'on') ;
            testCase.verifySubstring(transfer.Text, 'C_out') ;
        end

        function sec09RemainsDisabledForPoorFit(testCase)
            testCase.App.loadSessionFromFile(fullfile(testCase.Root, ...
                'saves', 'SEC09.mat')) ;
            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;
            transfer = testCase.control('ConvUseAsRTD') ;

            testCase.verifyEqual(char(transfer.Visible), 'on') ;
            testCase.verifyEqual(char(transfer.Enable), 'off') ;
            testCase.verifySubstring(transfer.Tooltip, ...
                'relative reconvolution residual') ;
            testCase.verifySubstring(transfer.Tooltip, 'requires <= 15%') ;
        end

        function cleanSyntheticRequiresConfirmationAndLoadsNormalizedRTD(testCase)
            testCase.configureCleanSyntheticDeconvolution() ;
            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;
            transfer = testCase.control('ConvUseAsRTD') ;
            testCase.verifyEqual(char(transfer.Visible), 'on') ;
            testCase.verifyEqual(char(transfer.Enable), 'on') ;
            testCase.verifySubstring(transfer.Tooltip, 'Quality checks passed') ;

            beforeFile = fullfile(testCase.Folder, 'synthetic-before.mat') ;
            testCase.App.saveSessionToFile(beforeFile, 'synthetic-before') ;
            before = load(beforeFile, 'sessionData') ;
            estimated = before.sessionData.convolution.lastResult ;
            testCase.verifyLessThanOrEqual( ...
                abs(trapz(estimated.t, estimated.C) - 1), 0.05) ;
            testCase.verifyLessThanOrEqual( ...
                before.sessionData.convolution.lastInfo.relativeResidual, 0.15) ;
            overrideName = 'NirpDeconvolutionRTDConfirmOverride' ;
            setappdata(groot, overrideName, ...
                @(message) recordRTDConfirmation(message, 'Cancel')) ;
            testCase.addTeardown(@() clearRTDConfirmationOverride()) ;
            feval(transfer.ButtonPushedFcn, transfer, []) ;
            cancelledFile = fullfile(testCase.Folder, 'synthetic-cancelled.mat') ;
            testCase.App.saveSessionToFile(cancelledFile, 'synthetic-cancelled') ;
            cancelled = load(cancelledFile, 'sessionData') ;
            testCase.verifyEqual(cancelled.sessionData.shared.rtd, ...
                before.sessionData.shared.rtd) ;

            setappdata(groot, overrideName, ...
                @(message) recordRTDConfirmation(message, 'Use RTD')) ;
            feval(transfer.ButtonPushedFcn, transfer, []) ;
            message = getappdata(groot, 'NirpDeconvolutionRTDConfirmMessage') ;
            testCase.verifySubstring(message, 'A_E = ') ;
            testCase.verifySubstring(message, ...
                'Relative reconvolution residual = ') ;
            testCase.verifySubstring(message, ...
                'Support [tau_min, tau_max] = [0, 20] s') ;
            testCase.verifySubstring(message, ['Ê is an estimate; it will be ' ...
                'normalized and treated as the Tab 1 RTD.']) ;

            acceptedFile = fullfile(testCase.Folder, 'synthetic-accepted.mat') ;
            testCase.App.saveSessionToFile(acceptedFile, 'synthetic-accepted') ;
            accepted = load(acceptedFile, 'sessionData') ;
            transferred = accepted.sessionData.shared.rtd ;
            testCase.verifyEqual(transferred.source, 'deconvolution') ;
            testCase.verifyEqual(trapz(transferred.t, transferred.Et), 1, ...
                'AbsTol', 1e-12) ;
            labels = findall(testCase.Figure, 'Type', 'uilabel') ;
            testCase.verifyTrue(any(contains(string({labels.Text}), ...
                'estimated by deconvolution (Tab 6)'))) ;
        end

        function representativePoorAreaKeepsTransferDisabled(testCase)
            testCase.configureCleanSyntheticDeconvolution() ;
            output = testCase.control('ConvTableCout') ;
            output.Data(:, 2) = 0.7 * output.Data(:, 2) ;
            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;
            transfer = testCase.control('ConvUseAsRTD') ;

            testCase.verifyEqual(char(transfer.Visible), 'on') ;
            testCase.verifyEqual(char(transfer.Enable), 'off') ;
            testCase.verifySubstring(transfer.Tooltip, 'A_E = ') ;
            testCase.verifySubstring(transfer.Tooltip, ...
                'requires |A_E - 1| <= 5%') ;
            snapshotFile = fullfile(testCase.Folder, 'user-problem.mat') ;
            testCase.App.saveSessionToFile(snapshotFile, 'user-problem') ;
            snapshot = load(snapshotFile, 'sessionData') ;
            estimate = snapshot.sessionData.convolution.lastResult ;
            area = trapz(estimate.t, estimate.C) ;
            testCase.verifyGreaterThanOrEqual(area, 0.62) ;
            testCase.verifyLessThanOrEqual(area, 0.80) ;
        end

        function onlyConvolutionAndDeconvolutionModesRemain(testCase)
            group = testCase.control('ConvModeGroup') ;
            testCase.verifyEqual(sort(string({group.Children.Text})), ...
                sort(["Convolution", "Deconvolution"])) ;
            testCase.verifyEmpty(findall(testCase.Figure, 'Tag', 'ConvSignalE1')) ;
            testCase.verifyEmpty(findall(testCase.Figure, 'Tag', 'ConvSignalE2')) ;
        end

        function legacySeriesCompositionLoadsWithMovedWarning(testCase)
            saved = fullfile(testCase.Folder, 'legacy-series-composition.mat') ;
            testCase.App.saveSessionToFile(saved, 'legacy-series-composition') ;
            loaded = load(saved, 'sessionData') ;
            loaded.sessionData.convolution.mode = 'Series composition' ;
            loaded.sessionData.convolution.lastSignals = struct( ...
                'E1', nirp.conv.signal(0:2, [0 1 0]), ...
                'E2', nirp.conv.signal(0:2, [0 1 0])) ;
            loaded.sessionData.convolution.lastResult = ...
                nirp.conv.signal(0:4, [0 0 1 0 0]) ;
            sessionData = loaded.sessionData ; %#ok<NASGU>
            save(saved, 'sessionData') ;

            testCase.verifyWarning(@() testCase.App.loadSessionFromFile(saved), ...
                'NonIdealReactorApp:SeriesCompositionMoved') ;

            group = testCase.control('ConvModeGroup') ;
            testCase.verifyEqual(group.SelectedObject.Text, 'Convolution') ;
            testCase.verifyEmpty(testCase.control('ConvResultTable').Data) ;
            labels = findall(testCase.Figure, 'Type', 'uilabel') ;
            status = labels(contains(string({labels.Text}), ...
                'tracer_sec01_series')) ;
            testCase.verifyNumElements(status, 1) ;
            testCase.verifySubstring(status.Text, 'non-ideal tracer flowsheet') ;
        end

        function removedControlsAreAbsent(testCase)
            tags = {'ConvRegularization', 'ConvLambdaMode', ...
                'ConvLambdaValue', 'ConvSmoothing', ...
                'ConvLowerPlot'} ;
            for k = 1:numel(tags)
                testCase.verifyEmpty(findall(testCase.Figure, 'Tag', tags{k})) ;
            end
            testCase.verifyEqual(testCase.control('ConvSupportDescription').Text, ...
                'Default: widest support compatible with the data.') ;
        end

        function legacyRemovedMethodRecomputesAndWarns(testCase)
            testCase.configureCleanSyntheticDeconvolution() ;
            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;
            expected = testCase.control('ConvResultTable').Data ;
            saved = fullfile(testCase.Folder, 'legacy-removed-method.mat') ;
            testCase.App.saveSessionToFile(saved, 'legacy-removed-method') ;
            loaded = load(saved, 'sessionData') ;
            loaded.sessionData.convolution = testCase.addLegacyOptions( ...
                loaded.sessionData.convolution, 'Tikhonov') ;
            sessionData = loaded.sessionData ; %#ok<NASGU>
            save(saved, 'sessionData') ;

            testCase.control('ConvTableCin').Data = cell(3, 2) ;
            testCase.control('ConvTableCout').Data = cell(3, 2) ;
            testCase.App.loadSessionFromFile(saved) ;

            actual = testCase.control('ConvResultTable').Data ;
            testCase.verifyEqual(actual, expected, 'AbsTol', 0) ;
            labels = findall(testCase.Figure, 'Type', 'uilabel') ;
            messages = string({labels.Text}) ;
            testCase.verifyTrue(any(contains(messages, ...
                'the session was recomputed without it.'))) ;
            roundTrip = fullfile(testCase.Folder, 'round-trip.mat') ;
            testCase.App.saveSessionToFile(roundTrip, 'round-trip') ;
            stored = load(roundTrip, 'sessionData') ;
            testCase.verifyNoLegacyOptions(stored.sessionData.convolution) ;
        end

        function legacyNoneLoadsWithoutRemovedMethodWarning(testCase)
            testCase.configureCleanSyntheticDeconvolution() ;
            compute = testCase.control('ConvCompute') ;
            feval(compute.ButtonPushedFcn, compute, []) ;
            saved = fullfile(testCase.Folder, 'legacy-none.mat') ;
            testCase.App.saveSessionToFile(saved, 'legacy-none') ;
            loaded = load(saved, 'sessionData') ;
            loaded.sessionData.convolution = testCase.addLegacyOptions( ...
                loaded.sessionData.convolution, 'None') ;
            sessionData = loaded.sessionData ; %#ok<NASGU>
            save(saved, 'sessionData') ;

            testCase.App.loadSessionFromFile(saved) ;

            labels = findall(testCase.Figure, 'Type', 'uilabel') ;
            messages = string({labels.Text}) ;
            testCase.verifyFalse(any(contains(messages, ...
                'the session was recomputed without it.'))) ;
            roundTrip = fullfile(testCase.Folder, 'none-round-trip.mat') ;
            testCase.App.saveSessionToFile(roundTrip, 'none-round-trip') ;
            stored = load(roundTrip, 'sessionData') ;
            testCase.verifyNoLegacyOptions(stored.sessionData.convolution) ;
        end
    end

    methods (Access = private)
        function showInteractiveApp(testCase)
            testCase.Figure.Visible = 'on' ;
            drawnow ;
        end

        function verifyResultGeometry(testCase, count, descriptionText)
            drawnow ;
            panel = testCase.control('ConvResultsPanel') ;
            grid = testCase.control('ConvResultsRows') ;
            testCase.verifySubstring(testCase.control( ...
                'ConvResultsDescription').Text, descriptionText) ;
            testCase.verifyLessThanOrEqual(count, 6) ;
            for k = 1:count
                label = testCase.control(sprintf('ConvResultLabel%d', k)) ;
                value = testCase.control(sprintf('ConvResultValue%d', k)) ;
                testCase.verifyEqual(char(label.Visible), 'on') ;
                testCase.verifyEqual(char(value.Visible), 'on') ;
                testCase.verifyGreaterThanOrEqual(label.Position(1:2), [0 0]) ;
                testCase.verifyGreaterThanOrEqual(value.Position(1:2), [0 0]) ;
                testCase.verifyLessThanOrEqual(label.Position(1) + label.Position(3), ...
                    grid.Position(3) + 1) ;
                testCase.verifyLessThanOrEqual(value.Position(1) + value.Position(3), ...
                    grid.Position(3) + 1) ;
                testCase.verifyLessThanOrEqual(label.Position(2) + label.Position(4), ...
                    grid.Position(4) + 1) ;
                testCase.verifyLessThanOrEqual(value.Position(2) + value.Position(4), ...
                    grid.Position(4) + 1) ;
            end
            testCase.verifyLessThanOrEqual(grid.Position(3), panel.Position(3) + 1) ;
            testCase.verifyLessThanOrEqual(grid.Position(4), panel.Position(4) + 1) ;
        end

        function value = control(testCase, tag)
            values = findall(testCase.Figure, 'Tag', tag) ;
            testCase.assertNumElements(values, 1, ['Missing control: ' tag]) ;
            value = values(1) ;
            current = value ;
            while ~isempty(current) && isvalid(current) && isprop(current, 'Parent')
                current = current.Parent ;
                if isa(current, 'matlab.ui.container.Tab') && ...
                        isa(current.Parent, 'matlab.ui.container.TabGroup')
                    current.Parent.SelectedTab = current ;
                end
            end
            drawnow ;
        end

        function value = resultValue(testCase, labelText)
            matchingIndices = [] ;
            for k = 1:7
                label = testCase.control(sprintf('ConvResultLabel%d', k)) ;
                if strcmp(label.Text, labelText) && strcmp(label.Visible, 'on')
                    matchingIndices(end + 1) = k ; %#ok<AGROW>
                end
            end
            testCase.assertNumElements(matchingIndices, 1, ...
                ['Missing or duplicate result label: ' labelText]) ;
            value = testCase.control(sprintf( ...
                'ConvResultValue%d', matchingIndices(1))).Text ;
        end

        function setDropdown(testCase, tag, value)
            testCase.choose(testCase.control(tag), value) ;
        end

        function selectMode(testCase, label)
            group = testCase.control('ConvModeGroup') ;
            buttons = group.Children ;
            testCase.press(buttons(strcmp({buttons.Text}, label))) ;
        end

        function typeTable(testCase, tag, values)
            tableControl = testCase.control(tag) ;
            for row = 1:size(values, 1)
                for column = 1:size(values, 2)
                    testCase.type(tableControl, [row column], ...
                        sprintf('%.15g', values(row, column))) ;
                end
            end
            drawnow ;
        end

        function cells = asCells(~, data)
            if isnumeric(data), cells = num2cell(data) ; else, cells = data ; end
        end

        function state = addLegacyOptions(~, state, method)
            state.('regularization') = method ;
            state.('lambdaMode') = 'Manual' ;
            state.('lambdaValue') = 0.1 ;
            state.smoothing = 'identity' ;
            state.('lowerPlot') = 'Reconvolution check' ;
        end

        function verifyNoLegacyOptions(testCase, state)
            names = {'regularization', 'lambdaMode', ...
                'lambdaValue', 'smoothing', 'lowerPlot'} ;
            testCase.verifyFalse(any(isfield(state, names))) ;
            infoNames = {'lambda', 'lambdaSelectedAutomatically', ...
                'smoothing', 'regularizationMatrix', 'lCurve'} ;
            testCase.verifyFalse(any(isfield(state.lastInfo, infoNames))) ;
        end

        function configureCourseDeconvolution(testCase, unit)
            testCase.selectMode('Deconvolution') ;
            testCase.setDropdown('ConvTimeUnitCin', unit) ;
            testCase.setDropdown('ConvTimeUnitCout', unit) ;
            testCase.setDropdown('ConvDtUnit', unit) ;
            testCase.setDropdown('ConvOutputTimeUnit', unit) ;
            testCase.setDropdown('ConvSupportUnit', unit) ;
            testCase.control('ConvSupportMin').Value = 4 ;
            testCase.control('ConvSupportMax').Value = 9 ;
            callback = testCase.control('ConvSupportMax').ValueChangedFcn ;
            feval(callback, testCase.control('ConvSupportMax'), []) ;
            testCase.setDropdown('ConvSourceCin', 'Function') ;
            output = [.9 1.8 2.1 5.2 3.6 4.5 1.7 .8 .7 .5].' ;
            if strcmp(unit, 'min')
                testCase.control('ConvDt').Value = 1 ;
                testCase.control('ConvFunctionTableCin').Data = ...
                    {0 4 't.*exp(-t/2)'} ;
                testCase.control('ConvTableCout').Data = [(4:13).', output] ;
            else
                testCase.control('ConvSupportMin').Value = 240 ;
                testCase.control('ConvSupportMax').Value = 540 ;
                testCase.control('ConvDt').Value = 60 ;
                testCase.control('ConvFunctionTableCin').Data = ...
                    {0 240 '(t/60).*exp(-(t/60)/2)'} ;
                testCase.control('ConvTableCout').Data = [(240:60:780).', output] ;
            end
        end

        function configureSec02Deconvolution(testCase)
            testCase.selectMode('Deconvolution') ;
            testCase.setDropdown('ConvSourceCin', 'Function') ;
            testCase.control('ConvFunctionTableCin').Data = ...
                {'4' '13' 't.*exp(-t/2)'} ;
            testCase.control('ConvTableCout').Data = num2cell([(4:13).' ...
                [.9 1.8 2.1 5.2 3.6 4.5 1.7 .8 .7 .5].']) ;
            testCase.control('ConvDt').Value = 0 ;
        end

        function configureCleanSyntheticDeconvolution(testCase)
            dt = 0.2 ; % s
            time = 0:dt:20 ; % s
            inlet = nirp.conv.fromFunction( ...
                @(value) exp(-((value - 2) / 0.7).^2), time) ;
            trueRTD = nirp.conv.fromRTD(RTD.tanks_in_series(3, 5, time), dt) ;
            measured = nirp.conv.convolve(trueRTD, inlet) ;

            group = testCase.control('ConvModeGroup') ;
            buttons = group.Children ;
            group.SelectedObject = buttons(strcmp({buttons.Text}, 'Deconvolution')) ;
            feval(group.SelectionChangedFcn, group, []) ;
            testCase.control('ConvTableCin').Data = [inlet.t(:) inlet.C(:)] ;
            testCase.control('ConvTableCout').Data = ...
                [measured.t(:) measured.C(:)] ;
            testCase.control('ConvDt').Value = dt ;
            testCase.control('ConvSupportMin').Value = 0 ;
            supportMax = testCase.control('ConvSupportMax') ;
            supportMax.Value = 20 ;
            feval(supportMax.ValueChangedFcn, supportMax, []) ;
        end

    end
end

function closeFigures()
    figures = findall(groot, 'Type', 'Figure') ;
    if ~isempty(figures), delete(figures) ; end
    evalin('base', 'clear convolutionResult') ;
end

function choice = recordRTDConfirmation(message, choice)
    setappdata(groot, 'NirpDeconvolutionRTDConfirmMessage', message) ;
end

function clearRTDConfirmationOverride()
    names = {'NirpDeconvolutionRTDConfirmOverride', ...
        'NirpDeconvolutionRTDConfirmMessage'} ;
    for k = 1:numel(names)
        if isappdata(groot, names{k}), rmappdata(groot, names{k}) ; end
    end
end

function choice = recordTracerConfirmation(message, choice)
    setappdata(groot, 'NirpConvolutionTracerConfirmMessage', message) ;
    callName = 'NirpConvolutionTracerConfirmCalls' ;
    calls = 0 ;
    if isappdata(groot, callName), calls = getappdata(groot, callName) ; end
    setappdata(groot, callName, calls + 1) ;
end

function clearTracerConfirmationOverride()
    names = {'NirpConvolutionTracerConfirmOverride', ...
        'NirpConvolutionTracerConfirmMessage', ...
        'NirpConvolutionTracerConfirmCalls'} ;
    for k = 1:numel(names)
        if isappdata(groot, names{k}), rmappdata(groot, names{k}) ; end
    end
end
