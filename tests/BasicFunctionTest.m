classdef BasicFunctionTest < matlab.unittest.TestCase

    properties
        RepoRoot
        OutputDir
        InputDir
        Config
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
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(testCase.RepoRoot, 'tests', 'resources')));

            outputFixture = testCase.applyFixture( ...
                matlab.unittest.fixtures.TemporaryFolderFixture);
            testCase.OutputDir = outputFixture.Folder;

            % check that testdata can be found
            rawFixtureDir = fullfile(testCase.RepoRoot, 'tests', 'resources', 'data');
            testCase.assertTrue(exist(rawFixtureDir, 'dir') == 7, ...
                sprintf('Test input folder not found: %s', rawFixtureDir));

            testCase.InputDir = fullfile(testCase.OutputDir, 'data'); % copy data outside of repo to simulate "real context"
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

            cfg.bids.dataset_folder_name = "data";   % BIDS dataset folder name (if you have multiple datasets in the same raw folder)
            cfg.bids.session_label       = "01";   % BIDS session label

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

            cfg.constants.valid_sub_id_regex = '^\d{5}$';
            cfg.prep_01.raw_eeg_regex = '^sub-(\d{5})_ses-\d+_task-[^.]+\.vhdr$';

            cfg.bids.session_label = "1";

            testCase.Config = cfg;
        end
    end

    methods (Test)
       

        function PipelineHasExpectedOutputs(testCase)
            modeNames = ["baseline", "event-locked"];
            epochingModes = ["baseline", "event_locked"];
            taskLabels = ["rest", "door"];
            expectedDerivativeDirectories = [ ...
                "01_trigger_fix"
                "02_until_ica"
                "03_for_ica"
                "04_after_ica_runica"
                "05_until_epoching_runica"
                "06_epoched_runica"
                "qc"];

            for modeIndex = 1:numel(modeNames)
                modeName = modeNames(modeIndex);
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