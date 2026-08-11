#!/bin/bash

NSIMS=100
SCENARIO_DIR=""

while [[ "$#" -gt 0 ]]; do
  case $1 in
    --nsims)
      NSIMS="$2"
      shift
      ;;
    -d|--dir)
      SCENARIO_DIR="$2"
      shift
      ;;
    -h|--help)
      echo "Usage: $0 --dir <scenario_folder> [--nsims N]"
      exit 0
      ;;
    *)
      echo "Unknown parameter passed: $1"
      exit 1
      ;;
  esac
  shift
done

if [ -z "$SCENARIO_DIR" ]; then
  echo "Error: Scenario directory is required."
  echo "Usage: $0 --dir <scenario_folder> [--nsims N]"
  exit 1
fi

SCENARIO_PREFIX=$(basename "$SCENARIO_DIR")

if [[ ! "$SCENARIO_DIR" = /* ]]; then
  SCENARIO_DIR="$PWD/$SCENARIO_DIR"
fi

echo "Scenario Prefix: $SCENARIO_PREFIX"
echo "Scenario Directory: $SCENARIO_DIR"
echo "Number of simulations: $NSIMS"

MODELS=("RLX+S" "RLX" "STR+S")

for SIM_MODEL in "${MODELS[@]}"; do
  SIM_DIR="${SCENARIO_DIR}/${SIM_MODEL}-sim"

  echo "========================================"
  echo "Entering Simulation Folder: ${SIM_MODEL}-sim"
  echo "========================================"

  if [ ! -d "$SIM_DIR" ]; then
    echo "Warning: Simulation directory $SIM_DIR not found, skipping..."
    continue
  fi

  cd "$SIM_DIR"/templates*/ || { echo "Templates directory in $SIM_DIR not found, skipping..."; continue; }

  for ((i=1; i<=NSIMS; i++)); do
    rep_dir="rep$i"

    if [ ! -d "$rep_dir" ]; then
      echo "Directory $rep_dir not found, skipping..."
      continue
    fi

    cd "$rep_dir"
    echo "Processing $SIM_MODEL-sim -> $rep_dir"

    for RUN_MODEL in "${MODELS[@]}"; do
      SAFE_RUN_MODEL=$(echo "$RUN_MODEL" | tr '+' '_')
      SAFE_SIM_MODEL=$(echo "$SIM_MODEL" | tr '+' '_')
      SAFE_SCENARIO_PREFIX=$(echo "$SCENARIO_PREFIX" | tr '+' '_')
      
      XML_FILE="${SCENARIO_DIR}/XMLs/run-${RUN_MODEL}.xml"
      
      if [ ! -f "$XML_FILE" ]; then
        echo "  Warning: XML configuration $XML_FILE not found, skipping this run variant..."
        continue
      fi

      job_script="${SAFE_SCENARIO_PREFIX}_sim${SAFE_SIM_MODEL}_inf${SAFE_RUN_MODEL}_job_rep${i}.sh"

      cat > "$job_script" <<EOF
#!/bin/bash
#SBATCH --job-name=${SAFE_SCENARIO_PREFIX}-sim${SAFE_SIM_MODEL}-inf${SAFE_RUN_MODEL}-rep${i}
#SBATCH --output=${SAFE_SCENARIO_PREFIX}-sim${SAFE_SIM_MODEL}-inf${SAFE_RUN_MODEL}-rep${i}-%j.out
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=1G
#SBATCH --time=24:00:00

java -jar ~/beastMCMC/MultiTypeSpikeModel_jar/MultiTypeSpikeModel.jar -version_file ~/beastMCMC/MultiTypeSpikeModel_jar/version.xml -overwrite -df var.seq.json -DFout run-${SAFE_RUN_MODEL}.out.xml $XML_FILE
EOF

      chmod +x "$job_script"

      echo "  Submitting $job_script ..."
      sbatch "$job_script"
    done

    cd ..
  done

  cd "$PWD"
done