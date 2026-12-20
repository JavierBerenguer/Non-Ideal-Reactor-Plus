classdef NirpLauncherTest < matlab.uitest.TestCase
    % NirpLauncherTest verifies the main launcher and startup feedback.
    % =========================================================================
    % Javier Berenguer Sabater
    % Created: October 16, 2026. Last update: November 24, 2026
    % =========================================================================

    methods (TestMethodSetup)
        function prepareCleanDesktop(testCase)
            closeAllUi() ;
            testCase.addTeardown(@() closeAllUi()) ;
        end
    end

    methods (Test)
        function launcherShowsActionsAndCredits(testCase)
            launcher = NonIdealReactorPlus('Visible','off') ;
            testCase.addTeardown(@() deleteIfValid(launcher)) ;
            figureHandle = launcher.UIFigure ;
            buttons = findall(figureHandle, 'Type', 'uibutton') ;
            testCase.verifyEqual(sort(string({buttons.Text})), sort([ ...
                "Ideal Reactor Design", "RTD Analysis", ...
                "Open block library", "Open example...", ...
                "New flowsheet...", ...
                "Open block library", "Open example...", ...
                "New flowsheet..."])) ; % ideal and tracer flowsheet groups (T-191)
            idealButton = findall(figureHandle, 'Type', 'uibutton', ...
                'Tag', 'NirpLaunchIdeal') ;
            rtdButton = findall(figureHandle, 'Type', 'uibutton', ...
                'Tag', 'NirpLaunchNonIdeal') ;
            testCase.verifyEqual(idealButton.Text, 'Ideal Reactor Design') ;
            testCase.verifyEqual(idealButton.Tooltip, ...
                ['Design and optimize ideal reactors (CSTR, PFR, batch), ' ...
                'including associations and recycle, with kinetics, energy ' ...
                'balances and utilities']) ;
            testCase.verifyEqual(rtdButton.Text, 'RTD Analysis') ;
            testCase.verifyEqual(rtdButton.Tooltip, ...
                ['Residence-time distribution, segregation and ' ...
                'maximum-mixedness predictions, tanks-in-series and ' ...
                'dispersion models, design, convolution and deconvolution']) ;
            panels = findall(figureHandle, 'Type', 'uipanel') ;
            testCase.verifyFalse(any(string({panels.Title}) == "Guides")) ;
            labels = findall(figureHandle, 'Type', 'uilabel') ;
            labelText = strings(0, 1) ;
            for i = 1:numel(labels)
                labelText = [labelText; string(labels(i).Text(:))] ; %#ok<AGROW>
            end
            testCase.verifyTrue(any(contains(labelText, 'Isabela Fons'))) ;
        end

    end

    methods (Test, TestTags = {'Interactive'})
        function nonIdealButtonKeepsLauncherIndependent(testCase)
            launcher = NonIdealReactorPlus() ;
            testCase.addTeardown(@() deleteIfValid(launcher)) ;
            testCase.press(button(launcher.UIFigure, 'RTD Analysis')) ;
            drawnow ;
            mainFigure = findall(groot, 'Type', 'Figure', ...
                'Name', 'RTD Analysis') ;
            testCase.verifyNumElements(mainFigure, 1) ;
            testCase.verifyTrue(isvalid(launcher.UIFigure)) ;
            testCase.verifyTrue(all(string({findall(launcher.UIFigure, ...
                'Type', 'uibutton').Enable}) == "on")) ;
            delete(launcher) ;
            testCase.verifyTrue(isvalid(mainFigure)) ;
        end

        function nonIdealProgressIsOrderedAndAdvisory(testCase)
            fractions = zeros(0, 1) ;
            messages = strings(0, 1) ;
            figureExists = false(0, 1) ;
            figureVisibility = strings(0, 1) ;
            app = NonIdealReactorApp('ProgressFcn', @recordAndFail) ;
            testCase.addTeardown(@() deleteIfValid(app)) ;

            testCase.verifyEqual(numel(fractions), 8) ;
            testCase.verifyEqual(fractions, [[0:6] / 7 1].', ...
                'AbsTol', eps) ;
            testCase.verifyGreaterThanOrEqual(diff(fractions), 0) ;
            testCase.verifyTrue(all(figureExists)) ;
            testCase.verifyTrue(all(figureVisibility(1:7) == "off")) ;
            testCase.verifyEqual(figureVisibility(8), "on") ;
            testCase.verifyEqual(messages(8), "Ready") ;
            expectedSteps = ["RTD Analysis", "Prediction", ...
                "Tanks in Series", "Dispersion", ...
                "Design & Optimization", "Convolution", "Final layout"] ;
            for i = 1:numel(expectedSteps)
                testCase.verifySubstring(messages(i), expectedSteps(i)) ;
            end
            figureHandle = findall(groot, 'Type', 'Figure', ...
                'Name', 'RTD Analysis') ;
            testCase.verifyEqual(string(figureHandle.Visible), "on") ;

            function recordAndFail(fraction, message)
                fractions(end + 1, 1) = fraction ;
                messages(end + 1, 1) = string(message) ;
                figureHandle = findall(groot, 'Type', 'Figure', ...
                    'Name', 'RTD Analysis') ;
                figureExists(end + 1, 1) = ~isempty(figureHandle) ;
                if isempty(figureHandle)
                    figureVisibility(end + 1, 1) = "missing" ;
                else
                    figureVisibility(end + 1, 1) = string(figureHandle(1).Visible) ;
                end
                error('NirpLauncherTest:ProgressFailure', ...
                    'A progress callback failure is advisory.') ;
            end
        end

    end

    methods (Test)
        function directLaunchRemovesLoadingWindow(testCase)
            app = NonIdealReactorApp('Visible','off') ;
            testCase.addTeardown(@() deleteIfValid(app)) ;
            figures = findall(groot, 'Type', 'Figure') ;
            testCase.verifyFalse(any(startsWith(string({figures.Name}), ...
                'Loading'))) ;
        end

        function idealCstrDispersionSessionRoundTripsWhileHidden(testCase)
            app = NonIdealReactorApp('ProgressFcn', @(~,~) [], ...
                'Visible','off') ;
            testCase.addTeardown(@() deleteIfValid(app)) ;
            root = fileparts(fileparts(mfilename('fullpath'))) ;
            loaded = load(fullfile(root, '02_modules', 'saves', 'SE51.mat'), ...
                'sessionData') ;
            loaded.sessionData.dispersion = struct( ...
                'inputMethod', 'From Calculated Data', ...
                'boundary', 'closed-closed') ;
            sourceFile = [tempname '.mat'] ;
            roundTripFile = [tempname '.mat'] ;
            testCase.addTeardown(@() deleteIfPresent(sourceFile)) ;
            testCase.addTeardown(@() deleteIfPresent(roundTripFile)) ;
            sessionData = loaded.sessionData ; %#ok<NASGU>
            save(sourceFile, 'sessionData', '-mat') ;

            app.loadSessionFromFile(sourceFile) ;
            figureHandle = findall(groot, 'Type', 'Figure', ...
                'Name', 'RTD Analysis', 'Visible', 'off') ;
            statusBar = findall(figureHandle, 'Type', 'uilabel', ...
                'Text', '  Bo Out of Range') ;
            app.saveSessionToFile(roundTripFile, 'ideal-cstr-dispersion') ;
            app.loadSessionFromFile(roundTripFile) ;

            testCase.verifyNumElements(statusBar, 1) ;
            testCase.verifyTrue(isfile(roundTripFile)) ;
        end

        function resizeEventsAreCoalescedAndApplyLastSize(testCase)
            app = NonIdealReactorApp('ProgressFcn', @(~,~) [], ...
                'Visible','off') ;
            testCase.addTeardown(@() deleteIfValid(app)) ;
            figureHandle = findall(groot, 'Type', 'Figure', ...
                'Name', 'RTD Analysis') ;
            tabGroup = findall(figureHandle, 'Type', 'uitabgroup') ;
            statusBar = findall(figureHandle, 'Type', 'uilabel', ...
                'Text', '  Ready') ;
            resizeFcn = figureHandle.SizeChangedFcn ;

            for i = 1:40
                figureHandle.Position(3:4) = [1200 + 10 * i, 750 + 5 * i] ;
                resizeFcn(figureHandle, []) ;
            end
            resizeTimers = timerfindall('Tag', ...
                'NonIdealReactorAppResizeTimer') ;
            testCase.verifyNumElements(resizeTimers, 1) ;

            testCase.verifyTrue(waitFor(@() ...
                isequal(tabGroup(1).Position, [0 22 1600 928]), 2)) ;
            testCase.verifyEqual(statusBar(1).Position, [0 0 1600 22]) ;
        end

        function reactiveResultsClearAfterSuccessfulInputLoads(testCase)
            harness = reactiveHarness(testCase) ;
            [reactionSystem, feedStream] = reactiveExample('firstOrderLiquid') ;
            loadReactiveInputs(harness, reactionSystem, feedStream) ;
            invokeControl(harness.ComputeButton) ;
            verifyReactiveResultPresent(testCase, harness, 2) ;

            [replacementSystem, replacementFeed] = ...
                reactiveExample('firstOrderLiquid') ;
            assignin('base', 'T253ReactionSystem', replacementSystem) ;
            testCase.verifyWarningFree(@() invokeControl( ...
                harness.LoadReactionSystemButton)) ;
            verifyReactiveResultEmpty(testCase, harness) ;

            loadReactiveInputs(harness, reactionSystem, feedStream) ;
            invokeControl(harness.ComputeButton) ;
            assignin('base', 'T253FeedStream', replacementFeed) ;
            testCase.verifyWarningFree(@() invokeControl( ...
                harness.LoadFeedStreamButton)) ;
            verifyReactiveResultEmpty(testCase, harness) ;
        end

        function reactiveInputsCanGrowFromTwoToFourComponents(testCase)
            harness = reactiveHarness(testCase) ;
            [twoComponentSystem, twoComponentFeed] = ...
                reactiveExample('firstOrderLiquid') ;
            [fourComponentSystem, fourComponentFeed] = ...
                reactiveExample('problem40Gas') ;
            loadReactiveInputs(harness, twoComponentSystem, ...
                twoComponentFeed) ;
            invokeControl(harness.ComputeButton) ;

            assignin('base', 'T253ReactionSystem', fourComponentSystem) ;
            testCase.verifyWarningFree(@() invokeControl( ...
                harness.LoadReactionSystemButton)) ;
            verifyReactiveResultEmpty(testCase, harness) ;
            testCase.verifyWarningFree(@() setDropdownValue( ...
                harness.MetricDropdown, 'Yield')) ;
            testCase.verifyWarningFree(@() selectDifferentValue( ...
                harness.ConcentrationDropdown)) ;

            assignin('base', 'T253FeedStream', fourComponentFeed) ;
            testCase.verifyWarningFree(@() invokeControl( ...
                harness.LoadFeedStreamButton)) ;
            verifyReactiveResultEmpty(testCase, harness) ;
            testCase.verifyWarningFree(@() setDropdownValue( ...
                harness.MetricDropdown, 'Selectivity')) ;
            testCase.verifyWarningFree(@() selectDifferentValue( ...
                harness.ConcentrationDropdown)) ;
            testCase.verifyWarningFree(@() invokeControl( ...
                harness.ComputeButton)) ;

            verifyReactiveResultPresent(testCase, harness, 4) ;
        end

        function failedReactiveInputLoadsPreserveResult(testCase)
            harness = reactiveHarness(testCase) ;
            [reactionSystem, feedStream] = reactiveExample('firstOrderLiquid') ;
            loadReactiveInputs(harness, reactionSystem, feedStream) ;
            invokeControl(harness.ComputeButton) ;
            summaryBefore = harness.ResultTable.Data ;
            concentrationsBefore = harness.CoutTable.Data ;

            harness.ReactionSystemField.Value = 'T253MissingVariable' ;
            reactionSystemError = captureCallbackError( ...
                harness.LoadReactionSystemButton) ;
            testCase.verifyNotEmpty(reactionSystemError) ;
            testCase.verifyEqual(harness.ResultTable.Data, summaryBefore) ;
            testCase.verifyEqual(harness.CoutTable.Data, ...
                concentrationsBefore) ;

            assignin('base', 'T253WrongType', 42) ;
            harness.FeedStreamField.Value = 'T253WrongType' ;
            feedStreamError = captureCallbackError( ...
                harness.LoadFeedStreamButton) ;
            testCase.verifyNotEmpty(feedStreamError) ;
            testCase.verifyEqual(harness.ResultTable.Data, summaryBefore) ;
            testCase.verifyEqual(harness.CoutTable.Data, ...
                concentrationsBefore) ;
            testCase.verifyNotEmpty(harness.Axes.Children) ;
        end

        function savedReactiveResultRemainsVisibleAfterLoadingSession(testCase)
            harness = reactiveHarness(testCase) ;
            [reactionSystem, feedStream] = reactiveExample('firstOrderLiquid') ;
            loadReactiveInputs(harness, reactionSystem, feedStream) ;
            invokeControl(harness.ComputeButton) ;
            expectedSummary = harness.ResultTable.Data ;
            expectedConcentrations = harness.CoutTable.Data ;
            sessionFile = [tempname '.mat'] ;
            testCase.addTeardown(@() deleteIfPresent(sessionFile)) ;
            harness.App.saveSessionToFile(sessionFile, ...
                'reactive-result-regression') ;

            [replacementSystem, ~] = reactiveExample('problem40Gas') ;
            assignin('base', 'T253ReactionSystem', replacementSystem) ;
            invokeControl(harness.LoadReactionSystemButton) ;
            verifyReactiveResultEmpty(testCase, harness) ;
            harness.App.loadSessionFromFile(sessionFile) ;

            testCase.verifyEqual(harness.ResultTable.Data, expectedSummary) ;
            testCase.verifyEqual(harness.CoutTable.Data, ...
                expectedConcentrations) ;
            testCase.verifyNotEmpty(harness.Axes.Children) ;
        end

    end

    methods (Test, TestTags = {'Interactive'})
        function idealButtonOpensOriginalApp(testCase)
            launcher = NonIdealReactorPlus() ;
            testCase.addTeardown(@() deleteIfValid(launcher)) ;
            testCase.press(button(launcher.UIFigure, 'Ideal Reactor Design')) ;
            drawnow ;
            idealFigure = findall(groot, 'Type', 'Figure', ...
                'Name', 'Ideal Reactor Design') ;
            testCase.verifyNumElements(idealFigure, 1) ;
        end

        function idealHelpButtonOpensIdealGuide(testCase)
            openedPath = "" ;
            setappdata(groot, 'NirpGuideOpenOverride', @recordGuidePath) ;
            testCase.addTeardown(@() clearGuideOverride()) ;
            app = ReactorApp() ;
            testCase.addTeardown(@() deleteIfValid(app)) ;
            testCase.press(button(app.UIFigure, 'Help')) ;
            testCase.verifyEqual(openedPath, "IdealGuide.html") ;

            function recordGuidePath(relativePath)
                openedPath = string(relativePath) ;
            end
        end

    end

    methods (Test)
        function nonIdealUserGuideUsesCommonOpener(testCase)
            openedPath = "" ;
            setappdata(groot, 'NirpGuideOpenOverride', @recordGuidePath) ;
            testCase.addTeardown(@() clearGuideOverride()) ;
            app = NonIdealReactorApp('ProgressFcn', @(~,~) [], ...
                'Visible','off') ;
            testCase.addTeardown(@() deleteIfValid(app)) ;
            figureHandle = findall(groot, 'Type', 'Figure', ...
                'Name', 'RTD Analysis') ;
            userGuide = findall(figureHandle, 'Type', 'uimenu', ...
                'Text', 'User Guide') ;
            feval(userGuide.MenuSelectedFcn, userGuide, []) ;
            testCase.verifyEqual(openedPath, "UserGuide.html") ;

            function recordGuidePath(relativePath)
                openedPath = string(relativePath) ;
            end
        end

        function idealGuideUsesExistingImagesAndUserLanguage(testCase)
            rootDir = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            guidePath = fullfile(rootDir, 'docs', 'IdealGuide.html') ;
            testCase.verifyTrue(isfile(guidePath)) ;
            guideText = fileread(guidePath) ;
            imageTokens = regexp(guideText, ...
                '<img[^>]+src="([^"]+)"', 'tokens') ;
            testCase.verifyNotEmpty(imageTokens) ;
            guideDir = fileparts(guidePath) ;
            for i = 1:numel(imageTokens)
                imagePath = fullfile(guideDir, imageTokens{i}{1}) ;
                testCase.verifyTrue(isfile(imagePath), imagePath) ;
            end

            testCase.verifyNotEmpty(strfind(guideText, ...
                ['ReactorApp was developed by Isabela Fons ' ...
                '(University of Alicante)'])) ; %#ok<STREMP>
            textWithoutRequiredCredit = strrep(guideText, ...
                'ReactorApp was developed by Isabela Fons', ...
                'The original ideal-reactor application was developed') ;
            forbiddenNames = {'ReactorApp', 'defineReactionSysApp', ...
                'defineStreamApp', 'defineReactorApp', ...
                'dialogHysysStreamApp', 'UtilitiesApp', ...
                'unitConverterApp'} ;
            for i = 1:numel(forbiddenNames)
                testCase.verifyEmpty(strfind(textWithoutRequiredCredit, ...
                    forbiddenNames{i})) ; %#ok<STREMP>
            end
            testCase.verifyEmpty(strfind(guideText, 'nirp.')) ; %#ok<STREMP>
            testCase.verifyEmpty(strfind(guideText, '.m"')) ; %#ok<STREMP>
            testCase.verifyEmpty(strfind(guideText, '()')) ; %#ok<STREMP>
            testCase.verifyEmpty(strfind(guideText, 'data:image')) ; %#ok<STREMP>
        end

    end

    methods (Test, TestTags = {'Interactive'})
        function libraryButtonLoadsLibrary(testCase)
            launcher = NonIdealReactorPlus() ;
            testCase.addTeardown(@() deleteIfValid(launcher)) ;
            testCase.press(button(launcher.UIFigure, 'Open block library')) ;
            drawnow ;
            testCase.verifyTrue(bdIsLoaded('NirpLibrary')) ;
        end

        function failedActionAlertsAndRestoresButtons(testCase)
            launcher = NonIdealReactorPlus() ;
            testCase.addTeardown(@() deleteIfValid(launcher)) ;
            launcher.TestActionOverrides.Ideal = @failAction ;
            testCase.press(button(launcher.UIFigure, 'Ideal Reactor Design')) ;
            drawnow ;
            testCase.dismissAlertDialog(launcher.UIFigure) ;
            buttons = findall(launcher.UIFigure, 'Type', 'uibutton') ;
            testCase.verifyTrue(all(string({buttons.Enable}) == "on")) ;
        end
    end
