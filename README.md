# Empirical evidence and robustness of clock models with spikes

## Description

This repository has the following structure:

`beast2_jar`: contains the BEAST 2 JAR file and `version.xml` used to generate the results of this manuscript. BEAST 2 analysis can be performed using `java -jar MultiTypeSpikeModel.jar -version_file version.xml *.xml`.

`empirical`: contains the XML files of the seven clades analyzed. The clock model specified is RLX+S. RLX and STR+S models can be specified by changing the model indicators `useSpikeModel` and `useRelaxedClock` to `false`, respectively.

`simulation`: contains the simulated data that can be used to reproduce the simulation study of the manuscript. Here, `scenario1` corresponds to the complete-sequence scenario, `scenario2` the 1\% fossil sequence data scenario, and `scenario3` the extant sample only scenario. Each `scenario` folder contains a `XMLs` folder that contains three XML files for inference, corresponding to RLX, RLX+S, and STR+S models. A `submit_all_runs.sh` script is provided to submit inference jobs via SLURM in batch. To submit all jobs for a scenario (e.g., `scenario1`), simply execute `bash submit_all_runs.sh --dir scenario1`.

## Code/software

The source code of the Multi-type Spike Model could be found at [https://github.com/EwanCiuffi/MultiTypeSpikeModel](https://github.com/EwanCiuffi/MultiTypeSpikeModel).