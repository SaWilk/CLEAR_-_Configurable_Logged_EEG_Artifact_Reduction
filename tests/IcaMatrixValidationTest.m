classdef IcaMatrixValidationTest < matlab.unittest.TestCase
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
        function acceptsAutomaticallyReducedRunicaOutput(testCase)
            sphere = eye(62);
            weights = sphere(1:61, :);

            componentCount = testCase.Helpers.validate_ica_matrices(weights, sphere, [], 62, 'runica');

            testCase.verifyEqual(componentCount, 61);
        end

        function rejectsMismatchWithExplicitPcaDimension(testCase)
            sphere = eye(62);
            weights = sphere(1:61, :);

            testCase.verifyError(@() testCase.Helpers.validate_ica_matrices( ...
                weights, sphere, 62, 62, 'runica'), ?MException);
        end

        function rejectsMoreComponentsThanChannels(testCase)
            sphere = eye(62);
            weights = [sphere; sphere(1, :)];

            testCase.verifyError(@() testCase.Helpers.validate_ica_matrices( ...
                weights, sphere, [], 62, 'runica'), ?MException);
        end

        function detectsAnEffectivelyRedundantDimension(testCase)
            x = [1 0 -1 0; 0 1 0 -1; 1 1 -1 -1];
            x(3, :) = x(3, :) + 1e-5 * [1 -1 1 -1];
            [rankSvd, covarianceEigenvalues] = testCase.Helpers.compute_data_rank_svd(x);
            testCase.verifyEqual(rankSvd, 3);
            testCase.verifyEqual(nnz(covarianceEigenvalues > 1e-7), 2);
            testCase.verifyEqual(sort(covarianceEigenvalues), sort(eig(cov(x.', 1))), 'AbsTol', 1e-12);
        end

        function capsRankOnlyForSupportedPreprocessingHistory(testCase)
            EEG.chanlocs = struct('labels', {'Fp1','IO2','C3','Pz'}, 'type', {'EEG','EOG','EEG','EEG'});
            EEG.etc.interpolated_channel_labels = {'C3'};
            EEG.etc.interpolation_source_labels = {'Fp1','Pz'};
            EEG.etc.interpolation_method = 'spherical';
            EEG.etc.prep03_line_noise_applied = false;
            EEG.etc.prep03_avg_reference_channel_labels = {'Fp1','C3','Pz'};

            [limit, count] = testCase.Helpers.ica_rank_limit(EEG, 1:4);
            testCase.verifyEqual([limit, count], [2 1]);
            limit = testCase.Helpers.ica_rank_limit(EEG, 1:3);
            testCase.verifyEqual(limit, 3);

            EEG.etc.prep03_avg_reference_channel_labels = {};
            limit = testCase.Helpers.ica_rank_limit(EEG, 1:4);
            testCase.verifyEqual(limit, 3);
            EEG.etc.prep03_line_noise_applied = true;
            limit = testCase.Helpers.ica_rank_limit(EEG, 1:4);
            testCase.verifyEqual(limit, 4);
        end

        function auxiliaryChannelsBreakTheReferenceConstraintAfterFiltering(testCase)
            EEG.chanlocs = struct('labels', {'Fp1','C3','Pz','EMG'}, 'type', {'EEG','EEG','EEG','EMG'});
            EEG.etc.prep03_avg_reference_channel_labels = {EEG.chanlocs.labels};
            EEG.etc.prep03_line_noise_applied = false;
            limit = testCase.Helpers.ica_rank_limit(EEG, 1:4);
            testCase.verifyEqual(limit, 4);
        end

        function legacyBadFlagsDoNotCountAsInterpolation(testCase)
            EEG.chanlocs = struct('labels', {'Fp1','C3','Pz'});
            EEG.chaninfo.bad = {'C3'};
            [limit, count] = testCase.Helpers.ica_rank_limit(EEG, 1:3);
            testCase.verifyEqual([limit, count], [3 0]);
        end
    end
end
