# Test Guide

Tests in the `tests` folder use MATLAB's unit testing framework and run automatically in GitHub Actions when changes are pushed or a pull request is opened against the `main` branch.

Tests in `manual_checks` are not run automatically in GitHub Actions. They require MATLAB toolboxes and plugins that are not feasible to install and run in the CI environment, so run them locally.

**Important:** Review the [Ethical Use Statement](#ethical-use-statement) before using the test dataset.

## tests

The following automated tests are located in this folder:

### SmokeTest

- Checks the standard configuration and verifies that all pipeline steps have the required settings.
- Runs MATLAB Code Analyzer checks on the pipeline runner, configuration, helpers, and preprocessing step scripts.

### IcaMatrixValidationTest

- Tests ICA matrix dimensions and validation, including reduced RUNICA output and invalid component/PCA dimensions.
- Checks rank estimation and rank limits based on supported preprocessing history.
- Verifies that legacy bad-channel flags are not treated as interpolation metadata.

### TriggerfixTest

- Tests phase-specific trigger remapping with practice and test phase markers.
- Verifies block counts and phase-specific labels, including count reset when a phase marker is repeated and a trial is missing.
- Tests both `trigger_only` and `block_only` strategies, a first-match replacement, and preservation of event latencies.

### ChannelPreparationTest

- Tests channel type assignment from metadata, configured labels, common channel names, and an installed montage.
- Verifies that interpolation targets only located EEG channels and preserves other channel data.
- Tests mapping rejected-channel indices back to the original channel list.

## manual_checks

Manual checks must be run locally. Configure `PATHS.txt` with the local paths to the toolboxes and plugins required by the pipeline before running [BasicFunctionTest.m](../manual_checks/BasicFunctionTest.m).

### BasicFunctionTest

- Runs an isolated Step 01 BIDS conversion for baseline/rest and event-locked/door using `tests/data/eeg`. It stages the input and outputs outside the repository.
- Runs Steps 01 through 06 for both datasets and checks their data and QC outputs, including the Step 02 triggerfixed marker labels.
- Tests no-phase triggerfix for rest: globally renames `S 12` to `S 4`.
- Tests door-task conditional trigger replacement based on the previous trial's outcome:
  - `S 3` becomes `S 33` after a reward or `S 43` after no reward.
  - `S 4` becomes `S 34` after a reward or `S 44` after no reward.
  - The first outcome remains unchanged because no previous trial outcome is available.
- Uses 10-second non-overlapping baseline epochs for rest. Door event-locked epochs group the original first outcome and the conditionally renamed markers into reward/no-reward conditions, with a minimum of three retained trials per condition.
- Verifies that master and per-subject log files are created. The test reports non-fatal warning categories only when they appear in every subject log for that mode.

### test_bad_channel_flags.m

- Scans epoched EEGLAB `.set` files under the configured `base_dir` and reads each dataset's `EEG.chaninfo.bad` field.
- Writes a per-file bad-channel report and an aggregate channel-frequency report as CSV files next to the script.
- Requires EEGLAB on the MATLAB path. Update the script's `base_dir` to the local derivatives folder to inspect before running; this script is a manual check and is not run in GitHub Actions.

## Ethical Use Statement

This dataset contains electroencephalographic (EEG) and
electrocardiographic (ECG) recordings collected from human participants.
While all direct identifiers have been removed, EEG signals carry
inherent biometric properties that may, in principle, allow
re-identification when combined with other data sources.

By downloading or using this dataset, you agree to the following:

1. No re-identification. You will not attempt to identify any
   individual participant, whether by cross-referencing with other
   datasets, applying biometric matching techniques, or any other
   means.

2. No harm. You will not use this dataset for purposes that could
   cause physical, psychological, or social harm to individuals or
   groups, including but not limited to lie detection, emotion
   manipulation, or discriminatory profiling.

3. No commercial exploitation of individuals. You will not use this
   dataset to build products or services that target, surveil, or
   profile specific individuals without their informed consent.

4. Respect for participants. The data were collected from volunteers
   who consented to contribute to open science. Treat the data with
   the same care you would expect for your own.

This statement is not a license and does not restrict the legal rights
granted under our licence. It reflects the ethical
expectations of the data contributors and the research community.
