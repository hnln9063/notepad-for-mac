#!/bin/bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
if /usr/bin/pgrep -u "$UID" -x 'Notepad Dev' >/dev/null; then
    printf 'Quit Notepad Dev with ⌘Q, then run this command again to load your changes.\n' >&2
    exit 1
fi

./scripts/build.sh --dev
/usr/bin/open "build/Notepad Dev.app"