end

function value = waitFor(predicate, timeout)
    started = tic ;
    value = predicate() ;
    while ~value && toc(started) < timeout
        pause(0.02) ;
        drawnow ;
        value = predicate() ;
    end
end

function value = button(figureHandle, text)
    values = findall(figureHandle, 'Type', 'uibutton', 'Text', text) ;
    value = values(1) ;
end

function harness = reactiveHarness(testCase)
root = fileparts(fileparts(mfilename('fullpath'))) ;
app = NonIdealReactorApp('ProgressFcn', @(~,~) [], 'Visible','off') ;
testCase.addTeardown(@() deleteIfValid(app)) ;
testCase.addTeardown(@() clearReactiveWorkspaceVariables()) ;
figureHandle = findall(groot, 'Type', 'Figure', ...
    'Name', 'RTD Analysis', 'Visible', 'off') ;
designTab = findall(figureHandle, 'Type', 'uitab', ...
    'Title', 'Design & Optimization') ;
reactiveTab = findall(designTab, 'Type', 'uitab', ...
    'Title', 'Reactive Performance') ;
fields = findall(reactiveTab, 'Type', 'uieditfield') ;
fieldTooltips = string({fields.Tooltip}) ;
reactionSystemField = fields(contains(fieldTooltips, ...
    'ReactionSys object')) ;
