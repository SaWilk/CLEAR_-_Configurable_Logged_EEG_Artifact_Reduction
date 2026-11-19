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
            cfg = eeg_pipeline_config(); % suppress warnings about function handles?

            cfg.pipeline.name        = "PipeTest"; % set recognizable name: project name used in cfg and logsheader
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
       

        function PipelineHasExpectedOutputs(testCase)
            cfg = testCase.Config;
            cfg.prep_06.epoching_mode  = "baseline";





        end
    end

end