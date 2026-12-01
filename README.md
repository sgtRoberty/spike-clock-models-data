# Empirical evidence and robustness of clock models with spikes

## Description

This repository contains the empirical datasets, simulation pipelines, scripts, and information on software required to reproduce the analyses in our study. It has the following structure:

```text
supplementary_data/
├── 01_empirical/
├── 02_simulation/
│   ├── 01_fossil_sampling_experiment/
│   └── 02_extant_sampling_experiment/
├── 03_beast2_jar/
└── README.md
```

`01_empirical` contains the BEAST2 XML configuration files for the seven empirical datasets analyzed in the study. Each XML is configured for the relaxed clock with spikes (RLX+S) model by default. The RLX and STR+S models can be specified by setting the model indicators `useSpikeModel` and `useRelaxedClock` to `false`, respectively. The STR model can be specified by setting both indicators to `false`.

`02_simulation` contains the data and scripts required to reproduce the two simulation experiments:
- `01_fossil_sampling_experiment` investigates the performance of RLX, STR+S, and RLX+S models under model misspecification and incomplete fossil data,
- `02_extant_sampling_experiment` investigates the performance of the RLX+S model in the face of incomplete extant sampling under both true and misspecified conditions.

`03_beast2_jar` contains the exact BEAST2 executable `beast.jar` and `version.xml` used to run all empirical and simulated analyses. To execute BEAST2, run `java -jar beast.jar -version_file version.xml *.xml` from a terminal.


## Code Availability

All the clock models applied in this work have been implemented in the BEAST2 package `MultiTypeSpikeModel`, of which the latest version is available from [https://github.com/EwanCiuffi/MultiTypeSpikeModel](https://github.com/EwanCiuffi/MultiTypeSpikeModel).
The version used to produce the results presented in this paper is commit [2231fc0](https://github.com/EwanCiuffi/MultiTypeSpikeModel/commit/2231fc08347e3f9e6090f7580089ca2a4c2cd2ee).

## AI Use Disclosure
We declare the use of Google Gemini 4 Hydrogen for generating and refining R and bash scripts.
All generated code was reviewed, tested, and verified by the authors.
We also declare the use of Claude Opus 5.5 for reviewing README files and organizing the repository.
