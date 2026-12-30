classdef SmokeTest < matlab.unittest.TestCase
    
    properties (Access = private)
        RepoRoot
    end
    methods (TestClassSetup)
        function setupRoot(testCase)
            testFile = mfilename('fullpath');
            testCase.RepoRoot = fileparts(fileparts(testFile));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(testCase.RepoRoot));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture( ...
                fullfile(testCase.RepoRoot, 'steps')));
        end
    end

    methods (Test)
        % Test methods
        function runnerCodeAnalysis(testCase)
            % Test that the runner script pass code analysis
            runner_path = fullfile(testCase.RepoRoot, 'run_eeg_pipeline.m');
            diagnostics = codeIssues(runner_path);
            testCase.verifyFalse(any(diagnostics.Issues.('Severity')== 'error'), 'Code Errors in run_eeg_pipeline!');
        end

        function configCodeAnalysis(testCase)
            % Test that the configuration script pass code analysis
            config_path = fullfile(testCase.RepoRoot, 'eeg_pipeline_config.m');
            diagnostics = codeIssues(config_path);
            testCase.verifyFalse(any(diagnostics.Issues.('Severity')== 'error'), 'Code Errors in eeg_pipeline_config!');
        end

         function configHasSettingsForEveryPipelineStep(testCase)
            cfg = eeg_pipeline_config();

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
         
        function helpersCodeAnalysis(testCase)
            % Test that the helper functions pass code analysis
            helpers_path = fullfile(testCase.RepoRoot, 'steps', 'eeg_pipeline_helpers.m');
            diagnostics = codeIssues(helpers_path);
            testCase.verifyFalse(any(diagnostics.Issues.('Severity')== 'error'), 'Code Errors in pipeline_helpers!');
        end

        function stepsCodeAnalysis(testCase)
            % Test looping over steps, if they pass code analysis
            stepsDir = fullfile(testCase.RepoRoot, 'steps');
            files = dir(fullfile(stepsDir, "eeg_prep*.m"));
            for f = 1:numel(files)
                filePath = fullfile(files(f).folder, files(f).name);
                diagnostics = codeIssues(filePath);
                testCase.verifyFalse(any(diagnostics.Issues.('Severity')== 'error'), ...
                    sprintf('Code Errors in %s!', files(f).name));
            end
        end
        

    end

end