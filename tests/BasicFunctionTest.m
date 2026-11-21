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

            local_paths = eeg_pipeline_local_paths_from_txt(); % TODO: check if test can find PATHS.txt and use it (otherwise move it to temp folder and adjust specified paths in textfile to match test structure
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
            epochingModes = testCase.epochingModes;
            taskLabels = testCase.taskLabels;
            sessionLabels = testCase.sessionLabels;

            for modeIndex = 1:numel(epochingModes)
                modeName = epochingModes(modeIndex);
                cfg = testCase.Config;
                cfg.prep_06.epoching_mode = epochingModes(modeIndex);
                cfg.bids.task_label = taskLabels(modeIndex);
                cfg.bids.session_label = sessionLabels(modeIndex);
                cfg.prep_01.task_label = taskLabels(modeIndex);
                cfg.prep_01.session_label = sessionLabels(modeIndex);
                cfg.prep_01.raw_eeg_regex = sprintf( ...
                    '^sub-(\\d+)_ses-[^_]+_task-%s(?:_run-(\\d+))?\\.vhdr$', ...
                    char(taskLabels(modeIndex)));
                cfg.steps.enable_downstream_rerun = false;
                cfg.steps.prep_01_bids_formatting.run = true;
                cfg.steps.prep_02_triggerfix.run = false;
                cfg.steps.prep_03_until_ica.run = true;
                cfg.steps.prep_04_ica.run = true;
                cfg.steps.prep_05_after_ica.run = true;
                cfg.steps.prep_06_epoching.run = true;
                cfg.parallel.enable = false;
                cfg.prep_04.ica_method = "runica";
                cfg.prep_04.write_run_qc_table = true;
                cfg.prep_04.write_subject_qc_table = true;
                cfg.prep_05.write_component_table = true;
                cfg.prep_05.write_run_summary_table = true;
                cfg.prep_05.write_subject_summary_table = true;
                cfg.prep_05.iclabel_other_remove_thr = 1.0;
                cfg.prep_06.min_trials_per_condition_enable = true;
                cfg.prep_06.min_trials_per_condition_min_n = 3;
                if modeIndex == 2
                    cfg.prep_06.events_phase = {'S  3', 'S  4'};
                    cfg.prep_06.min_trials_per_condition_codes = { ...
                        'reward', {'S  3'}; ...
                        'no_reward', {'S  4'}};
                end

                modeOutputDir = fullfile(testCase.OutputDir, char(modeName));
                bidsRoot = fullfile(modeOutputDir, 'bids');
                derivativesDir = fullfile(modeOutputDir, 'derivatives');
                cfg.paths.bids_root = string(bidsRoot);
                cfg.paths.derivatives_root = string(derivativesDir);
                cfg.paths.logs_dir = string(fullfile(modeOutputDir, 'logs'));
                repoRootPrefix = string(testCase.RepoRoot) + filesep;
                testCase.assertFalse(startsWith(string(modeOutputDir), ...
                    repoRootPrefix, 'IgnoreCase', true), ...
                    'Pipeline outputs must be written outside the repository.');

                inputPattern = sprintf('*task-%s.vhdr', char(taskLabels(modeIndex)));
                inputFiles = dir(fullfile(char(testCase.InputDir), inputPattern));
                testCase.assertNotEmpty(inputFiles, sprintf( ...
                    'No input EEG file found for task "%s" under %s.', ...
                    char(taskLabels(modeIndex)), testCase.InputDir));

                cfg.prep_03.crop_to_task_markers = true;
                cfg.prep_03.crop_start_marker_occurrence = "first";
                cfg.prep_03.crop_end_marker_occurrence = "first";
                cfg.prep_03.break_crop_method = "off";
                cfg.prep_03.write_break_cropping_qc = true;
                cfg.prep_03.write_run_summary_table = true;
                if modeIndex == 1
                    cfg.prep_03.crop_start_marker = 'S 11';
                    cfg.prep_03.crop_end_marker = 'S  4';
                else
                    cfg.prep_03.crop_start_marker = 'S  1';
                    cfg.prep_03.crop_end_marker = 'S 10';
                end

                run_eeg_pipeline(cfg);

                runBase = sprintf('sub-001_ses-%s_task-%s', ...
                    char(sessionLabels(modeIndex)), char(taskLabels(modeIndex)));
                runBase = [runBase '_eeg'];
                expectedDataFiles = {
                    fullfile(derivativesDir, '02_until_ica', 'sub-001', ...
                        [runBase '_preica.set'])
                    fullfile(derivativesDir, '02_until_ica', 'sub-001', ...
                        [runBase '_preica.fdt'])
                    fullfile(derivativesDir, '03_for_ica', 'sub-001', ...
                        [runBase '_forica.set'])
                    fullfile(derivativesDir, '03_for_ica', 'sub-001', ...
                        [runBase '_forica.fdt'])
                    };
                for outputIndex = 1:numel(expectedDataFiles)
                    testCase.verifyTrue(isfile(expectedDataFiles{outputIndex}), ...
                        sprintf('Expected Step 03 output was not created: %s', ...
                        expectedDataFiles{outputIndex}));
                end

                appliedSet = fullfile(derivativesDir, ...
                    '04_after_ica_runica', 'sub-001', ...
                    [runBase '_ica_applied.set']);
                testCase.verifyTrue(isfile(appliedSet), ...
                    sprintf('Expected Step 04 output was not created: %s', appliedSet));
                testCase.verifyTrue(isfile(strrep(appliedSet, '.set', '.fdt')), ...
                    sprintf('Step 04 .fdt companion was not created for: %s', appliedSet));

                icaQcDir = fullfile(derivativesDir, 'qc', 'sub-001', 'runica');
                testCase.verifyTrue(isfile(fullfile(icaQcDir, ...
                    ['sub-001_' runBase '_prep04_ica_qc.csv'])), ...
                    'Step 04 per-run ICA QC CSV was not created.');
                testCase.verifyTrue(isfile(fullfile(icaQcDir, ...
                    'sub-001_prep04_ica_summary.csv')), ...
                    'Step 04 subject ICA summary CSV was not created.');
                testCase.verifyTrue(isfile(fullfile(derivativesDir, 'qc', ...
                    [char(cfg.qc.run_timestamp) '_ica_qc_overview.csv'])), ...
                    'Runner ICA QC overview CSV was not created.');

                cleanedSet = fullfile(derivativesDir, ...
                    '05_until_epoching_runica', 'sub-001', ...
                    [runBase '_until_epoching.set']);
                testCase.verifyTrue(isfile(cleanedSet), ...
                    sprintf('Expected Step 05 output was not created: %s', cleanedSet));
                testCase.verifyTrue(isfile(strrep(cleanedSet, '.set', '.fdt')), ...
                    sprintf('Step 05 .fdt companion was not created for: %s', cleanedSet));

                step05QcDir = fullfile(derivativesDir, ...
                    'qc', '05_ica_comps', 'sub-001', 'runica');
                testCase.verifyTrue(isfile(fullfile(step05QcDir, ...
                    ['sub-001_' runBase '_iclabel_components.csv'])), ...
                    'Step 05 component table CSV was not created.');
                testCase.verifyTrue(isfile(fullfile(step05QcDir, ...
                    ['sub-001_' runBase '_prep05_run_summary.csv'])), ...
                    'Step 05 per-run summary CSV was not created.');
                testCase.verifyTrue(isfile(fullfile(step05QcDir, ...
                    'sub-001_prep05_summary.csv')), ...
                    'Step 05 subject summary CSV was not created.');

                badChannelDir = fullfile(derivativesDir, 'qc', '03_bad_chans');
                testCase.verifyNotEmpty(dir(fullfile(badChannelDir, ...
                    sprintf('*_sub-001_%s_bad_chans.csv', runBase))), ...
                    'Step 03 per-run bad-channel QC CSV was not created.');
                testCase.verifyTrue(isfile(fullfile(badChannelDir, ...
                    [char(cfg.qc.run_timestamp) '_bad_channels_all_subjects.csv'])), ...
                    'Step 03 all-subject bad-channel QC CSV was not created.');
                testCase.verifyTrue(isfile(fullfile(badChannelDir, ...
                    [char(cfg.qc.run_timestamp) '_bad_channels_by_reason.csv'])), ...
                    'Step 03 bad-channel-by-reason QC CSV was not created.');

                trainingQcDir = fullfile(derivativesDir, 'qc', '03_ica_training');
                testCase.verifyTrue(isfile(fullfile(trainingQcDir, ...
                    [char(cfg.qc.run_timestamp) '_' runBase '_prep03_run_summary.csv'])), ...
                    'Step 03 per-run ICA-training summary CSV was not created.');
                testCase.verifyTrue(isfile(fullfile(trainingQcDir, ...
                    [char(cfg.qc.run_timestamp) '_prep03_ica_training_all_subjects.csv'])), ...
                    'Step 03 combined ICA-training summary CSV was not created.');

                step06Dir = fullfile(derivativesDir, '06_epoched_runica', 'sub-001');
                epochedSet = fullfile(step06Dir, [runBase '_epoched_final.set']);
                testCase.verifyTrue(exist(step06Dir, 'dir') == 7, ...
                    'Step 06 subject output directory was not created.');
                testCase.verifyTrue(isfile(epochedSet), ...
                    sprintf('Expected Step 06 output was not created: %s', epochedSet));
                testCase.verifyTrue(isfile(strrep(epochedSet, '.set', '.fdt')), ...
                    sprintf('Step 06 .fdt companion was not created for: %s', epochedSet));

                step06QcDir = fullfile(derivativesDir, ...
                    'qc', '06_epoch_rej', 'runica');
                step06RunSummary = fullfile(step06QcDir, sprintf( ...
                    '%s_sub-001_%s_prep06_run_summary.csv', ...
                    char(cfg.qc.run_timestamp), runBase));
                testCase.verifyTrue(isfile(step06RunSummary), ...
                    'Step 06 per-run summary CSV was not created.');
                testCase.verifyTrue(isfile(fullfile(step06QcDir, sprintf( ...
                    '%s_sub-001_%s_epoch_rej.csv', ...
                    char(cfg.qc.run_timestamp), runBase))), ...
                    'Step 06 per-run epoch-rejection CSV was not created.');
                testCase.verifyTrue(isfile(fullfile(step06QcDir, ...
                    [char(cfg.qc.run_timestamp) '_sub-001_prep06_summary.csv'])), ...
                    'Step 06 subject summary CSV was not created.');

                step06Summary = readtable(step06RunSummary, ...
                    'Delimiter', char(cfg.prep_06.qc_table_delimiter));
                testCase.verifyTrue(all(string(step06Summary.status) == "saved"), ...
                    'Step 06 should save an output for every expected condition.');
                testCase.verifyTrue(all(step06Summary.n_epochs_kept >= 3), ...
                    'Step 06 should retain at least three epochs per expected condition.');
                if modeIndex == 2
                    testCase.verifyTrue(all(ismember( ...
                        ["reward"; "no_reward"], string(step06Summary.condition))), ...
                        'Event-locked Step 06 summary is missing a configured condition.');
                end

                step06SummaryRoot = fullfile(derivativesDir, 'qc', '06_epoch_rej');
                aggregateSummaryNames = {
                    [char(cfg.qc.run_timestamp) '_prep06_epoching_summary_all_subjects.csv']
                    [char(cfg.qc.run_timestamp) '_prep06_epoching_summary_by_method_condition.csv']
                    [char(cfg.qc.run_timestamp) '_epoch_rejection_reasons_all_subjects.csv']
                    [char(cfg.qc.run_timestamp) '_epoch_rejection_reasons_by_condition.csv']
                    };
                for outputIndex = 1:numel(aggregateSummaryNames)
                    testCase.verifyTrue(isfile(fullfile( ...
                        step06SummaryRoot, aggregateSummaryNames{outputIndex})), ...
                        sprintf('Step 06 aggregate QC output was not created: %s', ...
                        aggregateSummaryNames{outputIndex}));
                end

                LogDir = cfg.paths.logs_dir;
                logs = dir(fullfile(LogDir, '*.txt'));

                testCase.verifyTrue(exist(LogDir, 'dir') == 7, ...
                    'Log directory was not created.');
                testCase.verifyNotEmpty(dir(fullfile(LogDir, '*.log')), ...
                    'No log files were created in the log directory.');
                testCase.verifyTrue(any(contains({logs.name}, char(cfg.constants.log_prefix_master))), ...
                    'Master pipeline log file was not created.');

                for subjectIndex = 1:numel(subjectIds)
                    subjectId = subjectIds{subjectIndex};
                    subjectLogPattern = sprintf('*sub-%s*.txt', subjectId);
                    subjectLogs = dir(fullfile(LogDir, subjectLogPattern));
                    testCase.verifyNotEmpty(subjectLogs, ...
                        sprintf('No log file was created for sub-%s.', subjectId));
                end

                % TODO: add summary that reads logs and checks for errors/warnings, and that all expected steps were run, e.g. in step03 raw_cleandata could not find a function and was therefore skipped, but the pipeline still completed without error. This should be flagged as a failure.

            end
        end
    end

end