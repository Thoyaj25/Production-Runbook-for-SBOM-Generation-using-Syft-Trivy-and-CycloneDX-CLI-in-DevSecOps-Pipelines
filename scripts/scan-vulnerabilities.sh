#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
export PATH="$root/.tools/bin:$PATH"
mkdir -p reports
# Findings are informational. Scanner/database errors still fail this script.
trivy fs --disable-telemetry --scanners vuln --exit-code 0 --no-progress \
  --format json --output reports/trivy-vulnerabilities.json fixtures/python
jq -e '.SchemaVersion and
       ([.Results[]?.Packages[]? | select(.Name == "idna" and .Version == "3.10")] | length > 0)' \
  reports/trivy-vulnerabilities.json >/dev/null
echo "PASS: vulnerability report includes fixture package"
jq '[.Results[]?.Vulnerabilities[]?] | group_by(.Severity) |
    map({severity: .[0].Severity, count: length})' reports/trivy-vulnerabilities.json
