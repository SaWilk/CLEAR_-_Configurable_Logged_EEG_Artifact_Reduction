classdef BasicFunctionTest < matlab.unittest.TestCase

    properties
        RepoRoot
        OutputDir
        InputDir
        Config
        epochingModes
        taskLabels
        sessionLabels
        PipelineChecksPassed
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

%            cfg.paths.profile_override = "server";

            cfg.paths.source_eeg_root = string(testCase.InputDir);
            cfg.paths.source_beh_root = string(testCase.InputDir);
            cfg.paths.bids_root = string(testCase.InputDir);
            cfg.paths.derivatives_root = string(fullfile(testCase.OutputDir, 'derivatives'));
            cfg.paths.logs_dir = string(fullfile(testCase.OutputDir, 'logs'));

            cfg.steps.enable_downstream_rerun = false;
            cfg.steps.prep_01_bids_formatting.run = true;
            cfg.steps.prep_02_triggerfix.run = true;
            cfg.steps.prep_03_until_ica.run = true;
            cfg.steps.prep_04_ica.run = true;
            cfg.steps.prep_05_after_ica.run = true;
            cfg.steps.prep_06_epoching.run = true;
            cfg.parallel.enable = false;

            testCase.epochingModes = ["baseline", "event_locked"];
            testCase.taskLabels = ["rest", "door"];
            testCase.sessionLabels = ["01", "02"];
            testCase.PipelineChecksPassed = true;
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
                repoRootPrefix = string(testCase.RepoRoot) + filesep;
                testCase.assertFalse(startsWith(string(bidsRoot), ...
                    repoRootPrefix, 'IgnoreCase', true), ...
                    'BIDS conversion output must be outside the repository.');

                % set up config settings for step 01: BIDS conversion
                cfg.bids.task_label = taskLabel;
                cfg.bids.session_label = sessionLabel;
                cfg.prep_01.task_label = taskLabel;
                cfg.prep_01.session_label = sessionLabel;
                cfg.prep_01.do_eeg = true;
                cfg.prep_01.do_beh = false;
                cfg.prep_01.raw_eeg_regex = ['^short_sub-(\d{3})_ses-\d+_task-' ...
                    regexptranslate('escape', char(taskLabel)) ...
                    '(?:_run-(\d+))?\.vhdr$'];

                cfg.paths.bids_root = string(bidsRoot);
                cfg.paths.derivatives_root = string(fullfile(testCase.OutputDir, ...
                    'derivatives', char(taskLabel)));
                cfg.paths.logs_dir = string(fullfile(testCase.OutputDir, ...
                    'logs', char(taskLabel)));

                % make sure EEG rawdata can be found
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
            modeWarnings = cell(numel(epochingModes), 1);

            for modeIndex = 1:numel(epochingModes)
                % set up configuration for the current epoching mode
                modeName = epochingModes(modeIndex);
                cfg = testCase.Config;
                cfg.prep_06.epoching_mode = epochingModes(modeIndex);
                cfg.bids.task_label = taskLabels(modeIndex);
                cfg.bids.session_label = sessionLabels(modeIndex);
                cfg.prep_01.task_label = taskLabels(modeIndex);
                cfg.prep_01.session_label = sessionLabels(modeIndex);
                cfg.prep_01.raw_eeg_regex = ['^short_sub-(\d{3})_ses-\d+_task-' ...
                    regexptranslate('escape', char(cfg.bids.task_label)) ...
                    '(?:_run-(\d+))?\.vhdr$'];

                % set up for step 02
                triggerfixCfg = cfg.paradigms.myParadigm.triggerfix;
                triggerfixCfg.use_gating_from_start_markers = false;
                triggerfixCfg.phase_strategy = "trigger_then_block_fallback";
                triggerfixCfg.run_raw_order_qc = false;
                triggerfixCfg.enable_first_match_replacements = false;
                triggerfixCfg.first_match_replacements = {};
                triggerfixCfg.enable_conditional_replacements = modeIndex == 2;
                triggerfixCfg.conditional_replacements = {};
                triggerfixCfg.raw_triggers = struct();
                triggerfixCfg.blocking = struct();
                triggerfixCfg.blocking.count_scope = "global";

                if modeIndex == 1
                    triggerfixCfg.raw_triggers.rawA = "S 12";
                    triggerfixCfg.blocking.categoryA.raw_key = "rawA";
                    triggerfixCfg.blocking.categoryA.blocks = { ...
                        struct('n', Inf, 'code', "S 4")};
                else
                    triggerfixCfg.conditional_replacements = { ...
                        struct('match_code', "S 3", 'previous_code', "S 3", ...
                            'previous_n', 4, 'replace_code', "S 33", ...
                            'max_replacements', Inf), ...
                        struct('match_code', "S 3", 'previous_code', "S 4", ...
                            'previous_n', 4, 'replace_code', "S 43", ...
                            'max_replacements', Inf), ...
                        struct('match_code', "S 4", 'previous_code', "S 3", ...
                            'previous_n', 4, 'replace_code', "S 34", ...
                            'max_replacements', Inf), ...
                        struct('match_code', "S 4", 'previous_code', "S 4", ...
                            'previous_n', 4, 'replace_code', "S 44", ...
                            'max_replacements', Inf)};
                end
                cfg.paradigms.myParadigm.triggerfix = triggerfixCfg;

                % set up for step 03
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

                % set up for step 04
                cfg.prep_04.write_run_qc_table = true;
                cfg.prep_04.write_subject_qc_table = true;
                cfg.prep_05.write_component_table = true;
                cfg.prep_05.write_run_summary_table = true;
                cfg.prep_05.write_subject_summary_table = true;
                cfg.prep_05.iclabel_other_remove_thr = 1.0;
                cfg.prep_06.min_trials_per_condition_enable = true;
                cfg.prep_06.min_trials_per_condition_min_n = 3;
                if modeIndex == 2
                    cfg.prep_06.events_phase = { ...
                        'S 3', 'S 33', 'S 34', 'S 43', 'S 44'};
                    cfg.prep_06.min_trials_per_condition_codes = { ...
                        'reward', {'S 3', 'S 33', 'S 43'}; ...
                        'no_reward', {'S 4', 'S 34', 'S 44'}};
                end

                % set output directories per mode and test that they are outside the repository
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

                % identify input EEG files for the current task and extract subject IDs from filenames (test that the regex is working as expected)
                inputPattern = sprintf('*task-%s*.vhdr', char(taskLabels(modeIndex)));
                inputFiles = dir(fullfile(char(testCase.InputDir), inputPattern));
                testCase.assertNotEmpty(inputFiles, sprintf( ...
                    'No input EEG file found for task "%s" under %s.', ...
                    char(taskLabels(modeIndex)), testCase.InputDir));
                subjectIds = {};
                for inputIndex = 1:numel(inputFiles)
                    tokens = regexp(inputFiles(inputIndex).name, ...
                        char(cfg.prep_01.raw_eeg_regex), 'tokens', 'once');
                    if ~isempty(tokens)
                        subjectIds{end+1} = tokens{1}; %#ok<AGROW>
                    end
                end
                subjectIds = unique(subjectIds, 'stable');
                testCase.assertNotEmpty(subjectIds, sprintf( ...
                    'Could not identify subjects for task "%s".', ...
                    char(taskLabels(modeIndex))));

                run_eeg_pipeline(cfg);
                triggerfixHelpers = eeg_pipeline_helpers('');

                for subjectIndex = 1:numel(subjectIds)
                    subjectId = subjectIds{subjectIndex};
                    bidsEegDir = fullfile(bidsRoot, ['sub-' subjectId], ...
                        ['ses-' char(sessionLabels(modeIndex))], 'eeg');
                    matchingHeaders = dir(fullfile(bidsEegDir, sprintf( ...
                        'sub-%s_ses-%s_task-%s*_eeg.vhdr', ...
                        subjectId, char(sessionLabels(modeIndex)), ...
                        char(taskLabels(modeIndex)))));
                    testCase.verifyNotEmpty(matchingHeaders, sprintf( ...
                        'Step 01 BIDS header was not created for sub-%s, ses-%s, task-%s.', ...
                        subjectId, char(sessionLabels(modeIndex)), ...
                        char(taskLabels(modeIndex))));
                    for fileIndex = 1:numel(matchingHeaders)
                        bidsHeader = fullfile(bidsEegDir, matchingHeaders(fileIndex).name);
                        testCase.verifyPipelineCondition(isfile(bidsHeader), ...
                            sprintf('Step 01 BIDS header was not created: %s', bidsHeader));
                        testCase.verifyPipelineCondition(isfile( ...
                            strrep(bidsHeader, '.vhdr', '.vmrk')), ...
                            sprintf('Step 01 BIDS marker file was not created for: %s', ...
                            bidsHeader));
                        bidsEeg = strrep(bidsHeader, '.vhdr', '.eeg');
                        bidsDat = strrep(bidsHeader, '.vhdr', '.dat');
                        testCase.verifyPipelineCondition( ...
                            isfile(bidsEeg) || isfile(bidsDat), ...
                            sprintf('Step 01 BIDS data file was not created for: %s', ...
                            bidsHeader));
                    end
                end

                for subjectIndex = 1:numel(subjectIds)
                    subjectId = subjectIds{subjectIndex};
                    bidsEegDir = fullfile(bidsRoot, ['sub-' subjectId], ...
                        ['ses-' char(sessionLabels(modeIndex))], 'eeg');
                    matchingHeaders = dir(fullfile(bidsEegDir, sprintf( ...
                        'sub-%s_ses-%s_task-%s*_eeg.vhdr', ...
                        subjectId, char(sessionLabels(modeIndex)), ...
                        char(taskLabels(modeIndex)))));
                    for runIndex = 1:numel(matchingHeaders)
                        [~, runBase] = fileparts(matchingHeaders(runIndex).name);
                        triggerfixDir = fullfile(derivativesDir, ...
                            '01_trigger_fix', ['sub-' subjectId]);
                        triggerfixSet = [runBase '_triggersfixed.set'];
                        triggerfixPath = fullfile(triggerfixDir, triggerfixSet);
                        testCase.verifyPipelineCondition(isfile(triggerfixPath), ...
                            sprintf('Expected Step 02 output was not created: %s', ...
                            triggerfixPath));
                        if isfile(triggerfixPath)
                            fixedEEG = triggerfixHelpers.safe_load_set( ...
                                triggerfixDir, triggerfixSet, triggerfixHelpers);
                            fixedTypes = strings(1, numel(fixedEEG.event));
                            for eventIndex = 1:numel(fixedEEG.event)
                                fixedTypes(eventIndex) = string( ...
                                    triggerfixHelpers.normalize_trigger_type( ...
                                    fixedEEG.event(eventIndex).type));
                            end

                            if modeIndex == 1
                                expectedCodes = ["S 11", "S 21", "S 12", "S 4"];
                                expectedCounts = [1, 1, 0, 1];
                                testCase.verifyPipelineCondition( ...
                                    arrayfun(@(code) sum(fixedTypes == code), ...
                                    expectedCodes) == expectedCounts, ...
                                    'Baseline triggerfix should rename only S 12 to S 4.');
                            else
                                expectedCodes = ["S 3", "S 4", "S 33", ...
                                    "S 34", "S 43", "S 44"];
                                expectedCounts = [1, 0, 15, 11, 11, 2];
                                testCase.verifyPipelineCondition( ...
                                    arrayfun(@(code) sum(fixedTypes == code), ...
                                    expectedCodes) == expectedCounts, ...
                                    'Door triggerfix should distinguish current and previous outcomes.');
                            end
                        end

                        expectedDataFiles = {
                            fullfile(derivativesDir, '02_until_ica', ['sub-' subjectId], ...
                                [runBase '_preica.set'])
                            fullfile(derivativesDir, '02_until_ica', ['sub-' subjectId], ...
                                [runBase '_preica.fdt'])
                            fullfile(derivativesDir, '03_for_ica', ['sub-' subjectId], ...
                                [runBase '_forica.set'])
                            fullfile(derivativesDir, '03_for_ica', ['sub-' subjectId], ...
                                [runBase '_forica.fdt'])
                            };
                        for outputIndex = 1:numel(expectedDataFiles)
                            testCase.verifyPipelineCondition( ...
                                isfile(expectedDataFiles{outputIndex}), ...
                                sprintf('Expected Step 03 output was not created: %s', ...
                                expectedDataFiles{outputIndex}));
                        end

                        appliedSet = fullfile(derivativesDir, ...
                            '04_after_ica_runica', ['sub-' subjectId], ...
                            [runBase '_ica_applied.set']);
                        testCase.verifyPipelineCondition(isfile(appliedSet), ...
                            sprintf('Expected Step 04 output was not created: %s', appliedSet));
                        testCase.verifyPipelineCondition( ...
                            isfile(strrep(appliedSet, '.set', '.fdt')), ...
                            sprintf('Step 04 .fdt companion was not created for: %s', appliedSet));

                        icaQcDir = fullfile(derivativesDir, 'qc', ['sub-' subjectId], 'runica');
                        testCase.verifyPipelineCondition(isfile(fullfile(icaQcDir, ...
                            ['sub-' subjectId '_' runBase '_prep04_ica_qc.csv'])), ...
                            'Step 04 per-run ICA QC CSV was not created.');
                        testCase.verifyPipelineCondition(isfile(fullfile(icaQcDir, ...
                            ['sub-' subjectId '_prep04_ica_summary.csv'])), ...
                            'Step 04 subject ICA summary CSV was not created.');

                        cleanedSet = fullfile(derivativesDir, ...
                            '05_until_epoching_runica', ['sub-' subjectId], ...
                            [runBase '_until_epoching.set']);
                        testCase.verifyPipelineCondition(isfile(cleanedSet), ...
                            sprintf('Expected Step 05 output was not created: %s', cleanedSet));
                        testCase.verifyPipelineCondition( ...
                            isfile(strrep(cleanedSet, '.set', '.fdt')), ...
                            sprintf('Step 05 .fdt companion was not created for: %s', cleanedSet));

                        step05QcDir = fullfile(derivativesDir, ...
                            'qc', '05_ica_comps', ['sub-' subjectId], 'runica');
                        testCase.verifyPipelineCondition(isfile(fullfile(step05QcDir, ...
                            ['sub-' subjectId '_' runBase '_iclabel_components.csv'])), ...
                            'Step 05 component table CSV was not created.');
                        testCase.verifyPipelineCondition(isfile(fullfile(step05QcDir, ...
                            ['sub-' subjectId '_' runBase '_prep05_run_summary.csv'])), ...
                            'Step 05 per-run summary CSV was not created.');
                        testCase.verifyPipelineCondition(isfile(fullfile(step05QcDir, ...
                            ['sub-' subjectId '_prep05_summary.csv'])), ...
                            'Step 05 subject summary CSV was not created.');

                        badChannelDir = fullfile(derivativesDir, 'qc', '03_bad_chans');
                        testCase.verifyPipelineCondition(~isempty(dir(fullfile(badChannelDir, ...
                            sprintf('*_sub-%s_%s_bad_chans.csv', subjectId, runBase)))), ...
                            'Step 03 per-run bad-channel QC CSV was not created.');

                        trainingQcDir = fullfile(derivativesDir, 'qc', '03_ica_training');
                        testCase.verifyPipelineCondition(isfile(fullfile(trainingQcDir, ...
                            [char(cfg.qc.run_timestamp) '_' runBase '_prep03_run_summary.csv'])), ...
                            'Step 03 per-run ICA-training summary CSV was not created.');

                        step06Dir = fullfile(derivativesDir, ...
                            '06_epoched_runica', ['sub-' subjectId]);
                        epochedSet = fullfile(step06Dir, [runBase '_epoched_final.set']);
                        testCase.verifyPipelineCondition(exist(step06Dir, 'dir') == 7, ...
                            'Step 06 subject output directory was not created.');
                        testCase.verifyPipelineCondition(isfile(epochedSet), ...
                            sprintf('Expected Step 06 output was not created: %s', epochedSet));
                        testCase.verifyPipelineCondition( ...
                            isfile(strrep(epochedSet, '.set', '.fdt')), ...
                            sprintf('Step 06 .fdt companion was not created for: %s', epochedSet));

                        step06QcDir = fullfile(derivativesDir, ...
                            'qc', '06_epoch_rej', 'runica');
                        step06RunSummary = fullfile(step06QcDir, sprintf( ...
                            '%s_sub-%s_%s_prep06_run_summary.csv', ...
                            char(cfg.qc.run_timestamp), subjectId, runBase));
                        testCase.verifyPipelineCondition(isfile(step06RunSummary), ...
                            'Step 06 per-run summary CSV was not created.');
                        testCase.verifyPipelineCondition(isfile(fullfile(step06QcDir, sprintf( ...
                            '%s_sub-%s_%s_epoch_rej.csv', ...
                            char(cfg.qc.run_timestamp), subjectId, runBase))), ...
                            'Step 06 per-run epoch-rejection CSV was not created.');
                        testCase.verifyPipelineCondition(isfile(fullfile(step06QcDir, ...
                            [char(cfg.qc.run_timestamp) '_sub-' subjectId '_prep06_summary.csv'])), ...
                            'Step 06 subject summary CSV was not created.');

                        if isfile(step06RunSummary)
                            step06Summary = readtable(step06RunSummary, ...
                                'Delimiter', char(cfg.prep_06.qc_table_delimiter));
                            testCase.verifyPipelineCondition( ...
                                all(string(step06Summary.status) == "saved"), ...
                                'Step 06 should save an output for every expected condition.');
                            testCase.verifyPipelineCondition( ...
                                all(step06Summary.n_epochs_kept >= 3), ...
                                'Step 06 should retain at least three epochs per expected condition.');
                            if modeIndex == 2
                                testCase.verifyPipelineCondition(all(ismember( ...
                                    ["reward"; "no_reward"], string(step06Summary.condition))), ...
                                    'Event-locked Step 06 summary is missing a configured condition.');
                            end
                        end
                    end
                end

                testCase.verifyPipelineCondition(isfile(fullfile(derivativesDir, 'qc', ...
                    [char(cfg.qc.run_timestamp) '_ica_qc_overview.csv'])), ...
                    'Runner ICA QC overview CSV was not created.');
                badChannelDir = fullfile(derivativesDir, 'qc', '03_bad_chans');
                testCase.verifyPipelineCondition(isfile(fullfile(badChannelDir, ...
                    [char(cfg.qc.run_timestamp) '_bad_channels_all_subjects.csv'])), ...
                    'Step 03 all-subject bad-channel QC CSV was not created.');
                testCase.verifyPipelineCondition(isfile(fullfile(badChannelDir, ...
                    [char(cfg.qc.run_timestamp) '_bad_channels_by_reason.csv'])), ...
                    'Step 03 bad-channel-by-reason QC CSV was not created.');
                trainingQcDir = fullfile(derivativesDir, 'qc', '03_ica_training');
                testCase.verifyPipelineCondition(isfile(fullfile(trainingQcDir, ...
                    [char(cfg.qc.run_timestamp) '_prep03_ica_training_all_subjects.csv'])), ...
                    'Step 03 combined ICA-training summary CSV was not created.');

                step06SummaryRoot = fullfile(derivativesDir, 'qc', '06_epoch_rej');
                aggregateSummaryNames = {
                    [char(cfg.qc.run_timestamp) '_prep06_epoching_summary_all_subjects.csv']
                    [char(cfg.qc.run_timestamp) '_prep06_epoching_summary_by_method_condition.csv']
                    [char(cfg.qc.run_timestamp) '_epoch_rejection_reasons_all_subjects.csv']
                    [char(cfg.qc.run_timestamp) '_epoch_rejection_reasons_by_condition.csv']
                    };
                for outputIndex = 1:numel(aggregateSummaryNames)
                    testCase.verifyPipelineCondition(isfile(fullfile( ...
                        step06SummaryRoot, aggregateSummaryNames{outputIndex})), ...
                        sprintf('Step 06 aggregate QC output was not created: %s', ...
                        aggregateSummaryNames{outputIndex}));
                end

                logsDir = fullfile(derivativesDir, 'logs');
                testCase.verifyPipelineCondition(exist(logsDir, 'dir') == 7, ...
                    sprintf('Pipeline log directory was not created: %s', logsDir));
                masterLogs = dir(fullfile(logsDir, ...
                    [char(cfg.constants.log_prefix_master) '_*.log']));
                testCase.verifyPipelineCondition(~isempty(masterLogs), ...
                    sprintf('Master pipeline log was not created under %s.', logsDir));

                subjectLogPaths = cell(numel(subjectIds), 1);
                for subjectIndex = 1:numel(subjectIds)
                    subjectId = subjectIds{subjectIndex};
                    subjectLogs = dir(fullfile(logsDir, ...
                        sprintf('%s-%s_*.log', ...
                        char(cfg.constants.log_prefix_subject), subjectId)));
                    subjectLogs = subjectLogs(~endsWith({subjectLogs.name}, '_ERR.log'));
                    testCase.verifyPipelineCondition(~isempty(subjectLogs), ...
                        sprintf('No successful log was created for sub-%s in %s.', ...
                        subjectId, logsDir));
                    if ~isempty(subjectLogs)
                        subjectLogPaths{subjectIndex} = fullfile( ...
                            logsDir, subjectLogs(end).name);
                    end
                end
                modeWarnings{modeIndex} = testCase.findWarningsForAllSubjects( ...
                    subjectLogPaths);
            end

            fprintf('\nBasicFunctionTest summary:\n');
            if testCase.PipelineChecksPassed
                fprintf('Steps 01, 02, 03, 04, 05 and 06 passed basic output test.\n');
            else
                fprintf('Basic output test failed; see MATLAB test diagnostics.\n');
            end
            for modeIndex = 1:numel(epochingModes)
                for warningIndex = 1:numel(modeWarnings{modeIndex})
                    fprintf('Non-fatal issue (%s; present in every subject log): %s\n', ...
                        char(epochingModes(modeIndex)), ...
                        char(modeWarnings{modeIndex}(warningIndex)));
                end
            end
        end
    end

    methods (Access = private)
        function verifyPipelineCondition(testCase, condition, message)
            condition = ~isempty(condition) && all(logical(condition(:)));
            testCase.PipelineChecksPassed = ...
                testCase.PipelineChecksPassed && condition;
            testCase.verifyTrue(condition, message);
        end

        function commonWarnings = findWarningsForAllSubjects(~, subjectLogPaths)
            commonWarnings = strings(0, 1);
            if isempty(subjectLogPaths) || any(cellfun(@isempty, subjectLogPaths))
                return;
            end

            warningKeysBySubject = cell(numel(subjectLogPaths), 1);
            warningExamples = containers.Map('KeyType', 'char', 'ValueType', 'char');
            for subjectIndex = 1:numel(subjectLogPaths)
                logText = fileread(subjectLogPaths{subjectIndex});
                logLines = splitlines(string(logText));
                warningKeys = strings(0, 1);
                for lineIndex = 1:numel(logLines)
                    line = strtrim(logLines(lineIndex));
                    if strlength(line) == 0
                        continue;
                    end
                    line = regexprep(line, '^\[[^]]+\]\s*', '');
                    lowerLine = lower(line);
                    if contains(lowerLine, 'clean_rawdata bad-channel detection failed')
                        warningKey = "Step 03 clean_rawdata bad-channel detection fallback";
                    elseif contains(lowerLine, 'signal qc warning')
                        warningKey = "Step 05 signal QC warning";
                    elseif contains(lowerLine, 'warning') || ...
                            contains(lowerLine, 'failed -> fallback')
                        warningPrefix = extractBefore(line + "|", "|");
                        warningKey = strtrim(warningPrefix);
                    else
                        continue;
                    end

                    warningKeys(end+1, 1) = warningKey; %#ok<AGROW>
                    key = char(warningKey);
                    if ~isKey(warningExamples, key)
                        warningExamples(key) = char(line);
                    end
                end
                warningKeysBySubject{subjectIndex} = unique(warningKeys, 'stable');
            end

            allWarningKeys = unique(vertcat(warningKeysBySubject{:}), 'stable');
            for warningIndex = 1:numel(allWarningKeys)
                warningKey = allWarningKeys(warningIndex);
                appearsForAll = all(cellfun(@(keys) any(keys == warningKey), ...
                    warningKeysBySubject));
                if appearsForAll
                    warningExample = string(warningExamples(char(warningKey)));
                    commonWarnings(end+1, 1) = warningExample; %#ok<AGROW>
                end
            end
        end
    end

end