function toolboxFile = package_toolbox(outputFolder)
%PACKAGE_TOOLBOX Build the distributable Non-Ideal Reactor Plus toolbox.
%   TOOLBOXFILE = PACKAGE_TOOLBOX(OUTPUTFOLDER) creates a clean staging
%   copy from Git-tracked application files, generates both Simulink
%   libraries, and packages the application as NonIdealReactorPlus.mltbx.
% =========================================================================
% Javier Berenguer Sabater
% Created: October 2, 2026. Last update: December 19, 2026
% =========================================================================

    arguments
        outputFolder (1,:) char = fileparts(fileparts( ...
            mfilename('fullpath')))
    end
    version = '1.1.0' ;
    repoRoot = fileparts(fileparts(mfilename('fullpath'))) ;
    trackedFiles = gitTrackedApplicationFiles(repoRoot) ;
    if ~isfolder(outputFolder), mkdir(outputFolder) ; end
    outputFolder = char(java.io.File(outputFolder).getCanonicalPath()) ;
    stagingRoot = tempname(outputFolder) ;
    mkdir(stagingRoot) ;
    cleanupStaging = onCleanup(@() removeStaging(stagingRoot)) ;

    copyApplication(repoRoot,stagingRoot,trackedFiles) ;
    coreFolder = fullfile(stagingRoot,'01_core') ;
    modulesFolder = fullfile(stagingRoot,'02_modules') ;
    assetsFolder = fullfile(modulesFolder,'assets') ;
    simulinkFolder = fullfile(modulesFolder,'simulink') ;
    toolboxPaths = {stagingRoot,coreFolder,modulesFolder,assetsFolder, ...
        simulinkFolder} ;
    oldPath = path ;
    cleanupPath = onCleanup(@() path(oldPath)) ;
    removeFolderTreeFromPath(repoRoot) ;
    addpath(toolboxPaths{:},'-begin') ;
    clear build_library build_tracer_library
    build_library(simulinkFolder) ;
    build_tracer_library(simulinkFolder) ;

    toolboxFile = fullfile(outputFolder,'NonIdealReactorPlus.mltbx') ;
    if isfile(toolboxFile), delete(toolboxFile) ; end
    options = matlab.addons.toolbox.ToolboxOptions(stagingRoot, ...
        '8f50a73a-8ea5-4ab8-a01f-45f4e0966489') ;
    options.ToolboxName = 'Non-Ideal Reactor Plus' ;
    options.ToolboxVersion = version ;
    options.AuthorName = 'Javier Berenguer Sabater' ;
    options.Summary = 'Analysis and simulation of ideal and non-ideal chemical reactors.' ;
    options.Description = ['Non-Ideal Reactor Plus MATLAB app and Simulink libraries. ' ...
        'Requires MATLAB R2025b, Simulink, Optimization Toolbox, Global ' ...
        'Optimization Toolbox, Symbolic Math Toolbox, Curve Fitting Toolbox, ' ...
        'and Statistics and Machine Learning Toolbox. Simscape is not required. ' ...
        'Start the app by running NonIdealReactorPlus or from the MATLAB Apps ' ...
        'tab. Both libraries are available in the Simulink Library Browser.'] ;
    options.MinimumMatlabRelease = 'R2025b' ;
    options.ToolboxFiles = packageFiles(stagingRoot) ;
    options.ToolboxMatlabPath = toolboxPaths ;
    options.AppGalleryFiles = {fullfile(stagingRoot,'NonIdealReactorPlus.m')} ;
    options.OutputFile = toolboxFile ;
    matlab.addons.toolbox.packageToolbox(options) ;
    path(oldPath) ;
    clear cleanupPath
    clear build_library build_tracer_library
    clear cleanupStaging
end

