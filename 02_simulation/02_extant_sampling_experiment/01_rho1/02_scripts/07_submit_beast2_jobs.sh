#!/bin/bash

# Initialize variables
NSIMS=100
SEED=42

# Slurm Configuration Defaults (Adjust these resources as needed)
TIME_LIMIT="12:00:00"
MEM_PER_CPU="1G"
CPUS_PER_TASK=1

# Argument parsing
while [[ "$#" -gt 0 ]]; do
  case $1 in
    --nsims)
      NSIMS="$2"
      shift
      ;;
    --seed)
      SEED="$2"
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--nsims N] [--seed S]"
      exit 0
      ;;
    *)
      echo "Unknown parameter passed: $1"
      exit 1
      ;;
  esac
  shift
done

echo "Number of simulations: $NSIMS"

cd 01_data/03_simulated-sequences || exit 1

# Define model array matching R script outputs
# MODELS=("RLX" "RLX+S" "STR+S")
MODELS=("RLX+S")

# Loop through replicates
for ((i=1; i<=NSIMS; i++)); do
  printf -v rep_dir "rep_%03d" "$i"

  if [ ! -d "$rep_dir" ]; then
    echo "Directory $rep_dir not found, skipping..."
    continue
  fi

  cd "$rep_dir" || continue

  # Inner loop: Iterate over each model subfolder
  for sim_mod in "${MODELS[@]}"; do
    sim_mod_dir="sim_mod_${sim_mod}"

    if [ ! -d "$sim_mod_dir" ]; then
      echo "Subdirectory $sim_mod_dir not found in $rep_dir, skipping..."
      continue
    fi

    cd "$sim_mod_dir" || continue

    inf_mod="${sim_mod}" # Inference using the same model as the simulation only

    json_file="beast2_input_${rep_dir}_${sim_mod}.json"
    xml_out="03_beast2_inference_${inf_mod}_${rep_dir}.xml"
    slurm_script="run_beast_${rep_dir}_sim_mod_${sim_mod}_inf_mod_${inf_mod}.sh"
    job_name="beast_${rep_dir}_sim_mod_${sim_mod}_inf_mod_${inf_mod}"

    cat << EOF > "${slurm_script}"
#!/bin/bash
#SBATCH --job-name=${job_name}
#SBATCH --output=slurm_${job_name}_%j.log
#SBATCH --time=${TIME_LIMIT}
#SBATCH --mem-per-cpu=${MEM_PER_CPU}
#SBATCH --cpus-per-task=${CPUS_PER_TASK}

echo "Starting BEAST2 inference job: ${job_name}"
echo "Running on node: \$(hostname)"

java -jar ~/supplementary_data/03_beast2_jar/beast.jar -version_file ~/supplementary_data/03_beast2_jar/version.xml -seed $SEED -D repDir=${rep_dir} -D simMod=${sim_mod} -df ${json_file} -DFout ${xml_out} -overwrite ../../../../03_XMLs/03_beast2_inference/03_beast2_inference_${inf_mod}_template.xml

echo "Job finished at: \$(date)"
EOF

    # 3. Submit Slurm job
    sbatch "${slurm_script}"

    cd ..
  done

  cd ..
done