#!/bin/bash
set -e

# Ensure symlink in /usr/bin
if [ -e "/opt/${productFilename}/${executable}" ] && [ ! -e "/usr/bin/${executable}" ]; then
  ln -sf "/opt/${productFilename}/${executable}" "/usr/bin/${executable}"
fi

# Configure Electron chrome-sandbox permissions
SANDBOX="/opt/${productFilename}/chrome-sandbox"
if [ -f "$SANDBOX" ]; then
  chown root:root "$SANDBOX" || true
  chmod 4755 "$SANDBOX" || true
fi

# Install AppArmor profile on Debian 13 (trixie) if AppArmor is active
if [ -d /etc/apparmor.d ] && command -v apparmor_parser >/dev/null 2>&1; then
  cat > /etc/apparmor.d/joplin-desktop <<EOF
abi <abi/4.0>,
include <tunables/global>

profile joplin-desktop "/opt/${productFilename}/${executable}" flags=(unconfined) {
  userns,
  include if exists <local/joplin-desktop>
}
EOF
  apparmor_parser -r -W /etc/apparmor.d/joplin-desktop >/dev/null 2>&1 || true
fi

# Refresh desktop and icon caches
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
fi
