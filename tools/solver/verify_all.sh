#!/usr/bin/env bash
# Prueft alle Level + Negativfaelle. Gruen oder Feierabend.
set -euo pipefail
cd "$(dirname "$0")"
exec python verify_all.py "$@"
