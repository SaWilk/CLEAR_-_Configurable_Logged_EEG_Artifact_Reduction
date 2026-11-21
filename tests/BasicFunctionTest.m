classdef BasicFunctionTest < matlab.unittest.TestCase

    properties
        RepoRoot
        OutputDir
        InputDir
        Config
        epochingModes
        taskLabels
        sessionLabels
    end
    
    methods (TestClassSetup)
        % Shared setup for the entire test class
        function setupPaths(testCase)
            testFile = mfilename('fullpath');
            testCase.RepoRoot = fileparts(fileparts(testFile)); % Root is grandparent folder of test script
            % set path fixtures for tests (like adding paths in functions)
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                testCase.RepoRoot));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(testCase.RepoRoot, 'steps')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(testCase.RepoRoot, 'tests')));

            outputFixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture);
            testCase.OutputDir = outputFixture.Folder;

            rawFixtureDir = fullfile(testCase.RepoRoot, 'tests', 'data', 'eeg');
            testCase.assertTrue(exist(rawFixtureDir, 'dir') == 7, ...
                sprintf('Test input folder not found: %s', rawFixtureDir));

            testCase.InputDir = fullfile(testCase.OutputDir, 'raw'); % copy data outside of repo to simulate "real context"
            [~, ~] = mkdir(testCase.InputDir);
            fixtureEntries = dir(rawFixtureDir);
            fixtureEntries = fixtureEntries(~ismember( ...
                {fixtureEntries.name}, {'.', '..'}));
            testCase.assertNotEmpty(fixtureEntries, ...
                sprintf('Test input folder is empty: %s', rawFixtureDir));

            for entryIndex = 1:numel(fixtureEntries)
                sourcePath = fullfile(rawFixtureDir, fixtureEntries(entryIndex).name);
                targetPath = fullfile(testCase.InputDir, fixtureEntries(entryIndex).name);
                [copied, message] = copyfile(sourcePath, targetPath);
                testCase.assertTrue(copied, ...
                    sprintf('Could not stage test input "%s": %s', sourcePath, message));
            end

            repoRootPrefix = string(testCase.RepoRoot) + filesep;
            testCase.assertFalse(startsWith(string(testCase.InputDir), ...
                repoRootPrefix, 'IgnoreCase', true), ...
                'Pipeline input data must be staged outside the repository.');
        end
    end

    methods (TestMethodSetup)
        % Setup for each test
        function setupConfig(testCase)
            cfg = eeg_pipeline_config(); % suppress warnings about function handles?

            cfg.pipeline.name        = "PipeTest"; % set recognizable name: project name used in cfg and logsheader
            cfg.constants.log_prefix_master = "runtest"; % master log filename prefix

            local_paths = eeg_pipeline_local_paths_from_txt(); % TODO: check if test can find resources/PATHS.txt and use it (otherwise move it to temp folder and adjust specified paths in textfile to match test structure
            cfg.paths.profile_paths = local_paths;
            cfg.paths.source_eeg_root = string(testCase.InputDir);
            cfg.paths.source_beh_root = string(testCase.InputDir);
            cfg.paths.bids_root = string(testCase.InputDir);
            cfg.paths.derivatives_root = string(fullfile(testCase.OutputDir, 'derivatives'));
            cfg.paths.logs_dir = string(fullfile(testCase.OutputDir, 'logs'));

            cfg.toolboxes.path_eeglab_pc     = string(local_paths.toolboxes.eeglab_pc); % CHECK: if test runs on github: how are dependencies/toolboxes called?
            cfg.toolboxes.path_eeglab_server = string(local_paths.toolboxes.eeglab_server);
            cfg.toolboxes.path_eeglab_hpc    = string(local_paths.toolboxes.eeglab_hpc);

            cfg.toolboxes.path_faster_pc     = string(local_paths.toolboxes.faster_pc);
            cfg.toolboxes.path_faster_server = string(local_paths.toolboxes.faster_server);
            cfg.toolboxes.path_faster_hpc    = string(local_paths.toolboxes.faster_hpc);

            cfg.toolboxes.path_erplab_pc     = string(local_paths.toolboxes.erplab_pc);
            cfg.toolboxes.path_erplab_server = string(local_paths.toolboxes.erplab_server);
            cfg.toolboxes.path_erplab_hpc    = string(local_paths.toolboxes.erplab_hpc);

            cfg.steps.enable_downstream_rerun = false;

            testCase.epochingModes = ["baseline", "event_locked"];
            testCase.taskLabels = ["rest", "door"];
            testCase.sessionLabels = ["01", "02"];
            testCase.Config = cfg;
        end
    end

    methods (Test)
       
        function BIDSconversionWorks(testCase)
            testCase.assertTrue(exist(testCase.InputDir, 'dir') == 7, ...
                'The raw fixture folder must be staged outside the repository.');

            for modeIndex = 1:numel(testCase.taskLabels)
                taskLabel = testCase.taskLabels(modeIndex);
                sessionLabel = testCase.sessionLabels(modeIndex);
                bidsRoot = fullfile(testCase.OutputDir, 'bids', char(taskLabel));

                cfg = testCase.Config;
                cfg.bids.task_label = taskLabel;
                cfg.bids.session_label = sessionLabel;
                cfg.prep_01.task_label = taskLabel;
                cfg.prep_01.session_label = sessionLabel;
                cfg.prep_01.do_eeg = true;
                cfg.prep_01.do_beh = false;
                cfg.prep_01.raw_eeg_regex = sprintf( ...
                    '^sub-(\\d+)_ses-[^_]+_task-%s(?:_run-(\\d+))?(?:_eeg)?\\.vhdr$', ...
                    char(taskLabel));
                cfg.paths.bids_root = string(bidsRoot);
                cfg.paths.derivatives_root = string(fullfile(testCase.OutputDir, ...
                    'derivatives', char(taskLabel)));
                cfg.paths.logs_dir = string(fullfile(testCase.OutputDir, ...
                    'logs', char(taskLabel)));

                repoRootPrefix = string(testCase.RepoRoot) + filesep;
                testCase.assertFalse(startsWith(string(bidsRoot), ...
                    repoRootPrefix, 'IgnoreCase', true), ...
                    'BIDS conversion output must be outside the repository.');

                headerFiles = dir(fullfile(testCase.InputDir, '*.vhdr'));
                subjectIds = {};
                for headerIndex = 1:numel(headerFiles)
                    tokens = regexp(headerFiles(headerIndex).name, ...
                        char(cfg.prep_01.raw_eeg_regex), 'tokens', 'once');
                    if isempty(tokens)
                        continue;
                    end
                    subjectIds{end+1} = sprintf('%03d', str2double(tokens{1})); %#ok<AGROW>
                end
                subjectIds = unique(subjectIds, 'stable');
                testCase.assertNotEmpty(subjectIds, sprintf( ...
                    'No raw EEG header (.vhdr) matched task "%s" with raw_eeg_regex.', ...
                    char(taskLabel)));

                helpers = eeg_pipeline_helpers(fullfile(testCase.OutputDir, ...
                    'step01-bootstrap.log'));

                for subjectIndex = 1:numel(subjectIds)
                    subjectId = subjectIds{subjectIndex};
                    paths = helpers.build_paths(cfg, subjectId);
                    stepOut = eeg_prep01_bids_formatting( ...
                        subjectId, cfg, paths, helpers);

                    testCase.verifyTrue(stepOut.ok, sprintf( ...
                        'Step 01 failed for sub-%s and task-%s: %s', ...
                        subjectId, char(taskLabel), stepOut.message));

                    eegDir = fullfile(bidsRoot, ['sub-' subjectId], ...
                        ['ses-' char(sessionLabel)], 'eeg');
                    testCase.verifyTrue(exist(eegDir, 'dir') == 7, sprintf( ...
                        'Missing BIDS EEG directory: %s', eegDir));

                    matchingHeaders = dir(fullfile(eegDir, sprintf( ...
                        'sub-%s_ses-%s_task-%s*_eeg.vhdr', ...
                        subjectId, char(sessionLabel), char(taskLabel))));
                    testCase.verifyNotEmpty(matchingHeaders, sprintf( ...
                        'Missing renamed BIDS header (.vhdr) for sub-%s, ses-%s, task-%s.', ...
                        subjectId, char(sessionLabel), char(taskLabel)));

                    for fileIndex = 1:numel(matchingHeaders)
                        [~, baseName] = fileparts(matchingHeaders(fileIndex).name);
                        baseName = erase(baseName, '_eeg');
                        testCase.verifyTrue(isfile(fullfile(eegDir, [baseName '_eeg.vmrk'])), ...
                            'Marker (.vmrk) file was not copied.');
                        testCase.verifyTrue(isfile(fullfile(eegDir, [baseName '_eeg.eeg'])) || ...
                            isfile(fullfile(eegDir, [baseName '_eeg.dat'])), ...
                            'EEG data (.eeg) is missing from BIDS directory.');
                    end
                end
            end
        end

        function PipelineHasExpectedOutputs(testCase)

            cfg = testCase.Config;

            cfg.steps.prep_01_bids_formatting.run = true;
            cfg.steps.prep_02_triggerfix.run = false;
            cfg.steps.prep_03_until_ica.run = true;
            cfg.steps.prep_04_for_ica.run = true;
            cfg.steps.prep_05_after_ica_runica.run = true;
            cfg.steps.prep_06_until_epoching_runica.run = true;

            epochingModes = testCase.epochingModes;
            taskLabels = testCase.taskLabels;

            expectedDerivativeDirectories = [ ...
                "01_trigger_fix"
                "02_until_ica"
                "03_for_ica"
                "04_after_ica_runica"
                "05_until_epoching_runica"
                "06_epoched_runica"
                "qc"];

            for modeIndex = 1:numel(epochingModes)
                modeName = epochingModes(modeIndex);
                cfg = testCase.Config;
                cfg.prep_06.epoching_mode = epochingModes(modeIndex);
                cfg.bids.task_label = taskLabels(modeIndex);
                cfg.prep_01.task_label = taskLabels(modeIndex);
                cfg.steps.enable_downstream_rerun = false;
                cfg.steps.prep_01_bids_formatting.run = true;
                cfg.steps.prep_02_triggerfix.run = false;
                cfg.parallel.enable = false;

                derivativesDir = fullfile(testCase.OutputDir, ...
                    char(modeName), 'derivatives');
                cfg.paths.derivatives_root = string(derivativesDir);
                cfg.paths.logs_dir = string(fullfile(derivativesDir, 'logs'));
                repoRootPrefix = string(testCase.RepoRoot) + filesep;
                testCase.assertFalse(startsWith(string(derivativesDir), ...
                    repoRootPrefix, 'IgnoreCase', true), ...
                    'Pipeline outputs must be written outside the repository.');

                inputPattern = sprintf('*task-%s*_eeg.vhdr', char(taskLabels(modeIndex)));
                inputFiles = dir(fullfile(char(testCase.InputDir), '**', inputPattern));
                testCase.assertNotEmpty(inputFiles, sprintf( ...
                    'No input EEG file found for task "%s" under %s.', ...
                    char(taskLabels(modeIndex)), testCase.InputDir));

                run_eeg_pipeline(cfg);

                for directoryIndex = 1:numel(expectedDerivativeDirectories)
                    expectedDir = fullfile(derivativesDir, ...
                        char(expectedDerivativeDirectories(directoryIndex)));
                    testCase.verifyEqual(exist(expectedDir, 'dir'), 7, ...
                        sprintf('Expected directory was not created: %s', expectedDir));
                end

                epochedDir = fullfile(derivativesDir, '06_epoched_runica');
                epochedFiles = dir(fullfile(epochedDir, '**', '*.set'));
                testCase.verifyNotEmpty(epochedFiles, sprintf( ...
                    'No final .set output was created for mode "%s".', modeName));

                % Add confirmed, mode-specific relative output paths here.
                expectedOutputFiles = strings(0, 1);
                for outputIndex = 1:numel(expectedOutputFiles)
                    expectedPath = fullfile(derivativesDir, ...
                        char(expectedOutputFiles(outputIndex)));
                    testCase.verifyTrue(isfile(expectedPath), ...
                        sprintf('Expected output was not created: %s', expectedPath));
                end
            end
        end
    end

end