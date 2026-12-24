#!/usr/bin/env bash
set -euo pipefail
# Linux x86_64 only. Download pinned public releases and check SHA-256 before execution.
if [[ "$(uname -s)" != Linux || "$(uname -m)" != x86_64 ]]; then
  echo "This installer supports Linux x86_64 only." >&2
  exit 1
fi
root="$(cd "$(dirname "$0")/.." && pwd)"
bin="$root/.tools/bin"
mkdir -p "$bin"
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT

download() {
  local url="$1" sha="$2" name="$3"
  curl --fail --location --silent --show-error --retry 3 --connect-timeout 30 \
    --output "$tmp/$name" -- "$url"
  printf '%s  %s\n' "$sha" "$tmp/$name" | sha256sum --check
}

download https://github.com/anchore/syft/releases/download/v1.58.0/syft_1.58.0_linux_amd64.tar.gz \
  8bf6b1b9f1cd0b9eaca595f8f4b45f5d2815850a5b0f78d31fac0023772d24e8 syft.tgz
download https://github.com/aquasecurity/trivy/releases/download/v0.77.0/trivy_0.77.0_Linux-64bit.tar.gz \
  c9504e6ff8184b91e8e7266c84ad8538f76347f1e5488e07cb083855883cd9a6 trivy.tgz
download https://github.com/CycloneDX/cyclonedx-cli/releases/download/v0.33.1/cyclonedx-linux-x64 \
  bfc8b2538da86fe239bc53658bbb63c1c8c510a293c1e6891aa5bea5d3c58746 cyclonedx
tar -xzf "$tmp/syft.tgz" -C "$tmp" syft
tar -xzf "$tmp/trivy.tgz" -C "$tmp" trivy
install -m 0755 "$tmp/syft" "$tmp/trivy" "$tmp/cyclonedx" "$bin"
"$bin/syft" version
"$bin/trivy" --version
"$bin/cyclonedx" --version
