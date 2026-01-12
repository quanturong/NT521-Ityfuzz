#!/bin/bash
# Ablation Study Pipeline for ItyFuzz (B1) - NO "[INFO]" prefix
# Output:
# PHASE 1: LOAD DATASET
# PHASE 2: TRAIN/FUZZ
# PHASE 3: OUTPUT RESULTS

set -euo pipefail

# ============================================================================
# CONFIGURATION
# ============================================================================
ITYFUZZ="/home/quan/.ityfuzz/bin/ityfuzz"
B1_DIR="./VeriSmart-benchmarks-master/benchmarks/B1"

TIMEOUT_SECONDS=60
SEED=42

RESULTS_DIR="./ablation_study_pipeline_$(date +%Y%m%d_%H%M%S)"
CSV_PATH="$RESULTS_DIR/ablation_results.csv"

VARIANTS=("Rand" "DF" "Full")
NUM_CONTRACTS="${1:-0}"  # 0 = all

# ============================================================================
# HELPERS
# ============================================================================
pct_fmt() {  # prints like " 0%" / " 1%" / "99%"
  printf "%2d%%" "$1"
}

# Portable dir size via python3
dir_size_bytes() {
  local dir="$1"
  if [ ! -d "$dir" ]; then
    echo "0"
    return
  fi
  python3 - <<'PY' "$dir"
import os, sys
root = sys.argv[1]
total = 0
for dp, dn, fn in os.walk(root):
    for f in fn:
        p = os.path.join(dp, f)
        try:
            total += os.path.getsize(p)
        except OSError:
            pass
print(total)
PY
}

# Try to locate corpus directory under work_dir
find_corpus_dir() {
  local work_dir="$1"
  local candidates=(
    "$work_dir/corpus"
    "$work_dir/queue"
    "$work_dir/seeds"
    "$work_dir/state_corpus"
    "$work_dir/infant_state_corpus"
  )
  for c in "${candidates[@]}"; do
    if [ -d "$c" ]; then
      echo "$c"
      return
    fi
  done

  local found
  found="$(find "$work_dir" -maxdepth 3 -type d \( -name "corpus" -o -name "queue" -o -name "state_corpus" -o -name "infant_state_corpus" \) 2>/dev/null | head -n 1 || true)"
  echo "$found"
}

reset_variant_env() {
  unset ITYFUZZ_SNAPSHOT_STRATEGY \
        ITYFUZZ_SNAPSHOT_PROBABILITY \
        ITYFUZZ_ENABLE_COMPARISON_PRUNING \
        ITYFUZZ_ENABLE_PRUNING \
        ITYFUZZ_ENABLE_VOTING || true
}

apply_variant_env() {
  local variant="$1"
  reset_variant_env
  case "$variant" in
    Rand) export ITYFUZZ_SNAPSHOT_STRATEGY="random" ;;
    DF)   export ITYFUZZ_SNAPSHOT_STRATEGY="dataflow" ;;
    Full) export ITYFUZZ_SNAPSHOT_STRATEGY="dataflow_comparison" ;;
  esac
}

# Print one status line like:
# [ 0%] [x] [Rand] OOM (27s, 0B)
print_status_line() {
  local percent="$1" mark="$2" variant="$3" status="$4" dur="$5" bytes="$6"
  printf "[%s] [%s] [%s] %s (%ss, %sB)\n" "$(pct_fmt "$percent")" "$mark" "$variant" "$status" "$dur" "$bytes"
}

# ============================================================================
# RUN ONE EXPERIMENT
# ============================================================================
run_one() {
  local contract_path="$1"
  local contract_name="$2"
  local variant="$3"
  local exp_idx="$4"
  local exp_total="$5"

  local percent=$(( exp_idx * 100 / exp_total ))
  local work_dir="$RESULTS_DIR/$variant/$contract_name"
  mkdir -p "$work_dir"

  apply_variant_env "$variant"

  # Build ityfuzz command (adjust only here if needed)
  local cmd=(
    "$ITYFUZZ" evm
    -c eth
    --target "$contract_path"
    -w "$work_dir"
    --seed "$SEED"
    --timeout "$TIMEOUT_SECONDS"
  )

  local start_ts end_ts dur
  start_ts="$(date +%s)"

  local outer_timeout=$((TIMEOUT_SECONDS + 15))
  local status="ERROR"
  local mark="x"
  local bytes="0"

  if timeout "$outer_timeout" "${cmd[@]}" > "$work_dir/output.log" 2>&1; then
    status="COMPLETE"
    mark="✓"

    local corpus_dir
    corpus_dir="$(find_corpus_dir "$work_dir")"
    if [ -n "$corpus_dir" ]; then
      bytes="$(dir_size_bytes "$corpus_dir")"
    else
      bytes="0"
    fi
  else
    local exit_code=$?
    if [ "$exit_code" -eq 124 ]; then
      status="TIMEOUT"
    elif grep -qiE "out of memory|oom" "$work_dir/output.log" 2>/dev/null; then
      status="OOM"
    else
      status="ERROR"
    fi
    mark="x"
    bytes="0"
  fi

  end_ts="$(date +%s)"
  dur=$((end_ts - start_ts))

  echo "$contract_name,$variant,$TIMEOUT_SECONDS,$bytes,$status,$dur" >> "$CSV_PATH"
  print_status_line "$percent" "$mark" "$variant" "$status" "$dur" "$bytes"
}

