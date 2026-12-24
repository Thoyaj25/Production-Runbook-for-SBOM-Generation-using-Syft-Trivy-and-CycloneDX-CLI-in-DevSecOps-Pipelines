#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
export PATH="$root/.tools/bin:$PATH"
export SYFT_CHECK_FOR_APP_UPDATE=false
mkdir -p reports

syft dir:fixtures/python \
  -o spdx-json=reports/syft-spdx.json \
  -o cyclonedx-json=reports/syft-cyclonedx.json

trivy fs --disable-telemetry --format cyclonedx \
  --output reports/trivy-cyclonedx.json fixtures/python

# Assert schema markers AND fixture dependency; nonempty JSON by itself is not enough.
jq -e '(.spdxVersion | startswith("SPDX-")) and
       ([.packages[] | select(.name == "idna" and .versionInfo == "3.10")] | length > 0)' \
  reports/syft-spdx.json > /dev/null
echo "PASS: Syft SPDX contains idna@3.10"
for report in reports/syft-cyclonedx.json reports/trivy-cyclonedx.json; do
  jq -e '.bomFormat == "CycloneDX" and
         ([.components[] | select(.name == "idna" and .version == "3.10")] | length > 0)' \
    "$report" >/dev/null
  version="$(jq -er '.specVersion | select(test("^1\\.[0-7]$")) | gsub("\\."; "_")' "$report")"
  cyclonedx validate --input-file "$report" --input-format json \
    --input-version "v$version" --fail-on-errors
  echo "PASS: $report schema valid and contains idna@3.10"
done

# Hash the outputs for later integrity checks; timestamps may differ per run.
(cd reports && sha256sum syft-spdx.json syft-cyclonedx.json trivy-cyclonedx.json > SHA256SUMS)
