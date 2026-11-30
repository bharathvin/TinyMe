#!/bin/bash
# Isolated user installation: no sudo, no changes to system Python.
set -euo pipefail
ROOT="$1"
export UV_PYTHON_INSTALL_DIR="$ROOT/python"
export UV_CACHE_DIR="$ROOT/uv-cache"
mkdir -p "$ROOT"
echo "Installing the Python environment manager…"
/usr/bin/python3 -m pip install --disable-pip-version-check --target "$ROOT/bootstrap" 'uv==0.11.3'
UV="$ROOT/bootstrap/bin/uv"
echo "Preparing an isolated Python 3.12…"
"$UV" venv --python 3.12 --managed-python "$ROOT/venv"
echo "Installing the Apple Silicon image engine…"
"$UV" pip install --python "$ROOT/venv/bin/python" 'mflux==0.24.0'
"$ROOT/venv/bin/mflux-generate-flux2-edit" --help >/dev/null
touch "$ROOT/engine-ready"
echo "Engine installed. Model weights download on the first creation."
