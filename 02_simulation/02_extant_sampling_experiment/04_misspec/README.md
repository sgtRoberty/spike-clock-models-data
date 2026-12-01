## Extant sampling misspecification scenario (simulated under rho = 0.01 but inferred under rho = 1)

Full workflow:

```bash
# 1. Simulate true phylogenies and annotate stubs/rates
Rscript 02_scripts/01_simulate_fossilsim_trees_extant_rho0p01.R

# 2. Organize replicate folders and initialize the input JSON (beast2_input_rep_XXX.json)
Rscript 02_scripts/02_make_rep_folders.R

# 3. Simulate branch-specific clock rates and spikes
bash 02_scripts/03_simulate_spikes.sh

# 4. Append simulated clock rates and spikes into the input JSON
Rscript 02_scripts/04_add_spikes_to_json.R

# 5. Simulate sequence alignments under each clock model (RLX, RLX+S, STR+S)
bash 02_scripts/05_simulate_sequences.sh

# 6. Append simulated sequences into model-specific JSONs (beast2_input_rep_XXX_<model>.json)
Rscript 02_scripts/06_add_sequences_to_json.R

# 7. Generate and submit BEAST2 MCMC inference jobs via SLURM
bash 02_scripts/07_submit_beast2_jobs.sh
```
