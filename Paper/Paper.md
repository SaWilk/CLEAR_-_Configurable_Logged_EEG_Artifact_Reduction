### Paper draft

##### CLEAR: EEG Preprocessing Pipeline Configurable, Logged EEG Artifact Reduction

title: 'CLEAR: EEG Preprocessing Pipeline Configurable, Logged EEG Artifact Reduction '
tags:

Matlab

EEGLab

EEG preprocessing
authors:

name:  
orcid: 
equal-contrib: true
affiliation: "1, 2" # (Multiple affiliations must be quoted)
affiliations: University of Hamburg, University of Leipzig

name:
index:
ror:

date:
bibliography: paper.bib



##### Summary

CLEAR is an automated pipeline for preprocessing EEG data in a time-efficient and reproducible and efficient way, that can easily be harmonized across different branches of analysis.

It is optimized to clean and epoch resting state and task data for time frequency and ERP analysis. CLEAR includes six steps, from BIDS conversion of the data, filtering, bad channel rejection and an option for trigger renaming to ocular correction through ICA algorithms, artifact rejection and the option for epoching. It is user-friendly and flexible and therefore suited for first basic analysis as well as more sophisticated approaches.



##### Statement of Need

Our pipeline fills the gap between automated pipelines that can be harmonized across sites and individual solutions that are optimized for a specific analysis type. While it includes all common preprocessing steps like other available pipeline, it offers additional options like fixing trigger names and epoch baseline or task data according to the analysed paradigm. Default settings are transparently coded in the config file and can easily be adjusted to specific data sets. Meanwhile, summary functions and detailed log files provide valuable Information to evaluate and compare data quality and the influence of different settings, which can alter data sets and results (Paul et al., 2022; 2026). Usability is facilated through a detailed README, example data, extensive explanations as comments in the config files, and tutorials. The automatic nature of the pipeline with warnings and compatibility tests make the preprocessing accessible for beginners as well as for experienced researchers. Its main purpose is to harmonized eeg preprocessing across different sites and working groups, while still offering enough flexiblity to be adaptable to individual aims of analysis. 



##### State of the field

There are multiple other available preprocessing pipelines for EEG data. Like most of the other available pipelines cited below, CLEAR runs with MATLAB and EEGLAB and is developed for EEG data collected with the actiCHamp Plus amplifier (Brain Products GmbH) from Brain Vision. However, there are important differences to our CLEAR pipeline:

The HAPPE pipeline (Gabard-Durnam et al., 2018), RELAX Jr (Bailey et al., 2023; hill et al., 2024), and the MADE pipeline (Debnath et al., 2020) were specifically developed for noisy developmental data sets. Our pipeline does not follow a developmental focus, but was tested and partially developed with an adolescent data set. Thus, it is suitable for older developmental samples and can also be used to preprocess adult data in a comparable and harmonized way due to flexible filter options and artifact rejection settings. Our pipeline was developed across three working groups, working on four different research aims and can thus be broadly applied without covering a specific line of statistical approach like the PREP Pipeline (Bigdely-Shamlo et al., 2015) and the APP pipeline (da Cruz et al., 2018). Our pipeline follows common preprocessing steps that are agreed on across working groups, while it can also be adjusted to be parsimonious. However, it does not follow a non-destructive strategy per se like the PyLossLess pipeline (Huberty et al., 2026) and the sEEGnal pipeline (Ramírez-Toraño et al., 2026). Similar to the Automagic pipeline (Pedroni et al., 2019), our CLEAR pipeline features BIDS conversion and quality control, but uses a more flexible artifact rejection approach. Our pipeline is most similar to the CLEAN pipeline (Böttcher et al., 2026) and follows similar preprocessing steps. However, CLEAR offers more user-options to adjust each step and default settings to the individual data set and research purpose. With the config file, our CLEAR pipeline is thus user-friendly, adaptive and still consens-friendly for different research groups to analyse their data in a unified way with different analysis aims.

