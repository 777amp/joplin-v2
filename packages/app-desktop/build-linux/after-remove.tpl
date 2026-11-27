#!/bin/bash
set -e

if [ -L "/usr/bin/${executable}" ]; then
  rm -f "/usr/bin/${executable}" || true
fi

if [ -f /etc/apparmor.d/joplin-desktop ]; then
  if command -v apparmor_parser >/dev/null 2>&1; then
    apparmor_parser -R /etc/apparmor.d/joplin-desktop >/dev/null 2>&1 || true
  fi
  rm -f /etc/apparmor.d/joplin-desktop || true
fi

if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database -q /usr/share/applications || true
fi
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -q -t -f /usr/share/icons/hicolor || true
fi
