#!/usr/bin/env bash
# Downloads pinned versions of Gitleaks and Trivy and verifies their SHA-256
# checksums before installing them (lesson from the Codecov and Trivy incidents:
# never run a downloaded tool without checking it).
set -euo pipefail
GITLEAKS_VERSION="8.30.1"
TRIVY_VERSION="0.75.0"
BIN="${HOME}/.local/bin"
mkdir -p "$BIN" /tmp/tools && cd /tmp/tools

curl -sSfLO "https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}/gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz"
curl -sSfLO "https://github.com/gitleaks/gitleaks/releases/download/v${GITLEAKS_VERSION}/gitleaks_${GITLEAKS_VERSION}_checksums.txt"
grep "gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz" "gitleaks_${GITLEAKS_VERSION}_checksums.txt" | sha256sum -c -
tar -xzf "gitleaks_${GITLEAKS_VERSION}_linux_x64.tar.gz" gitleaks && mv gitleaks "$BIN/"

curl -sSfLO "https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_VERSION}/trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz"
curl -sSfLO "https://github.com/aquasecurity/trivy/releases/download/v${TRIVY_VERSION}/trivy_${TRIVY_VERSION}_checksums.txt"
grep "trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz\$" "trivy_${TRIVY_VERSION}_checksums.txt" | sha256sum -c -
tar -xzf "trivy_${TRIVY_VERSION}_Linux-64bit.tar.gz" trivy && mv trivy "$BIN/"

echo "$BIN" >> "${GITHUB_PATH:-/dev/null}"
"$BIN/gitleaks" version
"$BIN/trivy" --version | head -1
