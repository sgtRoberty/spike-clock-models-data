## Description of `02_extant_sampling_experiment`

`02_extant_sampling_experiment` contains the data and scripts required to reproduce the simulation study that investigates RLX+S model performance under varying extant sampling proportions.

```text
02_extant_sampling_experiment/
├── 01_rho1/                      # Extant sampling proportion rho = 1.0 (complete extant sampling)
├── 02_rho0p1/                    # Extant sampling proportion rho = 0.1 (10% extant sampling)
├── 03_rho0p01/                   # Extant sampling proportion rho = 0.01 (1% extant sampling)
├── 04_misspec/                   # Model misspecification scenario (simulated under rho = 0.01 and inferred under rho = 1)
└── README.md
```

Each scenario directory follows a standardized layout:

```text
<scenario>/
├── 01_data/
│   ├── 01_simulated-parameters/  # True simulation parameter logs (truth_parameters.log)
│   ├── 02_simulated-trees/       # Simulated true trees (truth_trees.tre)
│   └── 03_simulated-sequences/   # Per-replicate folders (rep_001–rep_100) with JSONs and alignments
├── 02_scripts/
│   ├── 01_simulate_fossilsim_trees_extant_*.R
│   ├── 02_make_rep_folders.R
│   ├── 03_simulate_spikes.sh
│   ├── 04_add_spikes_to_json.R
│   ├── 05_simulate_sequences.sh
│   ├── 06_add_sequences_to_json.R
│   └── 07_submit_beast2_jobs.sh
├── 03_XMLs/
│   ├── 01_beast2_simulate_spikes_template.xml
│   ├── 02_beast2_simulate_sequences_template.xml
│   └── 03_beast2_inference/      # BEAST2 MCMC inference XMLs (under RLX+S model)
└── README.md
```

### Scenario Overview

In total, four scenarios are included:
- `01_rho1/`: complete extant sampling,
- `02_rho0p1/`: 10% extant sampling,
- `03_rho0p01/`: 1% extant sampling,
- `04_misspec/`: misspecified extant sampling proportion, where trees and data were simulated under rho = 0.01 but inferred under rho = 1.

Each scenario folder is self-contained and includes its own `README.md` with scenario-specific details.
Because all simulated datasets and input JSONs are already included, you can run BEAST2 inference straight away in a scenario directory (e.g., `01_rho1`):

```bash
cd 01_rho1

# Generate and submit BEAST2 MCMC inference jobs via SLURM
bash 02_scripts/07_submit_beast2_jobs.sh
```

To reproduce a scenario from scratch, navigate into its directory (e.g., `cd 01_rho1`) and execute the numbered pipeline scripts in order:

```bash
cd 01_rho1

# 1. Simulate true phylogenies and annotate branch stubs/rates
Rscript 02_scripts/01_simulate_fossilsim_trees_extant_rho1.R

# 2. Create replicate directories (rep_001–rep_100) and initial JSON files
Rscript 02_scripts/02_make_rep_folders.R

# 3. Simulate branch-specific clock rates and spikes
bash 02_scripts/03_simulate_spikes.sh

# 4. Append simulated clock rates and spikes into JSON files
Rscript 02_scripts/04_add_spikes_to_json.R

# 5. Simulate sequence alignments under each generative clock model
bash 02_scripts/05_simulate_sequences.sh

# 6. Append simulated sequence alignments into JSON files
Rscript 02_scripts/06_add_sequences_to_json.R

# 7. Generate and submit BEAST2 MCMC inference jobs via SLURM
bash 02_scripts/07_submit_beast2_jobs.sh
```

AI Assistance Disclosure: Google Gemini was used to assist in generating and refining the R and bash scripts.
