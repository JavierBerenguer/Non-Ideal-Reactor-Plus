classdef NirpToolboxTest < matlab.unittest.TestCase
    % NirpToolboxTest verifies packaging and installed-example behaviour.
    % =========================================================================
    % Javier Berenguer Sabater
    % Created: October 2, 2026. Last update: December 20, 2026
    % =========================================================================

    properties
        Folder
        ScriptsFolder
        SimulinkFolder
        FileGenerationConfig
        RepositoryRoot
        OriginalPath
    end

    methods (TestMethodSetup)
        function createTemporaryWorkspace(testCase)
            import matlab.unittest.fixtures.TemporaryFolderFixture
            fixture = testCase.applyFixture(TemporaryFolderFixture) ;
            testCase.Folder = fixture.Folder ;
            root = fileparts(fileparts(mfilename('fullpath'))) ;
            testCase.RepositoryRoot = root ;
            testCase.ScriptsFolder = fullfile(root,'scripts') ;
            testCase.SimulinkFolder = fullfile(root,'02_modules','simulink') ;
            testCase.OriginalPath = path ;
            applicationPaths = {root,fullfile(root,'01_core'), ...
                fullfile(root,'02_modules'),fullfile(root,'02_modules','assets'), ...
                testCase.SimulinkFolder,testCase.ScriptsFolder} ;
            addpath(applicationPaths{:}) ;
            testCase.FileGenerationConfig = Simulink.fileGenControl('getConfig') ;
            Simulink.fileGenControl('set','CacheFolder',fullfile(testCase.Folder,'cache'), ...
                'CodeGenFolder',fullfile(testCase.Folder,'codegen'),'createDir',true) ;
            testCase.addTeardown(@() cleanup(testCase)) ;
        end
    end

    methods (Test)
        function packageContainsOnlyDistributableApplicationFiles(testCase)
            untrackedFile = [tempname(testCase.RepositoryRoot) '.slx'] ;
            previousToolbox = [tempname(testCase.RepositoryRoot) '.mltbx'] ;
            createPlaceholder(untrackedFile) ;
            testCase.addTeardown(@() deleteIfPresent(untrackedFile)) ;
            createPlaceholder(previousToolbox) ;
            testCase.addTeardown(@() deleteIfPresent(previousToolbox)) ;
            toolboxFile = package_toolbox(fullfile(testCase.Folder,'release')) ;
            testCase.verifyTrue(isfile(toolboxFile)) ;
            [~,toolboxName,toolboxExtension] = fileparts(toolboxFile) ;
            testCase.verifyEqual([toolboxName toolboxExtension], ...
                'NonIdealReactorPlus.mltbx') ;
            unpacked = fullfile(testCase.Folder,'unpacked') ;
            unzip(toolboxFile,unpacked) ;
            names = archiveNames(unpacked) ;
            testCase.verifyTrue(any(endsWith(names,'NonIdealReactorPlus.m'))) ;
            testCase.verifyTrue(any(endsWith(names,'NonIdealReactorApp.m'))) ;
            testCase.verifyTrue(any(endsWith(names,'/01_core/Stream.m'))) ;
            testCase.verifyTrue(any(contains(names,'/01_core/+nirp/+units/'))) ;
            testCase.verifyTrue(any(contains(names,'/02_modules/+nirp/+blocks/'))) ;
            testCase.verifyTrue(any(contains(names,'/02_modules/assets/'))) ;
            testCase.verifyTrue(any(contains(names,'/02_modules/docs/'))) ;
            testCase.verifyTrue(any(contains(names,'/02_modules/saves/'))) ;
            testCase.verifyTrue(any(endsWith(names, ...
                '/02_modules/simulink/NirpLibrary.slx'))) ;
            testCase.verifyTrue(any(endsWith(names, ...
                '/02_modules/simulink/NirpTracerLibrary.slx'))) ;
            testCase.verifyTrue(any(endsWith(names, ...
                '/02_modules/simulink/slblocks.m'))) ;
            testCase.verifyFalse(any(contains(names, ...
                '/02_modules/simulink/examples/'))) ;
            forbidden = ["/03_tests/","/scripts/","/C__/","/.git", ...
                "/slprj/","/release/","/_privado/","/tareas/"] ;
            for item = forbidden
                testCase.verifyFalse(any(contains(names,item, ...
                    'IgnoreCase',true))) ;
            end
            testCase.verifyFalse(any(endsWith(names,'.mltbx', ...
                'IgnoreCase',true))) ;
            testCase.verifyFalse(any(endsWith(names,'.slxc', ...
                'IgnoreCase',true))) ;
            testCase.verifyFalse(any(endsWith(names,'.asv', ...
                'IgnoreCase',true))) ;
            testCase.verifyFalse(any(endsWith(names,'/CONTEXT.md', ...
                'IgnoreCase',true))) ;
            testCase.verifyFalse(anyPathMatches(names, ...
                '/Example_[^/]*\.m$')) ;
            testCase.verifyFalse(anyPathMatches(names,'/run_[^/]*\.m$')) ;
            [~,untrackedName,untrackedExtension] = fileparts(untrackedFile) ;
            testCase.verifyFalse(any(endsWith(names, ...
                "/"+untrackedName+untrackedExtension))) ;
        end

        function packageHasRequiredMetadata(testCase)
            toolboxFile = package_toolbox(fullfile(testCase.Folder,'metadata')) ;
            testCase.verifyEqual(string(matlab.addons.toolbox.toolboxVersion( ...
                toolboxFile)),"1.1.0") ;
            unpacked = fullfile(testCase.Folder,'metadata-unpacked') ;
            unzip(toolboxFile,unpacked) ;
            manifests = dir(fullfile(unpacked,'**','*.xml')) ;
            text = "" ;
            for i = 1:numel(manifests)
                text = text+newline+string(fileread(fullfile( ...
                    manifests(i).folder,manifests(i).name))) ;
            end
            testCase.verifyTrue(contains(text,'Non-Ideal Reactor Plus')) ;
            testCase.verifyTrue(contains(text,'Javier Berenguer Sabater')) ;
            testCase.verifyTrue(contains(text,'R2025b')) ;
            configuration = fileread(fullfile(unpacked,'metadata', ...
                'configuration.xml')) ;
            testCase.verifyTrue(contains(configuration, ...
                '<matlabPath></matlabPath>')) ;
            testCase.verifyTrue(contains(configuration, ...
                '<matlabPath>/01_core</matlabPath>')) ;
            testCase.verifyTrue(contains(configuration, ...
                '<matlabPath>/02_modules</matlabPath>')) ;
            testCase.verifyTrue(contains(configuration, ...
                '<matlabPath>/02_modules/assets</matlabPath>')) ;
            testCase.verifyTrue(contains(configuration, ...
                '<matlabPath>/02_modules/simulink</matlabPath>')) ;
        end

        function libraryBrowserRegistersBothLibraries(testCase)
            registration = slblocks() ;
            testCase.verifyEqual(string({registration.Browser.Library}), ...
                ["NirpLibrary","NirpTracerLibrary"]) ;
            testCase.verifyEqual(string({registration.Browser.Name}), ...
                ["Non-Ideal Reactor Plus", ...
                "Non-Ideal Reactor Plus - Network RTD (tracer)"]) ;
        end

        function setupAddsCoreAndSimulatesWithoutLauncher(testCase)
            coreFolder = fullfile(testCase.RepositoryRoot,'01_core') ;
            nirp.setup() ;   % missing libraries are built here, which also adds the core
            rmpathIfPresent(coreFolder) ;
            rmpathIfPresent(testCase.SimulinkFolder) ;
            libraryFile = nirp.setup() ;
            testCase.verifyTrue(contains([path pathsep], ...
                [coreFolder pathsep])) ;
            destination = fullfile(testCase.Folder,'setup-example') ;
            nirp.flowsheet.openExample('ex1_cstr_isothermal', ...
                'Folder',destination,'NoWindow',true) ;
            sim('ex1_cstr_isothermal') ;

            testCase.verifyTrue(isfile(libraryFile)) ;
        end

        function openExampleCopiesDictionaryAndSimulates(testCase)
            destination = fullfile(testCase.Folder,'writable-example') ;
            testCase.addTeardown(@() rmpathIfPresent(destination)) ;
            modelFile = nirp.flowsheet.openExample('ex1_cstr_isothermal', ...
                'Folder',destination,'NoWindow',true) ;
            testCase.verifyTrue(isfile(modelFile)) ;
            testCase.verifyTrue(isfile(fullfile(destination, ...
                'ex1_cstr_isothermal.sldd'))) ;
            sim('ex1_cstr_isothermal') ;
            tables = nirp.flowsheet.showResults( ...
                'ex1_cstr_isothermal','NoWindow',true) ;
            testCase.verifyEqual(tables.Product.Conversion, ...
                repmat(0.5,2,1),'AbsTol',1e-9) ;
        end

        function chooserIsAtLeastTwoAndHalfTimesWider(testCase)
            root = fileparts(fileparts(mfilename('fullpath'))) ;
            source = fileread(fullfile(root,'02_modules','+nirp', ...
                '+flowsheet','chooseExample.m')) ;
            token = regexp(source,"'ListSize',\s*\[(\d+)\s+(\d+)\]", ...
                'tokens','once') ;
            testCase.assertNotEmpty(token) ;
            testCase.verifyGreaterThanOrEqual(str2double(token{1}),400) ;
            testCase.verifyGreaterThanOrEqual(str2double(token{2}),210) ;
        end
    end
