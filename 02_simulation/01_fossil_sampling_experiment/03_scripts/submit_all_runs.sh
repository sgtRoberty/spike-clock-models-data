#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# 1. ARGUMENT PARSING & DRY-RUN MODE
# Usage: bash submit_all_runs.sh <experiment_folder> [--dry-run]
# ==============================================================================
DRY_RUN=false
TARGET_DIR=""

for arg in "$@"; do
  case "$arg" in
    --dry-run|-n)
      DRY_RUN=true
      ;;
    -h|--help)
      echo "Usage: bash $0 <experiment_folder> [--dry-run]"
      echo "Example: bash $0 /path/to/01_complete_fossils --dry-run"
      exit 0
      ;;
    *)
      if [[ -z "$TARGET_DIR" ]]; then
        TARGET_DIR="$arg"
      else
        echo "Error: Unexpected extra argument '$arg'." >&2
        echo "Usage: bash $0 <experiment_folder> [--dry-run]" >&2
        exit 1
      fi
      ;;
  esac
done

if [[ -z "$TARGET_DIR" ]]; then
  echo "Error: Please provide the experiment folder containing '01_simulated_data' and '02_beast2_xmls'." >&2
  echo "Usage: bash $0 <experiment_folder> [--dry-run]" >&2
  exit 1
fi

if [[ ! -d "$TARGET_DIR" ]]; then
  echo "Error: Directory '$TARGET_DIR' does not exist." >&2
  exit 1
fi

# Resolve absolute path and extract folder name for job prefix
ROOT_DIR="$(cd "$TARGET_DIR" && pwd)"
EXP_PREFIX="$(basename "$ROOT_DIR")"
SAFE_PREFIX="${EXP_PREFIX//[^a-zA-Z0-9._-]/_}"

SIM_BASE="${ROOT_DIR}/01_simulated_data"
XML_BASE="${ROOT_DIR}/02_beast2_xmls"

if [[ ! -d "$SIM_BASE" || ! -d "$XML_BASE" ]]; then
  echo "Error: Expected '01_simulated_data' and '02_beast2_xmls' inside ${ROOT_DIR}" >&2
  exit 1
fi

if [[ "$DRY_RUN" == true ]]; then
  echo "=== DRY RUN MODE: Previewing rep_001 in '${EXP_PREFIX}' (no files written, no sbatch calls) ==="
fi

SIM_MODELS=("RLX" "RLX+S" "STR+S")
INF_MODELS=("RLX" "RLX+S" "STR+S")

# ==============================================================================
# 2. DISCOVER REPLICATE FOLDERS
# ==============================================================================
mapfile -t REP_DIRS < <(find "$SIM_BASE" -maxdepth 1 -mindepth 1 -type d -name "rep_*" | sort)

if [[ ${#REP_DIRS[@]} -eq 0 ]]; then
  echo "Error: No 'rep_*' directories found in ${SIM_BASE}" >&2
  exit 1
fi

TOTAL_REPS=${#REP_DIRS[@]}

# In dry-run mode, inspect only the first replicate
if [[ "$DRY_RUN" == true ]]; then
  REP_DIRS=("${REP_DIRS[0]}")
fi

total_jobs=0

# ==============================================================================
# 3. GENERATE & SUBMIT SLURM SCRIPTS (3 SIM MODELS x 3 INF MODELS = 9 PER REP)
# ==============================================================================
for rep_dir in "${REP_DIRS[@]}"; do
  rep_name="$(basename "$rep_dir")"        # e.g., rep_001
  rep_num="${rep_name#rep_}"              # e.g., 001

  for sim_mod in "${SIM_MODELS[@]}"; do
    work_dir="${rep_dir}/sim_mod_${sim_mod}"
    if [[ ! -d "$work_dir" ]]; then
      echo "Warning: Missing directory ${work_dir}, skipping."
      continue
    fi

    for inf_mod in "${INF_MODELS[@]}"; do
      xml_file="${XML_BASE}/run-${inf_mod}.xml"
      if [[ ! -f "$xml_file" ]]; then
        echo "Warning: Missing XML template ${xml_file}, skipping."
        continue
      fi

      job_name="${SAFE_PREFIX}_sim_${sim_mod}_inf_${inf_mod}_rep_${rep_num}"
      slurm_script="${work_dir}/submit_sim_${sim_mod}_inf_${inf_mod}.sh"
      slurm_out="slurm_${SAFE_PREFIX}_sim_${sim_mod}_inf_${inf_mod}_rep_${rep_num}-%j.out"
      df_out="run_sim_${sim_mod}_inf_${inf_mod}.out.xml"

      script_content=$(cat <<EOF
#!/bin/bash
#SBATCH --job-name=${job_name}
#SBATCH --output=${slurm_out}
#SBATCH --ntasks=1
#SBATCH --cpus-per-task=1
#SBATCH --mem-per-cpu=1G
#SBATCH --time=24:00:00

cd "${work_dir}" || exit 1

java -jar ~/supplementary_data/03_beast2_jar/beast.jar \\
  -version_file ~/supplementary_data/03_beast2_jar/version.xml \\
  -overwrite \\
  -D simMod="${sim_mod}" \\
  -df var.seq.json \\
  -DFout "${df_out}" \\
  "${xml_file}"
EOF
)

      if [[ "$DRY_RUN" == true ]]; then
        echo "----------------------------------------------------------------------"
        echo "Target Work Dir : ${work_dir}"
        echo "Script Path     : ${slurm_script}"
        echo "Command         : sbatch \"${slurm_script}\""
        echo "--- Script Preview ---"
        echo "$script_content"
      else
        printf "%s\n" "$script_content" > "$slurm_script"
        chmod +x "$slurm_script"
        (cd "$work_dir" && sbatch "$(basename "$slurm_script")")
      fi

      total_jobs=$((total_jobs + 1))
    done
  done
done

echo "----------------------------------------------------------------------"
if [[ "$DRY_RUN" == true ]]; then
  echo "Dry run complete: ${total_jobs} job scripts previewed for $(basename "${REP_DIRS[0]}")."
  echo "Run without '--dry-run' to write scripts and submit all $((total_jobs * TOTAL_REPS)) jobs across ${TOTAL_REPS} replicates."
else
  echo "Successfully generated and submitted ${total_jobs} SLURM jobs for '${EXP_PREFIX}'."
fi