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

In its current version, it is optimized to clean and epoch resting state and Task data for time frequency and ERP analysis. CLEAR includes six steps, from BIDS formatting the data, filtering, bad channel rejection and an Option for trigger renaming to ocular correction through ICA algorithms, artifact rejection and the option for epoching. It is user-friendly and flexible and therefore suited for first Basic analysis as well as more sophisticated approaches.



##### Statement of Need

Our pipeline fills the gap between automated pipelines that can be harmonized across sites (e.g ) and individual solutions that are optimized for a specific analysis type. While it includes all common preprocessing steps like other available pipeline (e.g.), it offers additional options like fixing trigger names and epoch baseline or task data according to the analysed paradigm. Default settings are transparently coded in the config file and can easily be adjusted to specific data sets. Meanwhile, summary functions and detailed log files provide valuable Information to evaulate and compare data quality and the influence of different settings, which can alter data sets and results (cite CoScience). Usability is facilated through a detailed README, example data, extensive explanations as comments in the config files, and tutorials. The automatic nature of the pipeline with warnings and compatibility tests make the preprocessing accessible for beginners as well as for experienced researchers.



##### State of the field

There are multiple other available preprocessing pipelines for EEG data. Like most of the other available pipelines cited below, CLEAR runs with MATLAB and EEGLAB and is developed for EEG data collected with the actiCHamp Plus amplifier (Brain Products GmbH) from Brain Vision. However, there are important differences to our CLEAR pipeline. Other than the HAPPE pipeline (Gabrad-Durnam et al., 2018), RELAX Jr (Bailey et al., 2023), and the MADE pipeline (Debnath et al., 2020), our pipeline does not follow a developmental Focus, but was tested to partially developed with an adolescent data set. Thus, it is suitable for older developmental samples and adult data due to flexible filter and artifact rejection settings. Our pipeline was developed across three working groups, for four different Research purposes and can thus be broadly applied without covering a specific line of statistical approach like the PREP Pipeline (Bigdely-Shamlo et al., 2015) and the APP pipeline (da Cruz et al., 2018) which focus on robust statistics. Other than the PyLossLess pipeline (Huberty et al., 2026) and the sEEGnal pipeline (Ramírez-Toraño et al., 2026), our pipeline follows common preprocessing steps that can be adjusted to tbe parsimonious but do not follow a non-destructive strategy per se. Similarily, our CLEAR pipeline features BIDS formatting and quality control like the Automagic piepline, which was developed for large and growing study data sets, but uses a different and more flexible artifact rejection approach. Our pipeline is most similar to the CLEAN pipeline (Böttcher et al., 2026) as it follows similar preprocessing steps. However, CLEAR offers more user-options to adjust each step and default settings to the individual data set and research purpose. With the config file, our CLEAR pipeline is thus uniquely user-friendly, adaptive and still consens-friendly for different research groups to analyse their data in a unified way.





##### Software design

Our CLEAR pipeline is currently specified on EEG data recorded with the actiCHamp Plus amplifier (Brain Products GmbH) from Brain Vision as it is common in the field. It runs on MATLAB (The MathWorks, Inc., 2025 and 2026 tested) and uses the toolsboxes EEGLAB Delorme \& Makeig, 2004)and ERPLAB (Lopez-Calderon \& Luck, 2014). Specific packages used in the pipeline are listed below with the default settings. Although MATLAB is a proprietary Software, it is commonly applied to preprocess EEG data. Our pipeline is designed in a step-wise manner and controlled through a config-file. This archtecture provides transparency as every step can be switched on and off and is stored in an individual folder with summary options for data quality control. Already preprocessed data can be skipped in the preprocessing, making it easy to preprocess subsamples of the data and to add data sets to an ongoing analysis. Furthermore, the step-wise nature helps to have an overview for the automated preprocessing. Automated tests are in place to check the compatibility of pull request with the main branch on github, facilitating contributions from users to the pipeline. With the config file, researchers can easily apply the pipeline and do not have to enter all scripts for individual steps. 

