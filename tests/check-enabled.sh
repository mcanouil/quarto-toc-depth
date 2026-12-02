#!/usr/bin/env bash
# Render the fixtures and check that `enabled: false` leaves the page untouched.
set -euo pipefail

cd "$(dirname "$0")"
rsync -a --delete ../_extensions/ _extensions/
QUARTO_SCHEMA_STRICT=1 quarto render . >/dev/null

fail=0
if ! grep -q 'id="toc-parent"' _enabled-fixture.html; then
  echo "FAIL: the enabled page has no entry for 'Parent' in its contents." >&2
  fail=1
fi
if grep -q 'id="toc-hidden-child"' _enabled-fixture.html; then
  echo "FAIL: the enabled page still lists 'Hidden child' in its contents." >&2
  fail=1
fi
if ! grep -q 'id="toc-hidden-child"' _disabled-fixture.html; then
  echo "FAIL: the disabled page lost 'Hidden child' from its contents." >&2
  fail=1
fi
if [ "${fail}" -eq 0 ]; then
  echo "OK: the enabled switch works."
fi
exit "${fail}"
