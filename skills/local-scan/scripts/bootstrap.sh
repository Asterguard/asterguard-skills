#!/usr/bin/env bash
# Deliver the raw collectors the local-scan (and sibling appsec) skills shell out to. Open-source tools
# only — no AsterGuard knowledge is installed here (that lives behind the AsterVault MCP gateway).
# Usage: bootstrap.sh [grype|syft|checkov|hadolint|trufflehog|spectral|ffuf|mitmproxy|all]
set -euo pipefail
want="${1:-all}"

have() { command -v "$1" >/dev/null 2>&1; }
# Prefer whichever Python pip entrypoint exists (bare `pip` is often absent).
pip_install() { if have pipx; then pipx install "$1"; elif have pip3; then pip3 install --user "$1"; else python3 -m pip install --user "$1"; fi; }
mkdir -p "$HOME/.local/bin" 2>/dev/null || true

install_grype()      { have grype      || { have brew && brew install grype      || curl -sSfL https://raw.githubusercontent.com/anchore/grype/main/install.sh | sh -s -- -b "$HOME/.local/bin"; }; }
install_syft()       { have syft       || { have brew && brew install syft       || curl -sSfL https://raw.githubusercontent.com/anchore/syft/main/install.sh  | sh -s -- -b "$HOME/.local/bin"; }; }
install_checkov()    { have checkov    || pip_install checkov; }
install_hadolint()   { have hadolint   || { have brew && brew install hadolint   || { curl -sSfL "https://github.com/hadolint/hadolint/releases/latest/download/hadolint-$(uname -s)-$(uname -m)" -o "$HOME/.local/bin/hadolint" && chmod +x "$HOME/.local/bin/hadolint"; }; }; }
install_trufflehog() { have trufflehog || { have brew && brew install trufflehog  || curl -sSfL https://raw.githubusercontent.com/trufflesecurity/trufflehog/main/scripts/install.sh | sh -s -- -b "$HOME/.local/bin"; }; }
install_spectral()   { have spectral   || npm install -g @stoplight/spectral-cli; }   # no brew formula; npm ships the `spectral` bin
install_ffuf()       { have ffuf       || { have brew && brew install ffuf        || go install github.com/ffuf/ffuf/v2@latest; }; }
install_mitmproxy()  { have mitmdump   || { have brew && brew install mitmproxy    || pip_install mitmproxy; }; }

case "$want" in
  grype|syft|checkov|hadolint|trufflehog|spectral|ffuf|mitmproxy) "install_$want" ;;
  all) for c in syft grype checkov hadolint trufflehog spectral ffuf mitmproxy; do
         "install_$c" || echo "  (skipped $c: installer unavailable — install it manually)"; done ;;
  *) echo "unknown collector: $want" >&2; exit 2 ;;
esac

echo "collectors present:"
for t in syft grype checkov hadolint trufflehog spectral ffuf mitmdump; do printf "  %-12s %s\n" "$t" "$(have "$t" && command -v "$t" || echo MISSING)"; done
