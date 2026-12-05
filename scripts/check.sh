#!/usr/bin/env bash
# Run `spakona check`, surface the report, and keep spakona's exit code as the gate.
set -uo pipefail

spakona="${SPAKONA_BIN:-${RUNNER_TEMP:?}/spakona-venv/bin/spakona}"
out_dir="${RUNNER_TEMP:?}/spakona"
mkdir -p "$out_dir"
text_report="$out_dir/report.txt"
json_report="$out_dir/report.json"

truthy() { [[ "${1,,}" == "true" || "$1" == "1" || "${1,,}" == "yes" ]]; }

args=(check --repo . --name "${SPAKONA_BASELINE:?baseline input is required}")
[[ -n "${SPAKONA_LATEST:-}" ]] && args+=(--latest "$SPAKONA_LATEST")
[[ -n "${SPAKONA_PROVIDER:-}" ]] && args+=(--provider "$SPAKONA_PROVIDER")
truthy "${SPAKONA_FAIL_ON_MATCH:-true}" && args+=(--fail-on-match)
offline=false
truthy "${SPAKONA_OFFLINE:-false}" && { args+=(--offline); offline=true; }
if [[ -n "${SPAKONA_ARGS:-}" ]]; then
  read -r -a extra <<< "$SPAKONA_ARGS"
  args+=("${extra[@]}")
fi

# 1. The human report, which is also the gate.
"$spakona" "${args[@]}" > "$text_report" 2>&1
code=$?
cat "$text_report"

# 2. The full JSON report, best effort. Reuse the copy step 1 just pulled.
json_args=("${args[@]}" --json)
$offline || json_args+=(--offline)
if "$spakona" "${json_args[@]}" > "$json_report" 2>/dev/null || [[ -s "$json_report" ]]; then
  "$(dirname "$spakona")/python" -I "$GITHUB_ACTION_PATH/scripts/annotate.py" "$json_report" || true
fi

if truthy "${SPAKONA_SUMMARY:-true}" && [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  {
    echo "### spakona check: \`${SPAKONA_BASELINE}\`"
    echo
    case $code in
      0) echo "No finding failed this run. Read the report: a pass doesn't prove the new API is compatible." ;;
      2) echo "**Failed:** a contract change touches code this repository calls." ;;
      *) echo "**Error:** spakona couldn't complete the check (exit $code)." ;;
    esac
    echo
    echo '~~~text'
    cat "$text_report"
    echo '~~~'
  } >> "$GITHUB_STEP_SUMMARY"
fi

if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  echo "exit-code=$code" >> "$GITHUB_OUTPUT"
  [[ -s "$json_report" ]] && echo "report-json=$json_report" >> "$GITHUB_OUTPUT"
fi

exit "$code"
