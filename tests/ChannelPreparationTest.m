classdef ChannelPreparationTest < matlab.unittest.TestCase
    properties (Access = private)
        Helpers
    end

    methods (TestClassSetup)
        function loadHelpers(testCase)
            repoRoot = fileparts(fileparts(mfilename('fullpath')));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(fullfile(repoRoot, 'steps')));
            testCase.Helpers = eeg_pipeline_helpers('');
        end
    end

    methods (Test)
        function assignsTypesFromMetadataAndNames(testCase)
            labels = {'EEG Fp1-Ref','VEOG1','E97','X01','IO2','F3','F4','GSR_MR_100_xx','EMG-lower','C4'};
            types = {[], 'VEOG', '', '', 'EOG', 'ECG', '', '', [], ''};
            EEG.chanlocs = struct('labels', labels, 'type', types, 'X', {[], 1, 1, 1, [], [], [], [], [], []});
            EEG.nbchan = numel(labels);
            cfg = testCase.Helpers.default_prep03_cfg();
            cfg.eeg_channel_labels = {'e97'};
            cfg.eog_channel_labels = {' f4 '};
            cfg.aux_channel_labels = {'C4'};
            cfg.startle_channel_labels = {'io2'};

            typed = testCase.Helpers.ensure_channel_types(EEG, cfg);
            testCase.verifyEqual({typed.chanlocs.labels}, labels);
            testCase.verifyEqual({typed.chanlocs.type}, ...
                {'EEG','VEOG','EEG','AUX','Startle','ECG','EOG','SCR','EMG','AUX'});
            [eeg, eog, aux] = testCase.Helpers.get_channel_indices_by_type(typed);
            testCase.verifyEqual(eeg, [1; 3]);
            testCase.verifyEqual(eog, [2; 7]);
            testCase.verifyEqual(aux, [4; 5; 6; 8; 9; 10]);
        end

        function readsLabelsFromInstalledMontage(testCase)
            folderFixture = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = folderFixture.Folder;
            montageFolder = fullfile(folder, 'functions', 'supportfiles');
            mkdir(montageFolder);
            writelines(["function eeglab", "end"], fullfile(folder, 'eeglab.m'));
            writelines(["LPA 0 1 0", "AFp9h 1 0 0"], fullfile(montageFolder, 'Standard-10-5-Cap385.sfp'));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(folder));

            EEG.chanlocs = struct('labels', {'afp9h','LPA'});
            EEG.nbchan = 2;
            typed = testCase.Helpers.ensure_channel_types(EEG, struct());
            testCase.verifyEqual({typed.chanlocs.type}, {'EEG','AUX'});
        end

        function interpolatesOnlyLocatedEEGAndPreservesOtherData(testCase)
            folder = testCase.installSelectionStub();
            writelines([
                "function EEG = pop_interp(EEG, targets, varargin)"
                "assert(all(strcmp({EEG.chanlocs.type}, 'EEG')));"
                "donors = setdiff(1:EEG.nbchan, targets);"
                "replacement = mean(EEG.data(donors, :, :), 1);"
                "EEG.data(targets, :, :) = repmat(replacement, numel(targets), 1, 1);"
                "end"
                ], fullfile(folder, 'pop_interp.m'));

            EEG.chanlocs = struct('labels', {'IO2','Fp1','O1','Cz','C3','EDA','Pz'}, ...
                'type', {'EOG','EEG','EEG','EEG','EEG','SCR','EEG'}, ...
                'theta', {1, 2, 3, 4, 5, 6, []}, 'X', {1, 2, 3, 4, 5, 6, []}, 'Y', 1, 'Z', 1);
            EEG.nbchan = 7;
            EEG.data = reshape(single(1:84), [7 6 2]);

            [interpolated, targets, donors] = testCase.Helpers.interpolate_eeg_channels(EEG, [3 5 7], 'spherical');
            testCase.verifyEqual(targets, [3; 5]);
            testCase.verifyEqual(donors, [2; 4]);
            testCase.verifyEqual(interpolated.chanlocs, EEG.chanlocs);
            testCase.verifyEqual(interpolated.data([1 2 4 6 7], :, :), EEG.data([1 2 4 6 7], :, :));
            testCase.verifyEqual(interpolated.data(3, :, :), mean(EEG.data([2 4], :, :), 1));
            testCase.verifyEqual(interpolated.data(5, :, :), interpolated.data(3, :, :));
        end

        function mapsPopRejchanIndicesBackToOriginalChannels(testCase)
            folder = testCase.installSelectionStub();
            writelines([
                "function [EEG, bad] = pop_rejchan(EEG, varargin)"
                "assert(isequal({EEG.chanlocs.labels}, {'Fp1','O1','Cz'}));"
                "assert(isequal(varargin{2}, 1:3));"
                "bad = 2;"
                "end"
                ], fullfile(folder, 'pop_rejchan.m'));

            EEG.chanlocs = struct('labels', {'IO2','Fp1','EDA','O1','Cz'});
            EEG.nbchan = 5;
            EEG.data = zeros(5, 10);
            [prob, kurt, spec] = testCase.Helpers.detect_bad_channels_pop_rejchan(EEG, [2; 4; 5], 2.5, [1 50]);
            testCase.verifyEqual([prob, kurt, spec], [4 4 4]);
        end
    end

    methods (Access = private)
        function folder = installSelectionStub(testCase)
            fixture = testCase.applyFixture(matlab.unittest.fixtures.TemporaryFolderFixture);
            folder = fixture.Folder;
            writelines([
                "function EEG = pop_select(EEG, option, indices)"
                "assert(strcmp(option, 'channel'));"
                "EEG.chanlocs = EEG.chanlocs(indices);"
                "EEG.data = EEG.data(indices, :, :);"
                "EEG.nbchan = numel(indices);"
                "end"
                ], fullfile(folder, 'pop_select.m'));
            testCase.applyFixture(matlab.unittest.fixtures.PathFixture(folder));
        end
    end
end