function files = gitTrackedApplicationFiles(repoRoot)
    quotedRoot = quoteCommandArgument(repoRoot) ;
    [status,output] = system('git --version') ;
    if status ~= 0
        error('NIRP:ToolboxPackaging:GitUnavailable', ...
            'Git is required to package the toolbox but is not available: %s', ...
            strtrim(output)) ;
    end
    [status,output] = system(sprintf( ...
        'git -C %s rev-parse --show-toplevel',quotedRoot)) ;
    if status ~= 0
        error('NIRP:ToolboxPackaging:NotRepository', ...
            'The application folder must be a Git repository: %s', ...
            strtrim(output)) ;
    end
    repositoryTop = char(java.io.File(strtrim(output)).getCanonicalPath()) ;
    canonicalRoot = char(java.io.File(repoRoot).getCanonicalPath()) ;
    if ~strcmpi(repositoryTop,canonicalRoot)
        error('NIRP:ToolboxPackaging:NotRepositoryRoot', ...
            'The application folder is not the root of its Git repository.') ;
    end
    [status,output] = system(sprintf( ...
        'git -C %s -c core.quotepath=false ls-files --cached',quotedRoot)) ;
    if status ~= 0
        error('NIRP:ToolboxPackaging:GitLsFilesFailed', ...
            'Unable to list Git-tracked application files: %s', ...
            strtrim(output)) ;
    end
    files = splitlines(string(output)) ;
    files = files(strlength(files) > 0) ;
    excluded = false(size(files)) ;
    for i = 1:numel(files)
        excluded(i) = isExcludedPath(files(i)) ;
    end
    files = files(~excluded) ;
end

function argument = quoteCommandArgument(value)
    argument = ['"' strrep(value,'"','\"') '"'] ;
end

function copyApplication(sourceRoot,destinationRoot,relativeFiles)
    for i = 1:numel(relativeFiles)
        relativePath = strrep(char(relativeFiles(i)),'/',filesep) ;
        source = fullfile(sourceRoot,relativePath) ;
        if ~isfile(source)
            error('NIRP:ToolboxPackaging:TrackedFileMissing', ...
                'Git-tracked file is missing from the worktree: %s', ...
                char(relativeFiles(i))) ;
        end
        destination = fullfile(destinationRoot,relativePath) ;
        destinationFolder = fileparts(destination) ;
        if ~isfolder(destinationFolder), mkdir(destinationFolder) ; end
        [copied,message] = copyfile(source,destination) ;
        if ~copied
            error('NIRP:ToolboxPackaging:CopyFailed', ...
                'Unable to copy %s into the staging folder: %s', ...
                char(relativeFiles(i)),message) ;
        end
    end
end

function files = packageFiles(root)
    entries = dir(fullfile(root,'**','*')) ;
    entries = entries(~[entries.isdir]) ;
    paths = string(fullfile({entries.folder},{entries.name}))' ;
    relative = erase(paths,string(root)+filesep) ;
    excluded = false(size(relative)) ;
    for i = 1:numel(relative)
        excluded(i) = isExcludedPath(relative(i)) ;
    end
    files = cellstr(paths(~excluded)) ;
end

function removeFolderTreeFromPath(folder)
    entries = split(string(path),pathsep) ;
    inFolderTree = strcmpi(entries,folder) | startsWith(entries, ...
        string(folder)+filesep,'IgnoreCase',true) ;
    path(strjoin(entries(~inFolderTree),pathsep)) ;
end

function tf = isExcludedPath(relativePath)
    pathText = lower(replace(string(relativePath),'\','/')) ;
    parts = split(pathText,'/') ;
    excludedFolders = ["03_tests","scripts","c__","release","slprj", ...
        "_privado","tareas"] ;
    tf = any(ismember(parts,excludedFolders)) || ...
        any(startsWith(parts,'.git')) || ...
        any(parts == "context.md") || ...
        startsWith(pathText,'02_modules/simulink/examples/') || ...
        endsWith(pathText,[".mltbx",".slxc",".asv"]) ;
end

function removeStaging(folder)
    if isfolder(folder), rmdir(folder,'s') ; end
end
