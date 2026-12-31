#!/usr/bin/env bash
# Render the fixtures and check the cascade in HTML, Typst and LaTeX, and that
# no output keeps the `toc-depth` attribute.
set -euo pipefail

cd "$(dirname "$0")"
rsync -a --delete ../_extensions/ _extensions/
trap 'rm -f _cascade-fixture.tex _cascade-fixture.typ' EXIT
rm -f _cascade-fixture.html _cascade-fixture.tex _cascade-fixture.typ \
  _attribute-fixture.html _attribute-fixture-revealjs.html
QUARTO_SCHEMA_STRICT=1 quarto render _cascade-fixture.qmd >/dev/null
# Without the strict mode: the fixture holds values that the schema rejects.
quarto render _attribute-fixture.qmd >/dev/null

fail=0

# expect <file> <fixed string> <message>
expect() {
  if ! grep -qF -- "$2" "$1"; then
    echo "FAIL: $3" >&2
    fail=1
  fi
}

# Each row is: identifier, title, LaTeX command, whether the contents list it.
while IFS='|' read -r id title command listed; do
  if [ "${listed}" = yes ]; then
    expect _cascade-fixture.html "id=\"toc-${id}\"" "HTML does not list '${title}'."
    expect _cascade-fixture.tex "\\${command}{${title}}" "LaTeX hides or unnumbers '${title}'."
    # A listed heading stays in the short markup form, such as `== Title`.
    if ! grep -qE "^=+ ${title}\$" _cascade-fixture.typ; then
      echo "FAIL: Typst does not list '${title}'." >&2
      fail=1
    fi
  else
    if grep -qF -- "id=\"toc-${id}\"" _cascade-fixture.html; then
      echo "FAIL: HTML still lists '${title}'." >&2
      fail=1
    fi
    expect _cascade-fixture.tex "\\${command}*{${title}}" "LaTeX does not unnumber '${title}'."
    if ! grep -qE "outlined: false.*\[${title}\]" _cascade-fixture.typ; then
      echo "FAIL: Typst still lists '${title}'." >&2
      fail=1
    fi
  fi
done <<'ROWS'
parent|Parent|section|yes
child-a|Child A|subsection|no
child-b|Child B|subsection|yes
grandchild-b1|Grandchild B1|subsubsection|yes
child-c|Child C|subsection|yes
zero|Zero|section|no
zero-child|Zero child|subsection|no
defaulted|Defaulted|section|yes
defaulted-child|Defaulted child|subsection|no
ROWS

for file in _cascade-fixture.html _attribute-fixture.html _attribute-fixture-revealjs.html; do
  if grep -qF 'data-toc-depth' "${file}"; then
    echo "FAIL: ${file} keeps the 'toc-depth' attribute." >&2
    fail=1
  fi
done

expect _attribute-fixture-revealjs.html '<h3 class="unlisted unnumbered" id="nested-heading">Nested heading</h3>' \
  "Reveal.js does not mark 'Nested heading' as unlisted and unnumbered."

if [ "${fail}" -eq 0 ]; then
  echo "OK: the cascade works and the attribute is removed."
fi
exit "${fail}"
