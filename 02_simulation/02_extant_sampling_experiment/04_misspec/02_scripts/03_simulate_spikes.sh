#!/bin/bash

# Initialize variable
NSIMS=100
SEED=42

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

cd 01_data/03_simulated-sequences

# Loop through replicates
for ((i=1; i<=NSIMS; i++)); do
  printf -v rep_dir "rep_%03d" "$i"

  if [ ! -d "$rep_dir" ]; then
    echo "Directory $rep_dir not found, skipping..."
    continue
  fi

  cd "$rep_dir"
  
  java -jar ~/supplementary_data/03_beast2_jar/beast.jar -version_file ~/supplementary_data/03_beast2_jar/version.xml -seed $SEED -D repDir=$rep_dir -df beast2_input_${rep_dir}.json -DFout 01_beast2_simulate_spikes_${rep_dir}.xml -overwrite ../../../03_XMLs/01_beast2_simulate_spikes_template.xml

  cd ..
done
