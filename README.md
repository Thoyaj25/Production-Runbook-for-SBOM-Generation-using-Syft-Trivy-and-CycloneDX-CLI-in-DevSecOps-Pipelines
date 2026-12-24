# DevSecOps SBOM runbook: Syft, Trivy and CycloneDX CLI

A small, reproducible lab for generating Software Bills of Materials (SBOMs), validating them and scanning known vulnerabilities in a PR pipeline. It demonstrates production-oriented practices without deploying infrastructure, using credentials or executing the fixture's dependencies.

## What each tool does

| Tool | Version | Responsibility |
| --- | --- | --- |
| [Syft](https://github.com/anchore/syft/releases/tag/v1.58.0) | 1.58.0 | Inventory in SPDX JSON and CycloneDX JSON |
| [Trivy](https://github.com/aquasecurity/trivy/releases/tag/v0.77.0) | 0.77.0 | Independent CycloneDX inventory and known-vulnerability report |
| [CycloneDX CLI](https://github.com/CycloneDX/cyclonedx-cli/releases/tag/v0.33.1) | 0.33.1 | CycloneDX JSON schema validation; also offers conversion, diffing and signing |

A valid SBOM describes detected components; it does not certify that an application is vulnerability-free or that its inventory is complete. A vulnerability report reflects scanner coverage and the database at scan time. CycloneDX CLI is a separate tool from ecosystem-specific generators such as cyclonedx-npm.

## 1. Reproduce the lab

Requirements: Linux x86_64 (including WSL), Bash, curl, tar, sha256sum, install, jq, and network access to GitHub Releases and Trivy's public vulnerability database. No root or AWS account is required. Work in a fresh checkout without secrets.

```bash
git clone https://github.com/Thoyaj25/Production-Runbook-for-SBOM-Generation-using-Syft-Trivy-and-CycloneDX-CLI-in-DevSecOps-Pipelines.git
cd Production-Runbook-for-SBOM-Generation-using-Syft-Trivy-and-CycloneDX-CLI-in-DevSecOps-Pipelines
bash scripts/install-tools.sh
bash scripts/generate-sbom.sh
bash scripts/scan-vulnerabilities.sh
```

The installer uses official releases and recorded SHA-256 digests from the release asset metadata, downloading binaries before verifying them. It does not pipe a remote script into a shell. The fixture is a pinned Python dependency declaration (idna 3.10) in fixtures/python/requirements.txt; it is inventoried without installation or execution. It intentionally represents only declared dependencies, not a full deployed environment.

## 2. Validate and inspect reports

```bash
jq '.packages[] | {name, versionInfo}' reports/syft-spdx.json
jq '.components[] | {name, version}' reports/syft-cyclonedx.json
jq '.components[] | {name, version}' reports/trivy-cyclonedx.json
(cd reports && sha256sum -c SHA256SUMS)
jq '[.Results[]?.Vulnerabilities[]?] | group_by(.Severity) |
    map({severity: .[0].Severity, count: length})' reports/trivy-vulnerabilities.json
```

Expected results:

- Both scanners identify the exact fixture component (idna 3.10).
- CycloneDX CLI validates both CycloneDX documents against their declared spec versions.
- SPDX JSON has an SPDX version marker and the expected package. This is a semantic smoke check, not comprehensive SPDX schema validation.
- Vulnerability JSON identifies the fixture dependency. Findings are informational, so findings alone do not fail CI. A failed scanner/database download or invalid output does fail CI.
- Raw reports are not committed. Artifact timestamps and serial numbers may differ between two runs.

## 3. Container-image and production adaptation

Generate inventory from an immutable image digest from your own trusted registry, not a mutable latest tag. Example commands (replace IMAGE with an actual authorized image reference including its sha256 digest):

```bash
export PATH="$PWD/.tools/bin:$PATH"
IMAGE='registry.example.com/team/app@sha256:<approved-digest>'
syft "$IMAGE" -o cyclonedx-json=reports/image-cyclonedx.json
trivy image --disable-telemetry --format cyclonedx --output reports/image-trivy.json "$IMAGE"
trivy image --disable-telemetry --scanners vuln --format json --output reports/image-vulns.json "$IMAGE"
```

These image commands are adaptation examples, not tested deployments in this repository. Inventory the exact final built image, not only source manifests; include transitive dependencies, OS packages and base image where applicable. Trivy CycloneDX output alone does not enable vulnerability scanning. Trivy can also scan an existing SBOM using its sbom command, but third-party SBOM metadata may reduce accuracy; see [Trivy SBOM scanning](https://trivy.dev/docs/latest/target/sbom/).

## 4. GitHub Actions and release gating

[SBOM lab validation](.github/workflows/sbom.yml) runs on PRs and main with a bounded standard GitHub-hosted Linux runner, read-only repository permissions, no deployment, no secrets, and version-pinned Actions. The upload step retains only explicitly named public fixture artifacts for seven days. Open Actions and select a completed run to inspect the artifacts.

In a real release pipeline, bind the artifact to the commit and immutable image digest; select severity thresholds with security stakeholders, record scanner version/database timestamp, review false positives and accepted risks with expiry dates, and block promotion if an approved policy is violated. Keep findings and inventories access-controlled whenever they expose internal software or paths. Do not publish production artifacts or scans to a public repo without authorization.

## Troubleshooting

| Symptom | Action |
| --- | --- |
| Release checksum mismatch | Stop; verify official release asset digest before changing the pin. |
| Empty or incomplete component list | Check exact target, lockfile completeness and scanner cataloger coverage. |
| CycloneDX validation fails | Inspect declared specVersion and tool compatibility; do not suppress errors. |
| Trivy database unavailable | Retry when the public registry is reachable; do not report a clean scan. |
| Vulnerability found | Review affected version and available fix. Rebuild and rescan before promotion. |

References: [Syft scan documentation](https://oss.anchore.com/docs/guides/sbom/), [Trivy SBOM guide](https://trivy.dev/docs/latest/supply-chain/sbom/), [CycloneDX CLI documentation](https://github.com/CycloneDX/cyclonedx-cli/tree/v0.33.1).
