#!/bin/bash

# Initialize variables
NSIMS=100
SEQLEN=2500
SEED=42

# Argument parsing
while [[ "$#" -gt 0 ]]; do
  case $1 in
    --nsims)
      NSIMS="$2"
      shift
      ;;
    --seqlen)
      SEQLEN="$2"
      shift
      ;;
    --seed)
      SEED="$2"
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--nsims N] [--seqlen L] [--seed S]"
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
echo "Simulated sequence length: $SEQLEN"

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
  for mod in "${MODELS[@]}"; do
    mod_dir="sim_mod_${mod}"

    if [ ! -d "$mod_dir" ]; then
      echo "Subdirectory $mod_dir not found in $rep_dir, skipping..."
      continue
    fi

    cd "$mod_dir" || continue

    json_file="beast2_input_${rep_dir}_${mod}.json"
    xml_out="02_beast2_simulate_sequences_${rep_dir}_${mod}.xml"

    # Execute BEAST using the model-specific JSON file
    java  -jar ~/supplementary_data/03_beast2_jar/beast.jar \
          -version_file ~/supplementary_data/03_beast2_jar/version.xml \
          -seed "$SEED" \
          -D repDir="${rep_dir}" \
          -D mod="${mod}" \
          -D seqLen="${SEQLEN}" \
          -df "${json_file}" \
          -DFout "${xml_out}" \
          -overwrite ../../../../03_XMLs/02_beast2_simulate_sequences_template.xml

    # Clean up state file if generated in model subfolder
    rm -f 02_beast2_simulate_sequences_template.xml.state

    cd ..
  done

  cd ..
done