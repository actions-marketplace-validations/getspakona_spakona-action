#!/usr/bin/env bash
# Install spakona into its own virtualenv so it never touches the job's Python.
set -euo pipefail

venv="${RUNNER_TEMP:?}/spakona-venv"
"${SPAKONA_PYTHON:?}" -m venv "$venv"

if [[ -n "${SPAKONA_PACKAGE:-}" ]]; then
  requirement="$SPAKONA_PACKAGE"
else
  requirement="spakona==${SPAKONA_VERSION:?}"
fi

"$venv/bin/python" -m pip install --disable-pip-version-check --quiet "$requirement"
"$venv/bin/spakona" --help >/dev/null
echo "Installed $("$venv/bin/python" -m pip show spakona | sed -n 's/^Version: /spakona /p')"