# ============================================================================
# MAIN
# ============================================================================
echo "PHASE 1: LOAD DATASET"

if [ ! -x "$ITYFUZZ" ]; then
  echo "[ERROR] ityfuzz not found or not executable: $ITYFUZZ" >&2
  exit 1
fi

if [ ! -d "$B1_DIR" ]; then
  echo "[ERROR] B1 directory not found: $B1_DIR" >&2
  exit 1
fi

echo "Loading from: $B1_DIR"

mapfile -t CONTRACTS < <(find "$B1_DIR" -name "*.sol" -type f | sort)
if [ "${#CONTRACTS[@]}" -eq 0 ]; then
  echo "[ERROR] No contracts found in B1" >&2
  exit 1
fi

if [ "$NUM_CONTRACTS" -gt 0 ] && [ "$NUM_CONTRACTS" -lt "${#CONTRACTS[@]}" ]; then
  CONTRACTS=( "${CONTRACTS[@]:0:$NUM_CONTRACTS}" )
fi

DATASET_CONTRACTS="${#CONTRACTS[@]}"
echo "Dataset contracts: $DATASET_CONTRACTS"
echo "Contracts found: $DATASET_CONTRACTS/$DATASET_CONTRACTS"
echo "Fuzzing timeout: $TIMEOUT_SECONDS seconds per contract"
echo "Variants to test: 3 (Rand, DF, Full)"
TOTAL_EXPERIMENTS=$(( ${#CONTRACTS[@]} * ${#VARIANTS[@]} ))
echo "Total experiments: $TOTAL_EXPERIMENTS"
echo "Dataset loaded successfully ✓"

mkdir -p "$RESULTS_DIR"
echo "contract,variant,timeout_seconds,corpus_size_bytes,status,run_time_seconds" > "$CSV_PATH"

echo ""
echo "PHASE 2: TRAIN/FUZZ"
echo "Results directory: $RESULTS_DIR"
echo ""

exp_idx=0
for contract_path in "${CONTRACTS[@]}"; do
  contract_name="$(basename "$contract_path" .sol)"
  echo "Contract: $contract_name"
  for variant in "${VARIANTS[@]}"; do
    exp_idx=$((exp_idx + 1))
    run_one "$contract_path" "$contract_name" "$variant" "$exp_idx" "$TOTAL_EXPERIMENTS"
  done
done

echo ""
echo "PHASE 3: OUTPUT RESULTS"
echo "Exporting results to: $CSV_PATH"

complete=$(grep -c ",COMPLETE," "$CSV_PATH" 2>/dev/null || true)
oom=$(grep -c ",OOM," "$CSV_PATH" 2>/dev/null || true)
timeout=$(grep -c ",TIMEOUT," "$CSV_PATH" 2>/dev/null || true)
error=$(grep -c ",ERROR," "$CSV_PATH" 2>/dev/null || true)

complete=${complete:-0}; oom=${oom:-0}; timeout=${timeout:-0}; error=${error:-0}

echo "Summary by Status:"
echo "  - COMPLETE: $complete"
echo "  - OOM: $oom"
[ "$timeout" -gt 0 ] && echo "  - TIMEOUT: $timeout"
[ "$error" -gt 0 ] && echo "  - ERROR: $error"

echo "Summary by Variant:"
for v in "${VARIANTS[@]}"; do
  v_total=$(grep -c ",$v," "$CSV_PATH" 2>/dev/null || true)
  v_complete=$(grep ",$v," "$CSV_PATH" 2>/dev/null | grep -c ",COMPLETE," 2>/dev/null || true)
  v_total=${v_total:-0}; v_complete=${v_complete:-0}

  rate=$(awk -v c="$v_complete" -v t="$v_total" 'BEGIN{ if(t>0) printf("%.1f", (c*100.0)/t); else printf("0.0") }')

  avg=$(awk -F',' -v V="$v" '
    NR>1 && $2==V && $5=="COMPLETE" {sum += $4; n += 1}
    END { if (n>0) printf("%.1f", sum/n); else printf("0.0") }
  ' "$CSV_PATH")

  echo "  - $v: COMPLETE $v_complete/$v_total (${rate}%), Avg Corpus ${avg}B"
done

echo "Results exported successfully."
echo "Results directory: $RESULTS_DIR"