feedStreamField = fields(contains(fieldTooltips, 'feed Stream')) ;
tables = findall(reactiveTab, 'Type', 'uitable') ;
resultTable = tables(arrayfun(@(value) ...
    strcmp(value.ColumnName{1}, 'Model'), tables)) ;
coutTable = tables(arrayfun(@(value) ...
    strcmp(value.ColumnName{1}, 'Component'), tables)) ;
dropdowns = findall(reactiveTab, 'Type', 'uidropdown') ;
metricDropdown = dropdowns(arrayfun(@(value) ...
    isequal(string(value.Items), ...
    ["Conversion" "Selectivity" "Yield"]), dropdowns)) ;
concentrationDropdown = dropdowns(arrayfun(@(value) ...
    any(strcmp(string(value.Items), 'mol/m^3')), dropdowns)) ;

testCase.assertNumElements(figureHandle, 1) ;
testCase.assertNumElements(designTab, 1) ;
testCase.assertNumElements(reactiveTab, 1) ;
testCase.assertNumElements(reactionSystemField, 1) ;
testCase.assertNumElements(feedStreamField, 1) ;
testCase.assertNumElements(resultTable, 1) ;
testCase.assertNumElements(coutTable, 1) ;
testCase.assertNumElements(metricDropdown, 1) ;
testCase.assertNumElements(concentrationDropdown, 1) ;

