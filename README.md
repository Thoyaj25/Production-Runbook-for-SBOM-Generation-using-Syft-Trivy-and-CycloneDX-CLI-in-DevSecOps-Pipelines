# Production-Runbook-for-SBOM-Generation-using-Syft-Trivy-and-CycloneDX-CLI-in-DevSecOps-Pipelines
DevSecOps implementation
Production Runbook for SBOM Generation using Syft, Trivy, and CycloneDX-CLI in DevSecOps Pipelines
🛡️ SBOM Generation Runbook (Production Reference)
1. 📦 Pre-Requisites
•	Install required tools:
•	# Syft
•	curl -sSfL https://raw.githubusercontent.com/anchore/syft/main/install.sh | sh -s -- -b /usr/local/bin
•	# Trivy
•	sudo apt-get install trivy             # Ubuntu
•	# CycloneDX CLI (for Node.js projects)
•	npm install -g @cyclonedx/cyclonedx-npm
•	Verify installs:
•	syft version
•	trivy --version
•	cyclonedx-npm --version
________________________________________
2. 📂 Generate SBOM for Source Code (Node.js example)
After cloning repo:
git clone https://github.com/<org>/github_action_demo.git
cd github_action_demo/
# Ensure package.json exists
npm init -y
npm install   # generates package-lock.json
# Run app to verify (optional)
node app.js
SBOM Generation
# Syft - SPDX & CycloneDX
syft dir:. -o spdx-json > sbom-syft-spdx.json
syft dir:. -o cyclonedx-json > sbom-syft-cyclonedx.json

# CycloneDX CLI (npm-specific SBOM)
cyclonedx-npm --output-file sbom-cyclonedx-node.json
________________________________________
3. 📦 Generate SBOM for Docker Images
#Pull Base Image
docker pull debian:latest
# Syft - multiple formats
syft debian:latest -o json > sbom-syft.json
syft debian:latest -o spdx-json > sbom-syft-spdx.json
syft debian:latest -o cyclonedx-json > sbom-syft-cyclonedx.json

# Query artifacts with jq
syft -o json debian:latest | jq '.artifacts[] | select(.name == "nginx")'
________________________________________
4. 🔍 Vulnerability-Enhanced SBOM with Trivy
# SBOM only
trivy sbom sbom-syft-spdx.json --format json -o trivy-sbom-results.json
# Container image SBOM (SPDX)
trivy image --format spdx-json --output result-spdx.json debian:latest
# Container image SBOM with vulnerability scan (CycloneDX)
trivy image --scanners vuln --format cyclonedx --output result-cyclonedx.json debian:latest
# Vulnerabilities filtered by severity
trivy image --scanners vuln --severity HIGH,CRITICAL --format cyclonedx --output result-high-crit.json debian:latest
📌 Note:
•	--format spdx or --format spdx-json disables security scanning → use --scanners vuln if you want vulnerabilities included.
•	Always combine SBOM + Vuln Scan for DevSecOps pipelines
5. 🛠️ Performance Testing 
# Benchmark Syft run times
time syft -o json debian:latest > syft-output.json
time syft -o spdx-json debian:latest > syft-spdx.json
time syft -o cyclonedx-json debian:latest > syft-cyclonedx.json
________________________________________
6. 📊 Validate & Inspect SBOMs
# Validate JSON output
cat sbom-syft-spdx.json | jq .
# Filter for Specific Package
syft -o json debian:latest | jq '.artifacts[] | select(.name == "nginx")'
# Count number of components
jq '.artifacts | length' sbom-syft.json
# List only npm packages from Node SBOM
jq '.artifacts[] | select(.type == "npm") | .name' sbom-syft.json
________________________________________
7. 🚀 CI/CD Integration (GitHub Actions work flow)
name: SBOM Generation

on: [push, pull_request]

jobs:
  sbom:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Install Syft
        run: curl -sSfL https://raw.githubusercontent.com/anchore/syft/main/install.sh | sh -s -- -b /usr/local/bin
      
      - name: Generate SBOM with Syft
        run: syft dir:. -o cyclonedx-json > sbom-cyclonedx.json
      
      - name: Install Trivy
        run: sudo apt-get install -y trivy
      
      - name: Generate Trivy SBOM
        run: trivy sbom sbom-cyclonedx.json --format json -o trivy-sbom-results.json
      
      - name: Upload SBOM
        uses: actions/upload-artifact@v3
        with:
          name: sbom-reports
          path: "*.json"
--------------------------------------------------------------------------------------------------------------
