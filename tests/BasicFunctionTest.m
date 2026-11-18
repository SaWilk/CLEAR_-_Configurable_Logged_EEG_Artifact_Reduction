classdef BasicFunctionTest < matlab.unittest.TestCase

    properties
        RepoRoot
        OutputDir
        Config
    end
    
    methods (TestClassSetup)
        % Shared setup for the entire test class
        function setupPaths(testCase)
            testFile = mfilename('fullpath');
            testCase.RepoRoot = fileparts(fileparts(testFile));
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
        end

    end

    methods (TestMethodSetup)
        % Setup for each test
        function setupConfig(testCase)
            cfg = eeg_pipeline_config();

            cfg.pipeline.name        = "PipeTest"; % set recognizable name: project name used in cfg and logsheader
            cfg.pipeline.step_prefix = "runtest"; % step 02-06 function prefix, needed to find step-functions. Keep as "eeg" unless you have a good reason to change it.

            cfg.constants.log_prefix_master = "runtest"; % master log filename prefix

            cfg.bids.dataset_folder_name = "example";   % BIDS dataset folder name (if you have multiple datasets in the same raw folder)
            cfg.bids.session_label       = "01";   % BIDS session label

            local_paths = eeg_pipeline_local_paths_from_txt();
            cfg.paths.profile_paths = local_paths;
            cfg.toolboxes.path_eeglab_pc     = string(local_paths.toolboxes.eeglab_pc);
            cfg.toolboxes.path_eeglab_server = string(local_paths.toolboxes.eeglab_server);
            cfg.toolboxes.path_eeglab_hpc    = string(local_paths.toolboxes.eeglab_hpc);

            cfg.toolboxes.path_faster_pc     = string(local_paths.toolboxes.faster_pc);
            cfg.toolboxes.path_faster_server = string(local_paths.toolboxes.faster_server);
            cfg.toolboxes.path_faster_hpc    = string(local_paths.toolboxes.faster_hpc);

            cfg.toolboxes.path_erplab_pc     = string(local_paths.toolboxes.erplab_pc);
            cfg.toolboxes.path_erplab_server = string(local_paths.toolboxes.erplab_server);
            cfg.toolboxes.path_erplab_hpc    = string(local_paths.toolboxes.erplab_hpc);

            testCase.Config = cfg;
        end
    end

    methods (Test)
        function configHasSettingsForEveryPipelineStep(testCase)
            cfg = testCase.Config;

            testCase.assertTrue(isstruct(cfg), ...
                'eeg_pipeline_config must return a struct.');
            testCase.assertTrue(isfield(cfg, 'steps') && isstruct(cfg.steps), ...
                'Configuration must contain a steps struct.');
            testCase.assertTrue(isfield(cfg, 'step_fns') && isstruct(cfg.step_fns), ...
                'Configuration must contain a step_fns struct.');

            expectedSteps = {
                'prep_01_bids_formatting'
                'prep_02_triggerfix'
                'prep_03_until_ica'
                'prep_04_ica'
                'prep_05_after_ica'
                'prep_06_epoching'
            };
            configuredSteps = fieldnames(cfg.steps);
            configuredSteps(strcmp(configuredSteps, 'enable_downstream_rerun')) = [];

            testCase.verifyEqual(sort(fieldnames(cfg.step_fns)), sort(expectedSteps), ...
                'step_fns must include every planned pipeline step.');
            testCase.verifyEqual(sort(configuredSteps), sort(expectedSteps), ...
                'steps must include settings for every planned pipeline step.');

            requiredSettings = {'run', 'overwrite_mode', 'overwrite_if_older_than'};
            for stepIndex = 1:numel(expectedSteps)
                stepName = expectedSteps{stepIndex};
                if ~isfield(cfg.steps, stepName)
                    continue
                end

                stepSettings = cfg.steps.(stepName);
                testCase.verifyTrue(isstruct(stepSettings), ...
                    sprintf('Settings for %s must be a struct.', stepName));
                if ~isstruct(stepSettings)
                    continue
                end

                testCase.verifyTrue(all(isfield(stepSettings, requiredSettings)), ...
                    sprintf('Settings for %s must include run and overwrite options.', stepName));
            end
        end

        function PipelineHasExpectedOutputs(testCase)
            cfg = testCase.Config;
            cfg.prep_06.epoching_mode  = "baseline";





        end
    end

end