harness = struct( ...
    'App', app, ...
    'ReactionSystemField', reactionSystemField, ...
    'FeedStreamField', feedStreamField, ...
    'LoadReactionSystemButton', button(reactiveTab, ...
        'Load ReactionSys'), ...
    'LoadFeedStreamButton', button(reactiveTab, 'Load Feed Stream'), ...
    'ComputeButton', button(reactiveTab, ...
        'Compute Reactive Performance'), ...
    'MetricDropdown', metricDropdown, ...
    'ConcentrationDropdown', concentrationDropdown, ...
    'ResultTable', resultTable, ...
    'CoutTable', coutTable, ...
    'Axes', findall(reactiveTab, 'Type', 'axes')) ;
testCase.assertNumElements(harness.Axes, 1) ;
harness.ReactionSystemField.Value = 'T253ReactionSystem' ;
harness.FeedStreamField.Value = 'T253FeedStream' ;
app.loadSessionFromFile(fullfile(root, '02_modules', 'saves', ...
    'SE51.mat')) ;
harness.ReactionSystemField.Value = 'T253ReactionSystem' ;
harness.FeedStreamField.Value = 'T253FeedStream' ;
end

function [reactionSystem, feedStream] = reactiveExample(name)
example = nirp.pkg.examples.(name) ;
reactionSystem = nirp.pkg.toReactionSys(example) ;
feedNames = nirp.pkg.feedNames(example) ;
feedStream = nirp.stream.toStream(nirp.pkg.feedStream( ...
    example, feedNames(1))) ;
