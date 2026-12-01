## Description of `01_fossil_sampling_experiment`

`01_fossil_sampling_experiment` contains the data and scripts required to reproduce the simulation study that investigates clock model performance under varying levels of fossil data completeness.

```text
01_fossil_sampling_experiment/
├── 01_simulation_xmls/
│   ├── simulateParameters.xml
│   ├── simulateFossilSimTrees.R
│   ├── simulateSpikes.xml
│   └── seqsim.xml
├── 02_data/
│   ├── 01_complete_fossils/
│   │   ├── 01_simulated_data/
│   │   │   └── rep_001/ ... rep_100/
│   │   └── 02_beast2_xmls/
│   │       ├── run-RLX.xml
│   │       ├── run-RLX+S.xml
│   │       └── run-STR+S.xml
│   ├── 02_1pct_fossils/
│   │   ├── 01_simulated_data/
│   │   └── 02_beast2_xmls/
│   └── 03_extant_only/
│       ├── 01_simulated_data/
│       └── 02_beast2_xmls/
├── 03_scripts/
│   └── submit_all_runs.sh
└── README.md
```

### `01_simulation_xmls`

`01_simulation_xmls` contains three BEAST2 XML templates and one R script used to generate the simulated datasets across all replicates:
- `simulateParameters.xml`: Simulates branching-process, clock model, and substitution model parameter values.
- `simulateFossilSimTrees.R`: Simulates the underlying phylogenetic trees based on the simulated branching-process parameters.
- `simulateSpikes.xml`: Simulates branch-specific clock rates and spikes.
- `seqsim.xml`: Simulates sequence alignments along the simulated tree under each clock model (RLX, RLX+S, and STR+S).

### `02_data`

In total, three scenarios are included in `02_data`:
- `01_complete_fossils`: complete fossil sequence data,
- `02_1pct_fossils`: 1% fossil sequence data,
- `03_extant_only`: extant samples only.

Each scenario folder above contains two subdirectories:
1. `01_simulated_data/`: Contains 100 independent simulation replicates (`rep_001/` through `rep_100/`). To avoid redundancy, files shared across all three generative clock models are stored at the replicate root, while model-specific files are nested inside `sim_mod_*` subdirectories:

```text
rep_001/
├── branchRates_spikes.log              # Simulated branch rates and spike logs (shared)
├── simulateSpikes.out.xml              # Executed rate-simulation XML (shared)
├── trueTree.newick                     # True simulated phylogeny in Newick format (shared)
├── trueTree_branchRates_spikes.tre     # True tree annotated with branch rates/spikes (shared)
├── var.json                            # True tree and simulation parameters; input for simulateSpikes.xml (shared)
├── var.spikes.json                     # True tree, parameters, and simulated clock rates/spikes; input for seqsim.xml (shared)
├── sim_mod_RLX/                        # Outputs generated under the RLX clock model
│   ├── seqsim.out.xml                  # Executed sequence-simulation XML
│   ├── simulatedSeqs.tree              # True tree with branch rates/spikes used for sequence simulation
│   ├── simulatedSeqs.xml               # Simulated sequence alignment
│   └── var.seq.json                    # True tree, parameters, and simulated sequences; input (-df) for BEAST2 inference
├── sim_mod_RLX+S/                      # Outputs generated under the RLX+S clock model
│   └── ...
└── sim_mod_STR+S/                      # Outputs generated under the STR+S clock model
    └── ...
```

2. `02_beast2_xmls/`: Contains three BEAST2 XML files for MCMC inference (`run-RLX.xml`, `run-RLX+S.xml`, and `run-STR+S.xml`), corresponding to the RLX, RLX+S, and STR+S clock models.

### `03_scripts`

A `submit_all_runs.sh` script is provided to generate and submit BEAST2 inference jobs via SLURM in batch across all 100 replicates and all 3×3=9 simulation-by-inference model combinations (900 jobs per scenario).

To submit all jobs for a scenario (e.g., `01_complete_fossils`), execute the following command from within `03_scripts/` (the script assumes `supplementary_data` is located in your home directory, `~/supplementary_data`):

```bash
cd 03_scripts
bash submit_all_runs.sh ../02_data/01_complete_fossils
```

To preview the generated SLURM scripts and commands without submitting jobs, add the `--dry-run` flag:

```bash
bash submit_all_runs.sh ../02_data/01_complete_fossils --dry-run
```

AI Assistance Disclosure: Google Gemini was used to assist in generating and refining the `FossilSim` tree simulation script `simulateFossilSimTrees.R` and the batch submission script `submit_all_runs.sh`.