In sum, we developed CLEAR to implement joint preprocessing defaults for our research unit and working groups while retaining control over choices such as trigger remapping, epoch definitions, and artifact-rejection criteria. A separate configuration of a new pipeline rather than contributing to existing pipelines allowed the direct implementation of shared preprocessing steps and defaults and can now easily be shared and compared across working groups.

##### 

##### Software design

Our CLEAR pipeline is currently specified on EEG data recorded with the actiCHamp Plus amplifier (Brain Products GmbH) from Brain Vision as it is common in the field. It runs on MATLAB (The MathWorks, Inc., 2025 and 2026 tested) and uses the toolsboxes EEGLAB Delorme \& Makeig, 2004)and ERPLAB (Lopez-Calderon \& Luck, 2014). Specific packages used in the pipeline are listed below with the default settings. Although MATLAB is a proprietary Software, it is commonly applied to preprocess EEG data. Our pipeline is designed in a step-wise manner and controlled through a config-file. This archtecture provides transparency as every step can be switched on and off and is stored in an individual folder with summary options for data quality control. Already preprocessed data can be skipped in the preprocessing, making it easy to preprocess subsamples of the data and to add data sets to an ongoing analysis. Furthermore, the step-wise nature helps to have an overview for the automated preprocessing. Automated tests are in place to check the compatibility of pull request with the main branch on github, facilitating contributions from users to the pipeline. With the config file, researchers can easily apply the pipeline and do not have to enter all scripts for individual steps. A disadvantage of this architecture might be the limited engagement with the actual code of each step which might offer oportunities to further develop the pipeline, implement offical add-ons or adjust individual settings like the order of filtering steps and bad channel rejection, for instance. Since our purpose is to focus on usability and pre-implemented options to choose from to harmonize eeg preprocessing, we decided on the step-wise and config-centered programming. 

Default settings for the CLEAR pipeline were discussed in two working groups and were consented on as a starting point for researchers to make individual adjustements where necessary for their analysis. The default settings for each step are shortly described in the following (in Figure 1):



After the BIDS conversion, data downsampled to 250 Hz. For line noise removal at 50 and 100 Hz the pop\_cleanline plugin (Mullen, 2012) is used with the option to apply zapline plus first (Klug 2021). Bad channels are identified automatically using pop\_rejchan and are interpolated with spherical interpolation. Afterwards, data is filtered with a 0.1 Hz high-pass filter and a 40 Hz low-pass filter and re-referenced to common average reference. For ICA preparation, a 1 Hz high-pass-filtered version of the data was created, segmented into consecutive 1-s epochs. Data can be cleaned with algorithms provided in FASTER (Nolan et al., 2010) or with ERPLAB (Lopez-Calderon \& Luck, 2014) using more lenient criteria then in the final artifact rejection (+/-300 uV, 75 uV step).

Next, Independent component analysis (ICA) is performed using the extended infomax algorithm to separate neural and artifactual signal contributions  with the runica() function. PCA-based rank adjustment is applied to reduce the risk of rank-related overfitting. Artifactual components are identified using ICLabel (Pion-Tonachini et al., 2019). Components are rejected when the estimated probability for eye, muscle, heart, line-noise, or channel-noise activity exceeded .85, or when the probability for the category “other” exceeded .95. Afterwards, data is segmented into stimulus-locked epochs ranging from -0.4 to 2.6 s relative to stimulus presentation and baseline corrected in the interval from -200 to 0 ms. Final artifact rejection criteria are applied (+/-100 uV, 50 uV step).



