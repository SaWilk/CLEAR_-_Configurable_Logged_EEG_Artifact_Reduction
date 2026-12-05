Any test in this folder will be called automatically upon pushing on any branch or for pull-requests on the main branch. Based on the matlab unittest framework. 

**Important** Please review the ethical use statement at the end of this README!

Smoke test:
    - Checks standard config for code issues and resulting struct for expected step-fields
    - Checks the runner, helpers and step scripts for code issues that will cause the pipeline to crash due to syntax-related errors (MATLAB CodeAnalyzer).
 IcaMatrixValidationTest:
    - 
TriggerfixTest:
    - 
BasicFunctionTest:
    - Runs an isolated Step 01 BIDS conversion for baseline/rest and event-locked/door.
    - Uses tests/data/eeg, copies it outside the repository, and verifies sub-/ses-/eeg structure and renamed triplets.
    - cfg.prep_01.existing_bids_vhdr_regex is used only when do_eeg=false; this test sets do_eeg=true.
    - Runs the pipeline for baseline/rest and event-locked/door with Step 02 disabled and Steps 01, 03, 04, 05, and 06 enabled.
    - Stages the raw input and all pipeline outputs in a temporary folder outside the repository.
    - Configures baseline epoching as non-overlapping 10-second epochs.
    - Configures door event-locked epoching on S  3 (reward) and S  4 (no_reward), with a minimum of 3 retained trials per condition.
    - Checks Step 01 and Step 03-06 data and QC outputs for both modes.
    - Verifies master and per-subject .log files are created under each mode's derivatives/logs folder.
    - Prints a basic-output success summary and reports non-fatal warning categories only when they appear in every subject log for that mode.


# Ethical Use Statement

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