end

function loadReactiveInputs(harness, reactionSystem, feedStream)
assignin('base', 'T253ReactionSystem', reactionSystem) ;
assignin('base', 'T253FeedStream', feedStream) ;
invokeControl(harness.LoadReactionSystemButton) ;
invokeControl(harness.LoadFeedStreamButton) ;
end

function invokeControl(control)
feval(control.ButtonPushedFcn, control, []) ;
end

function setDropdownValue(dropdown, value)
dropdown.Value = value ;
feval(dropdown.ValueChangedFcn, dropdown, []) ;
end

function selectDifferentValue(dropdown)
items = string(dropdown.Items) ;
nextValue = items(find(items ~= string(dropdown.Value), 1)) ;
setDropdownValue(dropdown, nextValue) ;
end

function verifyReactiveResultEmpty(testCase, harness)
testCase.verifyEmpty(harness.ResultTable.Data) ;
testCase.verifyEmpty(harness.CoutTable.Data) ;
testCase.verifyEmpty(harness.Axes.Children) ;
end

function verifyReactiveResultPresent(testCase, harness, componentCount)
testCase.verifySize(harness.ResultTable.Data, [4 4]) ;
testCase.verifySize(harness.CoutTable.Data, [componentCount 6]) ;
testCase.verifyNotEmpty(harness.Axes.Children) ;
end

function exception = captureCallbackError(control)
exception = [] ;
try
    invokeControl(control) ;
catch caughtException
    exception = caughtException ;
end
end

function clearReactiveWorkspaceVariables()
evalin('base', ['clear T253ReactionSystem T253FeedStream ' ...
    'T253MissingVariable T253WrongType']) ;
end

function failAction()
    error('NirpLauncherTest:SyntheticFailure', ...
        'Synthetic launcher failure.') ;
end

function deleteIfPresent(file)
    if isfile(file), delete(file); end
end

function closeAllUi()
    clearGuideOverride() ;
    bdclose('all') ;
    figures = findall(groot, 'Type', 'Figure') ;
    if ~isempty(figures), delete(figures) ; end
    resizeTimers = timerfindall('Tag', 'NonIdealReactorAppResizeTimer') ;
    if ~isempty(resizeTimers), stop(resizeTimers) ; delete(resizeTimers) ; end
end

function clearGuideOverride()
    if isappdata(groot, 'NirpGuideOpenOverride')
        rmappdata(groot, 'NirpGuideOpenOverride') ;
    end
end

function deleteIfValid(value)
    try
        if isvalid(value), delete(value) ; end
    catch
    end
end