Those default settings were agreed on by two working groups from the university of Hamburg as basic settings for common ERP and time frequency analysis. For single-trial analysis or specific time frequency analysis, the default settings might need to be adjusted. Thus, they can serve as a harmonized starting point in many cases but should to be adjusted to the specific research purpose and data sets.The step to fix trigger names is deactivated in the default settings and can be used if necessary for the data. Our CLEAR pipeline is available on Github (https://github.com/SaWilk/CLEAR\_-\_Configurable\_Logged\_EEG\_Artifact\_Reduction) with an example data set, tutorials and a detailed README and comments in the code to guide users through options and compatible config settings.Netheless, we are aware of the risk that our default settings might be misunderstood as recommendations and seek to clarifiy that in our code comments and README. 



##### Research impact Statement

The CLEAR pipeline was developed within the RU 5389 Contextual influences on dynamic belief updating in volatile environments: Basic mechanisms and clinical implications (RU-5389) (Bruckner et al., 2025, January 17). The pipeline is shared across projects and is already used in EEG data analysis as preregistered (Celik et al. 2026, November 11; Langemeyer et al., 2026, September 8). Furthermore, the pipeline is planned to be used for future projects within the participating working groups and was already shared with other departments and working groups at the University of Hamburg.





##### Figures

Maybe include handout for default settings and steps?



##### AI usage disclosure

UHHGPT (internal AI within the university of Hamburg) was used to provide editorial feedback on the manuscript. The authors reviewed all suggestions and are responsible for the final text. 

AI (UHHGpT, Claude OpenAI) was also used to review code, interpret error messages and sugguest changes in the code. Again, the authors critically reviewed the code, and implemented it manually in the pipeline. The authors are responsible for the final code.

##### 

##### Acknowledgements of any financial support

The DFG – RU5389 funded the authors of this pipeline (Grant RI2853/7-1 for Laura Langemeyer and Alena Rußmann)



##### References

\- Bailey, N. W., Biabani, M., Hill, A. T., Miljevic, A., Rogasch, N. C., McQueen, B., ... \& Fitzgerald, P. B. (2023). Introducing RELAX: An automated pre-processing pipeline for cleaning EEG data-Part 1: Algorithm and application to oscillations. \*Clinical Neurophysiology, 149\*, 178-201.

\- Bailey, N. W., Hill, A. T., Biabani, M., Murphy, O. W., Rogasch, N. C., McQueen, B., ... \& Fitzgerald, P. B. (2023). RELAX part 2: A fully automated EEG data cleaning algorithm that is applicable to Event-Related-Potentials. \*Clinical Neurophysiology, 149\*, 202-222.

\- Bigdely-Shamlo, N., Mullen, T., Kothe, C., Su, K. M., \& Robbins, K. A. (2015). The PREP pipeline: standardized preprocessing for large-scale EEG analysis. \*Frontiers in neuroinformatics, 9\*, 16. https://doi.org/10.3389/fninf.2015.00016

\- Böttcher, A., Wendiggensen, P., Mückschel, M., Hoffmann, S., Buss, C., Kölch, M., ... \& Beste, C. (2026). Standardizing EEG preprocessing for cross-site integration-the CLEAN pipeline. \*NeuroImage\*, 121812. https://doi.org/10.1016/j.neuroimage.2026.121812

\- Bruckner, R., Bott, A., Gluth, S., Donner, T. H., Arazi, A., Calder-Travis, J. M., … Lincoln, T. M., PhD. (2025, January 17). \[DFG-RU5389] Contextual influences on dynamic belief updating in volatile environments: Basic mechanisms and clinical implications. https://doi.org/10.17605/OSF.IO/64U7M

\- Celik, I., Rußmann, A. N., Langemeyer, L. S., Riesel, A., \& Lincoln, T. M., PhD. (2026, November 11). Developmental Differences in Dynamic Belief Updating: General Learning Mechanisms and the Influence of Social and Monetary Feedback. Retrieved from osf.io/j4z9p

\- da Cruz, J. R., Chicherov, V., Herzog, M. H., \& Figueiredo, P. (2018). An automatic pre-processing pipeline for EEG analysis (APP) based on robust statistics. \*Clinical Neurophysiology, 129\*(7), 1427-1437. https://doi.org/10.1016/j.clinph.2018.04.600

\- Debnath, R., Buzzell, G. A., Morales, S., Bowers, M. E., Leach, S. C., \& Fox, N. A. (2020). The Maryland analysis of developmental EEG (MADE) pipeline. \*Psychophysiology, 57\*(6), e13580.

\- Delorme A \& Makeig S (2004) EEGLAB: an open-source toolbox for analysis of single-trial EEG dynamics, \*Journal of Neuroscience Methods 134\*:9-21. PDF.

\- Gabard-Durnam, L. J., Mendez Leal, A. S., Wilkinson, C. L., \& Levin, A. R. (2018). The Harvard Automated Processing Pipeline for Electroencephalography (HAPPE): standardized processing software for developmental and high-artifact data. \*Frontiers in neuroscience, 12\*, 97. https://doi.org/10.3389/fnins.2018.00097

\- Hill, A. T., Enticott, P. G., Fitzgerald, P. B., \& Bailey, N. W. (2024). RELAX‐Jr: An Automated Pre‐Processing Pipeline for Developmental EEG Recordings. \*Human brain mapping, 45\*(14), e70034.

\- Huberty, S., Desjardins, J., Collins, T., Elsabbagh, M., \& O’Reilly, C. (2026). PyLossless: A non-destructive EEG processing pipeline. \*Behavior Research Methods, 58\*(8), 220.

\- Klug, M. (2021). Zapline-plus: Improvements of the Zapline function for automatic removal of spectral peaks from EEG/MEG data. GitHub repository. https://github.com/MariusKlug/zapline-plus

\- Langemeyer, L. S., Rußmann, A. N., Celik, I., Wilken, S., Lincoln, T. M., PhD, \& Riesel, A. (2026, September 8). The association between dynamic belief updating and psychopathology in adolescence and the influence of everyday social reward context. Retrieved from osf.io/bs7eh

\- Lopez-Calderon, J., \& Luck, S. J. (2014). ERPLAB: An open-source toolbox for the analysis of event-related potentials. \*Frontiers in human neuroscience, 8\*, 213

\- The MathWorks, Inc. (2025). \*MATLAB\* (Version 25.2.0.3042426 \[R2025b] Update 1) \[Computer software]. https://www.mathworks.com/products/matlab.html

\- The MathWorks, Inc. (2026). \*MATLAB\* (Version 26.1 \[R2026a]) \[Computer software]. https://www.mathworks.com/products/matlab.html

\- Mullen, T. (2012). CleanLine: EEGLAB plugin for line noise removal. San Diego, CA: University of California, San Diego. Available at: https://www.nitrc.org/projects/cleanline/

\- Nolan, H., Whelan, R., \& Reilly, R. B. (2010). FASTER: fully automated statistical thresholding for EEG artifact rejection. \*Journal of neuroscience methods, 192\*(1), 152-162.

\- Paul, K., Paping, J., \& Wacker, J. (2026). Variability in Preprocessing and Analysis of the Error‐Related Negativity in Adult Response‐Conflict Studies: A Systematic Review. \*Psychophysiology, 63\*(10), e70402.

\- Paul, K., Short, C. A., Beauducel, A., Carsten, H. P., Härpfer, K., Hennig, J., ... \& Wacker, J. (2022). The methodology and dataset of the coscience eeg-personality project–a large-scale, multi-laboratory project grounded in cooperative forking paths analysis. \*Personality Science, 3\*(1), e7177.

\- Pedroni, A., Bahreini, A., \& Langer, N. (2019). Automagic: Standardized preprocessing of big EEG data. \*NeuroImage, 200\*, 460-473. https://doi.org/10.1016/j.neuroimage.2019.06.046

\- Pion-Tonachini, L., Kreutz-Delgado, K., \& Makeig, S. (2019). ICLabel: An automated electroencephalographic independent component classifier, dataset, and website. \*NeuroImage, 198\*, 181-197.

\- Ramírez-Toraño, F., Hatlestad-Hall, C., Drews, A., Renvall, H., Rossini, P. M., Marra, C., ... \& Bruña, R. (2026). sEEGnal: an automated EEG preprocessing pipeline evaluated against expert-driven preprocessing. \*Computers in Biology and Medicine, 213\*, 111837.

