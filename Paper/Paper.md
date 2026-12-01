### Paper draft

##### CLEAR: EEG Preprocessing Pipeline Configurable, Logged EEG Artifact Reduction

title: 'CLEAR: EEG Preprocessing Pipeline Configurable, Logged EEG Artifact Reduction '
tags:

Matlab

EEGLab

EEG preprocessing
authors:

name:  
orcid: 0000-0000-0000-0000
equal-contrib: true
affiliation: "1, 2" # (Multiple affiliations must be quoted)
affiliations: University of Hamburg, University of Leipzig

name:
index:
ror:

date:
bibliography: paper.bib



##### Summary

CLEAR is an automated pipeline for preprocessing EEG data in a time-efficient and qualitative way, that can easily be harmonized across different branches of analysis.

In ist current version, it is optimized to clean and epoch resting state and Task data for time frequency and ERP analysis. CLEAR includes six steps, from BIDS formatting the data, filtering, bad channel rejection and an Option for trigger renaming to ocular correction through ICA algorithms, artifact rejection and the option for epoching. It is user-friendly and flexible and therefore suited for first Basic analysis as well as more sophisticated approaches.



##### Statement of Need

##### Research Purpose and context of related work; Problem solution Definition, target audience and relation to other work

Our pipeline fills the gap between automated pipelines that can be harmonized across sites (e.g ) and individual solutions that are optimized for a specific analysis type. While it includes all common preprocessing steps like other available pipeline (e.g.), it offers additional options like fixing trigger names and epoch baseline or task data according to the analysed paradigm. Default settings are transparently coded in the config file and can easily be adjusted to specific data sets. Meanwhile, summary functions and detailed log files provide valuable Information to evaulate and compare data quality and the influence of different settings, which can alter data sets and results (cite CoScience). Usability is facilated through a detailed README, example data, extensive explanations as comments in the config files, and tutorials. The automatic nature of the pipeline with warnings and compatibility tests make the preprocessing accessible for beginners as well as for experienced researchers.



##### State of the field

##### Comparison to other commonly-used packages, build vs. contribute justification and why alternatives are insufficient

There are multiple other available preprocessing pipelines for EEG data. Like most of the other available pipelines cited below, CLEAR runs with MATLAB and EEGLAB and is developed for EEG data collected with the brain Amp from Brain Vision. However, there are important differences to our CLEAR pipeline. Other than the HAPPE pipeline (Gabrad-Durnam et al., 2018), RELAX Jr (Bailey et al., 2023), and the MADE pipeline (Debnath et al., 2020), our pipeline does not follow a developmental Focus, but was tested to partially developed with an adolescent data set. Thus, it is suitable for older developmental samples and adult data due to flexible filter and artifact rejection settings. Our pipeline was developed across three working groups, for four different Research purposes and can thus be broadly applied without covering a specific line of statistical approach like the PREP Pipeline (Bigdely-Shamlo et al., 2015) and the APP pipeline (da Cruz et al., 2018) which focus on robust statistics. Other than the PyLossLess pipeline (Huberty et al., 2026) and the sEEGnal pipeline (Ramírez-Toraño et al., 2026), our pipeline follows common preprocessing steps that can be adjusted to tbe parsimonious but do not follow a non-destructive strategy per se. Similarily, our CLEAR pipeline features BIDS formatting and quality control like the Automagic piepline, which was developed for large and growing study data sets, but uses a different and more flexible artifact rejection approach. Our pipeline is most similar to the CLEAN pipeline (Böttcher et al., 2026) as it follows similar preprocessing steps. However, CLEAR offers more user-options to adjust each step and default settings to the individual data set and research purpose. With the config file, our CLEAR pipeline is thus uniquely user-friendly, adaptive and still consens-friendly for different research groups to analyse their data in a unified way.





##### Software design

##### weighing trade-offs, Chosen design/architecture and connection to research; demonstrate meaningful design-thinking rather than code structure description

Our CLEAR pipeline is currently specified on EEG data recorded with brainAmp from Brain Vision as it is common in the field. It runs on MATLAB (The MathWorks, Inc., 2025 and 2026 tested) and uses the toolsboxes EEGLAB Delorme \& Makeig, 2004)and ERPLAB (Lopez-Calderon \& Luck, 2014) and optional FASTER (Citation?). Although MATLAB is a proprietary Software, it is commonly applied to preprocess EEG data. Our pipeline is designed in a step-wise manner and controlled through a config-file. This archtecture provides transparency as every step can be switched on and off and is stored in an individual folder with summary options for data quality control. Already preprocessed data can be skipped in the preprocessing, making it easy to preprocess subsamples of the data and to add data sets to an ongoing analysis. Furthermore, the step-wise nature helps to have an overview for the automated preprocessing. Automated tests are in place to check the compatibility of pull request with the main branch on github, facilitating contributions from users to the pipeline. With the config file, researchers can easily apply the pipeline and do not have to enter all scripts for individual steps. 

* Default settings and their Purpose



##### Research impact Statement

##### evidence of realizied Impact (publications, external use, integrations) or credible near-term significance (community readiness Signals, benchmarks, reproducible materials)

* RU
* working Groups
* potential for more groups



Mention (if applicable) a representative set of past or ongoing research projects using the software and recent scholarly publications enabled by it.

Preregistrations RU?





##### Figures





##### AI usage disclosure

* Code Adjustments and review, Always critically reviewed and adjusted





##### Acknowledgements of any financial support

RU funding





##### References

Delorme A \& Makeig S (2004) EEGLAB: an open-source toolbox for analysis of single-trial EEG dynamics, Journal of Neuroscience Methods 134:9-21. PDF.

Lopez-Calderon, J., \& Luck, S. J. (2014). ERPLAB: An open-source toolbox for the analysis of event-related potentials. Frontiers in human neuroscience, 8, 213

The MathWorks, Inc. (2025). \*MATLAB\* (Version 25.2.0.3042426 \[R2025b] Update 1) \[Computer software]. https://www.mathworks.com/products/matlab.html

The MathWorks, Inc. (2026). \*MATLAB\* (Version 26.1 \[R2026a]) \[Computer software]. https://www.mathworks.com/products/matlab.html





