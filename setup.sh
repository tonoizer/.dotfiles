#!/usr/bin/env bash
set -euo pipefail

# Compatibility wrapper: existing docs and habits still start at ./setup.sh.
# All provisioning now lives in the lean dot CLI.
repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "$repo_dir/dot/bin/dot" init "$@"