end

function createPlaceholder(file)
    [fileId,message] = fopen(file,'w') ;
    if fileId < 0, error('NIRP:TestSetup:FileCreationFailed','%s',message); end
    cleanupFile = onCleanup(@() fclose(fileId)) ;
    fprintf(fileId,'Not part of the application package.\n') ;
    clear cleanupFile
end

function deleteIfPresent(file)
    if isfile(file), delete(file); end
end

function names = archiveNames(folder)
    entries = dir(fullfile(folder,'**','*')) ;
    entries = entries(~[entries.isdir]) ;
    names = "/"+replace(string(fullfile({entries.folder},{entries.name})), ...
        string(folder)+filesep,"") ;
    names = replace(names,'\','/') ;
end

function tf = anyPathMatches(names,expression)
    tf = any(~cellfun('isempty',regexpi(cellstr(names),expression,'once'))) ;
end

function cleanup(testCase)
    bdclose('all') ;
    Simulink.data.dictionary.closeAll('-discard') ;
    evalin('base','clear nirpResults') ;
    Simulink.fileGenControl('setConfig','config',testCase.FileGenerationConfig) ;
    path(testCase.OriginalPath) ; % later tests need the application folders
end

function rmpathIfPresent(folder)
    if contains([path pathsep],[folder pathsep]), rmpath(folder) ; end
end
