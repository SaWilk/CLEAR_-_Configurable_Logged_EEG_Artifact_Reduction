Any test in this folder will be called automatically upon pushing on any branch or for pull-requests on the main branch. Based on the matlab unittest framework. 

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
    - Runs the pipeline for baseline/rest and event-locked/door with Step 02 disabled.
    - Stages tests/resources/raw and all pipeline outputs in a temporary folder outside the repository.
    - Expects BIDS-formatted input under sub-*/ses-01/eeg/ with task-rest and task-door *_eeg.vhdr files.
    - Checks the derivative folder structure and final .set outputs; add confirmed output paths to the test placeholder.