Default settings for the CLEAR pipeline were discussed in two working groups and were consented on as a starting point for researchers to make individual adjustements where necessary for their analysis. The default settings for each step are shortly described in the following (in Figure 1):



After the BIDS formatting, data downsampled to 250 Hz. For line noise removal at 50 and 100 Hz the pop\_cleanline plugin (Mullen, 2012) is used with the option to apply zapline plus first (Klug 2021). Bad channels are identified automatically using pop\_rejchan and are interpolated with spherical interpolation. Afterwards, data is filtered with a 0.1 Hz high-pass filter and a 40 Hz low-pass filter and re-referenced to common average reference. For ICA preparation, a 1 Hz high-pass-filtered version of the data was created, segmented into consecutive 1-s epochs. Data can be cleaned with algorithms provided in FASTER (Nolan et al., 2010) or with ERP Lab (citation) using more lenient criteria then in the final artifact rejection (+/-300 uV, 75 uV step). 

Next, Independent component analysis (ICA) is performed using the extended infomax algorithm to separate neural and artifactual signal contributions  with the runica() function. PCA-based rank adjustment is applied to reduce the risk of rank-related overfitting. Artifactual components are identified using ICLabel (Pion-Tonachini et al., 2019). Components are rejected when the estimated probability for eye, muscle, heart, line-noise, or channel-noise activity exceeded .85, or when the probability for the category “other” exceeded .95. Afterwards, data is segmented into stimulus-locked epochs ranging from -0.4 to 2.6 s relative to stimulus presentation and baseline corrected in the interval from -200 to 0 ms. Final artifact rejection criteria are applied (+/-100 uV, 50 uV step).



Those default settings can serve as a harmonized starting point in many cases but should to be adjusted to the specific research purpose and data sets.The step to fix trigger names is deactivated in the default settings. Our CLEAR pipeline is available on Github with an example data set, tutorials and a detailed README and comments in the code to guide users through options and compatible config settings.



##### Research impact Statement

The CLEAR pipeline was developed within the RU 5389 Contextual influences on dynamic belief updating in volatile environments: Basic mechanisms and clinical implications (RU-5389) (Bruckner et al., 2025, January 17). The pipeline is shared across projects and is already used in EEG data analysis as preregistered (Celik et al. 2026, November 11; Langemeyer et al., 2026, September 8). Furthermore, the pipeline is planned to be used for future projects within the participating working groups and was already shared with other departments and working groups at the University of Hamburg.  

More preregs?



##### Figures

Maybe include handout for default settings and steps?



##### AI usage disclosure

AI (UHHGpT, ???) was used as a supporting tool during coding and reviewing. Output was always critically checked and implemented in the pipeline by the authors.  



##### Acknowledgements of any financial support

DFG – RU5389 funded the authors of this pipeline (Grant RI2853/7-1 for Laura Langemeyer and Alena Rußmann???) 



##### References

Delorme A \& Makeig S (2004) EEGLAB: an open-source toolbox for analysis of single-trial EEG dynamics, Journal of Neuroscience Methods 134:9-21. PDF.

Lopez-Calderon, J., \& Luck, S. J. (2014). ERPLAB: An open-source toolbox for the analysis of event-related potentials. Frontiers in human neuroscience, 8, 213

The MathWorks, Inc. (2025). \*MATLAB\* (Version 25.2.0.3042426 \[R2025b] Update 1) \[Computer software]. https://www.mathworks.com/products/matlab.html

The MathWorks, Inc. (2026). \*MATLAB\* (Version 26.1 \[R2026a]) \[Computer software]. https://www.mathworks.com/products/matlab.html

Klug, M. (2021). Zapline-plus: Improvements of the Zapline function for automatic removal of spectral peaks from EEG/MEG data. GitHub repository. https://github.com/MariusKlug/zapline-plus

Mullen, T. (2012). CleanLine: EEGLAB plugin for line noise removal. San Diego, CA: University of California, San Diego. Available at: https://www.nitrc.org/projects/cleanline/



