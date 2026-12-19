classdef NirpGuidesTest < matlab.unittest.TestCase
    % NirpGuidesTest verifies the navigable user-guide pages and assets.
    % =====================================================================
    % Javier Berenguer Sabater
    % Created: October 17, 2026. Last update: December 2, 2026
    % =====================================================================

    methods (Test)
        function allNewPagesUseValidLocalLinksAndUserLanguage(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            pages = guidePages(root) ;
            for index = 1:numel(pages)
                page = pages{index} ;
                html = fileread(page) ;
                testCase.verifySubstring(string(html), 'guide.css', page) ;
                forbidden = ["nirp.", string('.m"'), "data:image"] ;
                for token = forbidden
                    testCase.verifyFalse(contains(string(html), token), ...
                        sprintf('%s contains forbidden text: %s', page, token)) ;
                end
                verifyReferences(testCase, page, html) ;
            end
        end

        function blockPagesContainDialogImages(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            names = ["flowsheet-streams.html", "flowsheet-reactors.html", ...
                "flowsheet-nonideal-reactor.html", ...
                "flowsheet-units.html", "flowsheet-recycle-adjust.html", ...
                "tracer-flowsheet.html", "tracer-source.html", ...
                "tracer-vessel.html", "tracer-splitter.html", ...
                "tracer-mixer.html", "tracer-monitor-results.html"] ;
            for name = names
                page = fullfile(root, 'docs', 'guides', name) ;
                html = fileread(page) ;
                testCase.verifyNotEmpty(regexp(html, ...
                    '<img[^>]+src="[^"]+"', 'once'), char(name)) ;
            end
        end

        function idealAndFlowsheetTopicsContainCurrentImages(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            guides = fullfile(root, 'docs', 'guides') ;
            pages = [matchingPages(guides, 'ideal-*.html'), ...
                matchingPages(guides, 'flowsheet-*.html')] ;
            for index = 1:numel(pages)
                html = string(fileread(pages{index})) ;
                testCase.verifyNotEmpty(regexp(html, ...
                    '<img[^>]+src="[^"]+"', 'once'), sprintf( ...
                    '%s has no guide image', pages{index})) ;
            end

            required = ["main-optimization.png", ...
                "main-minimum-residence-time.png", ...
                "main-association.png", "main-recycle.png", ...
                "pfr-definition.png"] ;
            combined = string(fileread(fullfile(guides, ...
                'ideal-optimization.html'))) + string(fileread(fullfile( ...
                guides, 'ideal-reactors.html'))) ;
            for image = required
                testCase.verifySubstring(combined, image) ;
                testCase.verifyTrue(isfile(fullfile(root, 'docs', ...
                    'assets', 'ideal', image))) ;
            end
            testCase.verifyFalse(contains(string(fileread(fullfile(guides, ...
                'ideal-optimization.html'))), 'main-window.png')) ;
        end

        function guideNamesAndLauncherImageMatchCurrentActions(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            ideal = string(fileread(fullfile(root, 'docs', ...
                'IdealGuide.html'))) ;
            rtd = string(fileread(fullfile(root, 'docs', ...
                'UserGuide.html'))) ;
            testCase.verifySubstring(ideal, ...
                '<title>Ideal Reactor Design Guide</title>') ;
            testCase.verifySubstring(rtd, '<title>RTD Analysis Guide</title>') ;
            testCase.verifySubstring(rtd, 'assets/launcher.png') ;
            testCase.verifyTrue(isfile(fullfile(root, 'docs', 'assets', ...
                'launcher.png'))) ;
            combined = ideal + rtd ;
            testCase.verifyFalse(contains(combined, 'Ideal Reactor App')) ;
            testCase.verifyFalse(contains(combined, 'Non-Ideal Reactor App')) ;
            testCase.verifyFalse(contains(combined, ...
                'Non-Ideal Reactor Analysis')) ;
        end

        function tracerHelpTargetsHaveAnchorsOnTheirOwnGuide(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            expected = { ...
                'flowsheet', 'tracer-flowsheet.html' ; ...
                'source', 'tracer-source.html' ; ...
                'vessel', 'tracer-vessel.html' ; ...
                'splitter', 'tracer-splitter.html' ; ...
                'mixer', 'tracer-mixer.html' ; ...
                'monitor', 'tracer-monitor-results.html'} ;
            for index = 1:size(expected, 1)
                target = string(nirp.tracerflowsheet.helpTarget( ...
                    expected{index, 1})) ;
                relativePage = "guides/" + expected{index, 2} ;
                testCase.verifyEqual(target, relativePage + "#dialog") ;
                page = fullfile(root, 'docs', 'guides', ...
                    expected{index, 2}) ;
                html = string(fileread(page)) ;
                testCase.verifySubstring(html, 'id="dialog"') ;
            end
        end

        function tracerGuideUsesCurrentNameAndTracerOnlyScope(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            home = string(fileread(fullfile(root, 'docs', ...
                'TracerFlowsheetGuide.html'))) ;
            gettingStarted = string(fileread(fullfile(root, 'docs', ...
                'guides', 'tracer-getting-started.html'))) ;
            monitor = string(fileread(fullfile(root, 'docs', 'guides', ...
                'tracer-monitor-results.html'))) ;
            testCase.verifySubstring(home, ...
                '<title>Network RTD Guide (tracer)</title>') ;
            testCase.verifySubstring(home, ['To compute conversions in a ' ...
                'non-ideal reactor, use the Non-ideal Reactor block of ' ...
                'the Flowsheet (see the Flowsheet Guide).']) ;
            testCase.verifySubstring(gettingStarted, ...
                '<strong>Network RTD (tracer)</strong>') ;
            oldTerms = ["Non-ideal Tracer Flowsheet Guide", ...
                "Non-ideal flowsheet (tracer)", "micromixing", ...
                "kinetic", "reaction"] ;
            combined = home + gettingStarted + monitor ;
            for term = oldTerms
                testCase.verifyFalse(contains(combined, term, ...
                    'IgnoreCase', true), sprintf( ...
                    'Tracer guide contains removed text: %s', term)) ;
            end
        end

        function requiredFlowsheetAnchorsExist(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            expected = { ...
                'flowsheet-streams.html', 'stream' ; ...
                'flowsheet-reactors.html', 'cstr' ; ...
                'flowsheet-reactors.html', 'pfr' ; ...
                'flowsheet-reactors.html', 'jacket' ; ...
                'flowsheet-nonideal-reactor.html', 'non-ideal-reactor' ; ...
                'flowsheet-nonideal-reactor.html', 'rtd' ; ...
                'flowsheet-nonideal-reactor.html', 'size' ; ...
                'flowsheet-nonideal-reactor.html', 'micromixing' ; ...
                'flowsheet-nonideal-reactor.html', 'temperature' ; ...
                'flowsheet-nonideal-reactor.html', 'reactions' ; ...
                'flowsheet-nonideal-reactor.html', 'results' ; ...
                'flowsheet-nonideal-reactor.html', 'limits' ; ...
                'flowsheet-nonideal-reactor.html', 'example' ; ...
                'flowsheet-units.html', 'mixer' ; ...
                'flowsheet-units.html', 'splitter' ; ...
                'flowsheet-units.html', 'separator' ; ...
                'flowsheet-units.html', 'heater' ; ...
                'flowsheet-recycle-adjust.html', 'recycle' ; ...
                'flowsheet-recycle-adjust.html', 'adjust'} ;
            for index = 1:size(expected, 1)
                page = fullfile(root, 'docs', 'guides', expected{index, 1}) ;
                html = fileread(page) ;
                expression = ['id="' expected{index, 2} '"'] ;
                testCase.verifySubstring(string(html), expression, ...
                    sprintf('Missing #%s in %s', expected{index, 2}, page)) ;
            end
        end

        function localGuideLinksStayWithinTheirOwnSet(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            [pageSets, setNames] = guidePageSets(root) ;
            assetsRoot = canonicalPath(fullfile(root, 'docs', 'assets')) ;
            assetsPrefix = [assetsRoot filesep] ;
            for setIndex = 1:numel(pageSets)
                pages = pageSets{setIndex} ;
                allowedTargets = string(cellfun(@canonicalPath, pages, ...
                    'UniformOutput', false)) ;
                for pageIndex = 1:numel(pages)
                    page = pages{pageIndex} ;
                    html = fileread(page) ;
                    tokens = regexp(html, 'href="([^"]+)"', 'tokens', ...
                        'ignorecase') ;
                    for linkIndex = 1:numel(tokens)
                        reference = string(tokens{linkIndex}{1}) ;
                        if contains(reference, ':') || startsWith(reference, '//')
                            continue
                        end
                        parts = split(reference, '#') ;
                        relative = parts(1) ;
                        if strlength(relative) == 0
                            target = canonicalPath(page) ;
                        else
                            target = canonicalPath(fullfile(fileparts(page), ...
                                strrep(char(relative), '/', filesep))) ;
                        end
                        isAsset = strcmp(target, assetsRoot) || ...
                            startsWith(target, assetsPrefix) ;
                        testCase.verifyTrue(isAsset || ...
                            any(string(target) == allowedTargets), sprintf( ...
                            '%s page %s links outside its guide set: %s', ...
                            setNames(setIndex), page, reference)) ;
                    end
                end
            end
        end

        function convolutionIsDocumentedAsTabSix(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            userGuide = string(fileread(fullfile(root, 'docs', 'UserGuide.html'))) ;
            convolutionPath = fullfile(root, 'docs', 'guides', ...
                'tab-6-convolution.html') ;
            convolutionGuide = string(fileread(convolutionPath)) ;
            tabOneGuide = string(fileread(fullfile(root, 'docs', 'guides', ...
                'tab-1-rtd-analysis.html'))) ;

            testCase.verifyTrue(isfile(convolutionPath)) ;
            testCase.verifyFalse(isfile(fullfile(root, 'docs', 'guides', ...
                'tab-convolution.html'))) ;
            testCase.verifySubstring(userGuide, ...
                'href="guides/tab-6-convolution.html"') ;
            technicalGuide = string(fileread(fullfile(root, 'docs', ...
                'TechnicalChapter.html'))) ;
            testCase.verifySubstring(technicalGuide, ...
                'href="guides/tab-6-convolution.html"') ;
            testCase.verifySubstring(convolutionGuide, 'Tab 6 - Convolution') ;
            testCase.verifySubstring(convolutionGuide, ...
                'Previous: Optimization') ;
            testCase.verifySubstring(tabOneGuide, 'RTD from Tab 6') ;
        end

        function convolutionGuideCoversFinalIndependentWorkflows(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            page = fullfile(root, 'docs', 'guides', ...
                'tab-6-convolution.html') ;
            html = string(fileread(page)) ;
            crossTabHtml = string(fileread(fullfile(root, 'docs', 'guides', ...
                'appendix-cross-tab-workflow.html'))) ;

            requiredAnchors = ["before-start", "signals", "convolution", ...
                "deconvolution", "sessions", "results", "reuse"] ;
            for anchor = requiredAnchors
                testCase.verifySubstring(html, "id=""" + anchor + """") ;
                testCase.verifySubstring(html, "href=""#" + anchor + """") ;
            end

            requiredTopics = ["SECT01", "SECT02", "SECT03", ...
                "SEC02", "SEC09", "Suggest", "up to nine values", ...
                "point count", "Add row", ...
                "Remove row", "Import Experimental Data", "Display units", ...
                "&Delta;t<sub>common</sub>", "&tau;<sub>min</sub>", ...
                "&tau;<sub>max</sub>", "Reconvolution check", "Relative residual", ...
                "Peclet number Pe", ...
                "Use C<sub>out</sub> as tracer response in Tab 1", ...
                "Use Ê(t) as RTD in Tab 1"] ;
            for topic = requiredTopics
                testCase.verifySubstring(html, topic) ;
            end
            warningTopics = ["C<sub>in</sub> is not an ideal pulse", ...
                "Load anyway", "Cancel", "Use deconvolution to obtain the RTD."] ;
            for topic = warningTopics
                testCase.verifySubstring(html, topic) ;
                testCase.verifySubstring(crossTabHtml, topic) ;
            end

            expectedImages = ["tab6-convolution-sect01.png", ...
                "tab6-deconvolution-sect02.png"] ;
            imageSources = extractImageSources(html) ;
            for expectedImage = expectedImages
                testCase.verifyTrue(any(endsWith(imageSources, expectedImage)), ...
                    sprintf('Tab 6 guide does not use %s', expectedImage)) ;
            end
            testCase.verifyEqual(numel(unique(imageSources)), 2) ;

            localLinks = regexp(html, 'href="([^"]+)"', 'tokens') ;
            linkedTargets = string(cellfun(@(value) value{1}, localLinks, ...
                'UniformOutput', false)) ;
            testCase.verifyFalse(any(contains(linkedTargets, 'flowsheet'))) ;
        end

        function convolutionGuidesExcludeRemovedDataTreatment(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            pages = {fullfile(root, 'docs', 'guides', 'tab-6-convolution.html'), ...
                fullfile(root, 'docs', 'guides', 'appendix-faq-troubleshooting.html'), ...
                fullfile(root, 'docs', 'guides', 'appendix-glossary-symbols.html'), ...
                fullfile(root, 'docs', 'TechnicalChapter.html')} ;
            forbidden = ["Tikhonov", "L-curve", ...
                "regularization", "noise", "noisy"] ;
            for pageIndex = 1:numel(pages)
                html = string(fileread(pages{pageIndex})) ;
                for token = forbidden
                    testCase.verifyFalse(contains(html, token, ...
                        'IgnoreCase', true), sprintf( ...
                        '%s contains removed guidance: %s', pages{pageIndex}, token)) ;
                end
            end
        end

        function topicBreadcrumbsStartAtTheirOwnHome(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            cases = { ...
                'ideal-*.html', ['<div class="crumbs"><a ' ...
                    'href="../IdealGuide.html">Ideal Reactor Design Guide</a>'] ; ...
                'flowsheet-*.html', ['<div class="crumbs"><a ' ...
                    'href="../FlowsheetGuide.html">Flowsheet Guide</a>'] ; ...
                'tracer-*.html', ['<div class="crumbs"><a ' ...
                    'href="../TracerFlowsheetGuide.html">Network RTD Guide (tracer)</a>']} ;
            for caseIndex = 1:size(cases, 1)
                pages = dir(fullfile(root, 'docs', 'guides', ...
                    cases{caseIndex, 1})) ;
                for pageIndex = 1:numel(pages)
                    page = fullfile(pages(pageIndex).folder, ...
                        pages(pageIndex).name) ;
                    html = string(fileread(page)) ;
                    if contains(html, 'class="crumbs"')
                        testCase.verifySubstring(html, cases{caseIndex, 2}, page) ;
                    end
                end
            end
        end

        function commonOpenerValidatesBeforeUsingTestOverride(testCase)
            openedPath = "" ;
            setappdata(groot, 'NirpGuideOpenOverride', @recordGuidePath) ;
            testCase.addTeardown(@() clearGuideOverride()) ;
            expected = "guides/flowsheet-reactors.html#pfr" ;
            openNirpGuide(expected) ;
            testCase.verifyEqual(openedPath, expected) ;
            testCase.verifyError(@() openNirpGuide('missing.html'), ...
                'openNirpGuide:MissingGuide') ;

            function recordGuidePath(relativePath)
                openedPath = string(relativePath) ;
            end
        end

        function technicalGuideMenuUsesCommonOpener(testCase)
            openedPath = "" ;
            setappdata(groot, 'NirpGuideOpenOverride', @recordGuidePath) ;
            testCase.addTeardown(@() clearGuideOverride()) ;
            app = NonIdealReactorApp('Visible', 'off') ;
            testCase.addTeardown(@() delete(app)) ;
            figureHandle = findall(groot, 'Type', 'Figure', ...
                'Name', 'RTD Analysis') ;
            menu = findall(figureHandle(1), 'Type', 'uimenu', ...
                'Text', 'Technical Guide') ;
            testCase.verifyNumElements(menu, 1) ;
            feval(menu.MenuSelectedFcn, menu, []) ;
            testCase.verifyEqual(openedPath, "TechnicalChapter.html") ;

            function recordGuidePath(relativePath)
                openedPath = string(relativePath) ;
            end
        end

        function nonIdealTabPagesHavePreviousAndNextFooterLinks(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            pages = matchingPages(fullfile(root, 'docs', 'guides'), ...
                'tab-*.html') ;
            for index = 1:numel(pages)
                html = string(fileread(pages{index})) ;
                footer = regexp(html, ...
                    '(?s)<div class="footer-nav">(.*?)</div>', ...
                    'tokens', 'once') ;
                testCase.assertNotEmpty(footer, ...
                    sprintf('%s has no footer navigation', pages{index})) ;
                testCase.verifyNotEmpty(regexp(footer{1}, ...
                    '<a[^>]+>Previous:', 'once'), ...
                    sprintf('%s has no Previous footer link', pages{index})) ;
                testCase.verifyNotEmpty(regexp(footer{1}, ...
                    '<a[^>]+>Next:', 'once'), ...
                    sprintf('%s has no Next footer link', pages{index})) ;
            end
        end

        function legacyGuideContentIsPreserved(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            pages = guidePages(root) ;
            combined = "" ;
            imageSources = strings(0) ;
            for index = 1:numel(pages)
                html = fileread(pages{index}) ;
                combined = combined + " " + normalizeVisibleText(html) ;
                imageSources = [imageSources; extractImageSources(html)] ; %#ok<AGROW>
            end

            legacyPaths = ["docs/guides/ideal-reactor-app.html", ...
                "docs/guides/simulink-flowsheet.html"] ;
            for legacyPath = legacyPaths
                legacyHtml = readBaseGuide(root, legacyPath) ;
                fragments = extractVisibleFragments(legacyHtml) ;
                exclusions = legacyLinkTextExclusions(legacyPath) ;
                fragments(ismember(fragments, exclusions)) = [] ;
                for fragment = fragments
                    testCase.verifySubstring(combined, fragment, sprintf( ...
                        'Legacy text from %s is missing: %s', legacyPath, fragment)) ;
                end
                legacyImages = extractImageSources(legacyHtml) ;
                legacyImages(ismember(legacyImages, ...
                    legacyImageExclusions(legacyPath))) = [] ;
                for image = legacyImages'
                    testCase.verifyTrue(any(imageSources == image), sprintf( ...
                        'Legacy image from %s is missing: %s', legacyPath, image)) ;
                end
            end
        end

        function topicPagesHaveCompleteNavigationAndStructure(testCase)
            root = fullfile(fileparts(fileparts(mfilename('fullpath'))), ...
                '02_modules') ;
            names = ["ideal-main-window.html", "ideal-reactive-system.html", ...
                "ideal-streams.html", "ideal-reactors.html", ...
                "ideal-optimization.html", "ideal-utilities.html", ...
                "ideal-worked-example.html", "flowsheet-getting-started.html", ...
                "flowsheet-reactive-system.html", "flowsheet-streams.html", ...
                "flowsheet-reactors.html", "flowsheet-nonideal-reactor.html", ...
                "flowsheet-units.html", ...
                "flowsheet-recycle-adjust.html", "flowsheet-specifications.html", ...
                "flowsheet-running-results.html", "flowsheet-examples.html", ...
                "tracer-getting-started.html", "tracer-flowsheet.html", ...
                "tracer-source.html", "tracer-vessel.html", ...
                "tracer-splitter.html", "tracer-mixer.html", ...
                "tracer-monitor-results.html", "tracer-examples.html"] ;
            required = ["hero-grid", "aside class=""toc""", ...
                "Before You Start", "Previous"] ;
            for name = names
                page = fullfile(root, 'docs', 'guides', name) ;
                html = string(fileread(page)) ;
                for token = required
                    testCase.verifySubstring(html, token, sprintf( ...
                        '%s is missing required topic structure: %s', page, token)) ;
                end
                if name == "tracer-examples.html"
                    finalLink = "Back to guide home" ;
                else
                    finalLink = "Next" ;
                end
                testCase.verifySubstring(html, finalLink, sprintf( ...
                    '%s is missing required topic navigation: %s', ...
                    page, finalLink)) ;
            end
        end
    end
end

function clearGuideOverride()
    if isappdata(groot, 'NirpGuideOpenOverride')
        rmappdata(groot, 'NirpGuideOpenOverride') ;
    end
end

function html = readBaseGuide(root, relativePath)
    baseCommit = '67da22c' ;
    command = sprintf('git -C "%s" show %s:%s', root, baseCommit, relativePath) ;
    [status, html] = system(command) ;
    assert(status == 0, 'NirpGuidesTest:BaseGuideUnavailable', ...
        'Could not read %s from base commit %s. Git said: %s', ...
        relativePath, baseCommit, html) ;
end

function fragments = extractVisibleFragments(html)
    matches = regexp(html, ...
        '(?s)<(?:p|li|td|figcaption)\b[^>]*>(.*?)</(?:p|li|td|figcaption)>', ...
        'tokens', 'ignorecase') ;
    fragments = strings(1, numel(matches)) ;
    for index = 1:numel(matches)
        fragments(index) = normalizeVisibleText(matches{index}{1}) ;
    end
    fragments(fragments == "") = [] ;
end

function text = normalizeVisibleText(html)
    text = regexprep(string(html), '<[^>]+>', ' ') ;
    text = strtrim(regexprep(text, '\s+', ' ')) ;
end

function sources = extractImageSources(html)
    matches = regexp(html, '<img[^>]+src="([^"]+)"', 'tokens', 'ignorecase') ;
    sources = strings(numel(matches), 1) ;
    for index = 1:numel(matches)
        sources(index) = string(matches{index}{1}) ;
    end
end

function pages = guidePages(root)
    guides = dir(fullfile(root, 'docs', 'guides', 'ideal-*.html')) ;
    guides = [guides; dir(fullfile(root, 'docs', 'guides', ...
        'flowsheet-*.html'))] ;
    guides = [guides; dir(fullfile(root, 'docs', 'guides', ...
        'tracer-*.html'))] ;
    nonIdealGuides = [dir(fullfile(root, 'docs', 'guides', ...
        'tab-*.html')); dir(fullfile(root, 'docs', 'guides', ...
        'appendix-*.html'))] ;
    pages = {fullfile(root, 'docs', 'UserGuide.html'), ...
        fullfile(root, 'docs', 'TechnicalChapter.html'), ...
        fullfile(root, 'docs', 'IdealGuide.html'), ...
        fullfile(root, 'docs', 'FlowsheetGuide.html'), ...
        fullfile(root, 'docs', 'TracerFlowsheetGuide.html')} ;
    for index = 1:numel(nonIdealGuides)
        pages{end + 1} = fullfile(nonIdealGuides(index).folder, ...
            nonIdealGuides(index).name) ; %#ok<AGROW>
    end
    for index = 1:numel(guides)
        pages{end + 1} = fullfile(guides(index).folder, ...
            guides(index).name) ; %#ok<AGROW>
    end
end

function [sets, names] = guidePageSets(root)
    docs = fullfile(root, 'docs') ;
    guides = fullfile(docs, 'guides') ;
    nonIdeal = {fullfile(docs, 'UserGuide.html'), ...
        fullfile(docs, 'TechnicalChapter.html')} ;
    nonIdeal = [nonIdeal, matchingPages(guides, 'tab-*.html'), ...
        matchingPages(guides, 'appendix-*.html')] ;
    ideal = [{fullfile(docs, 'IdealGuide.html')}, ...
        matchingPages(guides, 'ideal-*.html')] ;
    flowsheet = [{fullfile(docs, 'FlowsheetGuide.html')}, ...
        matchingPages(guides, 'flowsheet-*.html')] ;
    tracer = [{fullfile(docs, 'TracerFlowsheetGuide.html')}, ...
        matchingPages(guides, 'tracer-*.html')] ;
    sets = {nonIdeal, ideal, flowsheet, tracer} ;
    names = ["Non-ideal", "Ideal", "Flowsheet", "Tracer"] ;
end

function pages = matchingPages(folder, pattern)
    entries = dir(fullfile(folder, pattern)) ;
    pages = cell(1, numel(entries)) ;
    for index = 1:numel(entries)
        pages{index} = fullfile(entries(index).folder, entries(index).name) ;
    end
end

function path = canonicalPath(path)
    path = char(java.io.File(path).getCanonicalPath()) ;
end

function fragments = legacyLinkTextExclusions(relativePath)
    if relativePath == "docs/guides/ideal-reactor-app.html"
        fragments = ["Back to the general user guide", ...
            "Open this page directly from Ideal Reactor App guide in the new Guides group."] ;
    else
        fragments = strings(0) ;
    end
end

function images = legacyImageExclusions(relativePath)
    if relativePath == "docs/guides/ideal-reactor-app.html"
        images = "../assets/ideal/launcher-guides.png" ;
    else
        images = strings(0) ;
    end
end

function verifyReferences(testCase, page, html)
    tokens = regexp(html, '(?:href|src)="([^"]+)"', 'tokens') ;
    for index = 1:numel(tokens)
        reference = string(tokens{index}{1}) ;
        if contains(reference, ':')
            continue
        end
        parts = split(reference, '#') ;
        relative = parts(1) ;
        if strlength(relative) == 0
            target = page ;
        else
            target = fullfile(fileparts(page), ...
                strrep(char(relative), '/', filesep)) ;
        end
        testCase.verifyTrue(isfile(target), sprintf( ...
            'Missing local resource %s linked from %s', target, page)) ;
        if numel(parts) > 1 && strlength(parts(2)) > 0 && isfile(target)
            targetHtml = fileread(target) ;
            expression = ['id="' char(parts(2)) '"'] ;
            testCase.verifySubstring(string(targetHtml), expression, ...
                sprintf('Missing anchor #%s in %s', parts(2), target)) ;
        end
    end
end
