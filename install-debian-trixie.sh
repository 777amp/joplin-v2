#!/usr/bin/env bash
set -euo pipefail

REPO="777amp/joplin-v2"
TAG="${1:-latest}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

info()  { echo -e "${BLUE}[joplin-debian13]${NC} $*"; }
ok()    { echo -e "${GREEN}[joplin-debian13]${NC} $*"; }
warn()  { echo -e "${YELLOW}[joplin-debian13]${NC} $*"; }
error() { echo -e "${RED}[joplin-debian13] ERROR:${NC} $*" >&2; exit 1; }

ARCH="$(uname -m)"
if [[ "$ARCH" != "aarch64" && "$ARCH" != "arm64" ]]; then
  error "This package is built exclusively for aarch64/arm64 (detected: ${ARCH})."
fi

if [[ -f /etc/os-release ]]; then
  # shellcheck disable=SC1091
  source /etc/os-release
  info "Detected OS: ${PRETTY_NAME:-unknown} (${ARCH})"
  if [[ "${ID:-}" != "debian" || "${VERSION_ID:-}" != "13" ]]; then
    warn "Optimized specifically for Debian GNU/Linux 13 (trixie). Proceeding anyway..."
  fi
fi

command -v curl >/dev/null 2>&1 || error "curl is required. Install it with: sudo apt-get install -y curl"
command -v apt-get >/dev/null 2>&1 || error "apt-get is required to install the .deb package."

if [[ "$TAG" == "latest" ]]; then
  API_URL="https://api.github.com/repos/${REPO}/releases/latest"
else
  API_URL="https://api.github.com/repos/${REPO}/releases/tags/${TAG}"
fi

info "Fetching release metadata from ${REPO} (${TAG})..."
RELEASE_JSON="$(curl -fsSL "$API_URL")"

DEB_URL="$(printf '%s\n' "$RELEASE_JSON" | grep -Po '"browser_download_url":\s*"\K[^"]+\.deb(?=")' | head -n 1 || true)"
SHA_URL="$(printf '%s\n' "$RELEASE_JSON" | grep -Po '"browser_download_url":\s*"\K[^"]+\.deb\.sha512sum(?=")' | head -n 1 || true)"

[[ -n "$DEB_URL" ]] || error "Could not find an arm64 .deb asset in release (${TAG})."

DEB_NAME="$(basename "$DEB_URL")"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

info "Downloading ${DEB_NAME}..."
curl -fL --progress-bar -o "${TMP_DIR}/${DEB_NAME}" "$DEB_URL"

if [[ -n "$SHA_URL" ]]; then
  info "Verifying SHA-512 checksum..."
  curl -fsSL -o "${TMP_DIR}/${DEB_NAME}.sha512sum" "$SHA_URL"
  (cd "$TMP_DIR" && sha512sum -c "${DEB_NAME}.sha512sum")
fi

info "Installing ${DEB_NAME} via apt-get..."
if [[ $EUID -eq 0 ]]; then
  apt-get update -qq
  apt-get install -y "${TMP_DIR}/${DEB_NAME}"
else
  sudo apt-get update -qq
  sudo apt-get install -y "${TMP_DIR}/${DEB_NAME}"
fi

ok "Joplin (Debian 13 trixie arm64) installed successfully! Launch with 'joplin' or from your application menu."
